import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';

import '../../data/clock.dart';
import '../../data/live_session.dart';
import '../../data/tonight.dart';
import '../../data/today_data.dart';
import '../notifications.dart';
import '../strap_gaps.dart';
import '../whoop4_link.dart';
import 'engine.dart';
import 'notify_settings.dart';

const _prefMemory = 'notify.memory';

/// Runs the notification engine (engine.dart) while SAND runs: gathers what
/// the strap link, the gaps record, tonight's plan and App's inputs say,
/// decides, and applies the result through [SandNotifications]. Runs on
/// changes (at most every 30 s, sooner when charging, the connection or a
/// download changes) and every minute while SAND is awake.
class NotifyService with WidgetsBindingObserver {
  NotifyService({required this.link, this.gaps, SandNotifications? notes})
      : notes = notes ?? SandNotifications.instance;

  final Whoop4Link link;
  final StrapGapsKeeper? gaps;
  final SandNotifications notes;

  NotifySettings? _settings;
  NotifyMemory _mem = NotifyMemory();
  Timer? _tick;
  DateTime? _lastRun;
  bool _running = false, _again = false;
  (bool, LinkPhase, bool, bool?)? _lastShape;

  // Download progress, for N8.
  int _records = 0;
  DateTime? _progressAt;
  int _failures = 0;
  bool _wasSyncing = false;

  // N12: the silence before the strap came back, until the gaps say what it was.
  int _awaySeen = 0;
  BackNews? _back;

  bool _onScreen = true;

  // ── Inputs from App and Science ──
  TodayData? _today;
  MorningNews? _morning;
  List<BoutNews> _bouts = const [];
  List<PlannedNews> _planned = const [];
  double? _load, _room;
  DateTime? _todayOpenedAt;

  Future<void> start() async {
    final prefs = await SharedPreferences.getInstance();
    _settings = NotifySettings(prefs);
    await _settings!.writeDefaults();
    _mem = NotifyMemory.fromJson(prefs.getString(_prefMemory));
    _awaySeen = link.awaySpans.length;
    link.addListener(_onLink);
    gaps?.addListener(_onGaps);
    liveSession.addListener(_poke);
    WidgetsBinding.instance.addObserver(this);
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => run());
    await run();
  }

  void dispose() {
    _tick?.cancel();
    link.removeListener(_onLink);
    gaps?.removeListener(_onGaps);
    liveSession.removeListener(_poke);
    _today?.removeListener(_poke);
    WidgetsBinding.instance.removeObserver(this);
  }

  /// Tonight's plan, today's Load and room, from App's shared [TodayData].
  void watchToday(TodayData d) {
    _today?.removeListener(_poke);
    _today = d..addListener(_poke);
    _poke();
  }

  /// This morning's scored night, worded for N9 (App, after scoring).
  void morning(MorningNews? m) {
    _morning = m;
    _poke();
  }

  /// Detected bouts of today (S7's detector).
  void bouts(List<BoutNews> b) {
    _bouts = b;
    _poke();
  }

  /// Planned sessions with a time, today (N11).
  void planned(List<PlannedNews> p) {
    _planned = p;
    _poke();
  }

  /// Today's Load so far and the morning's room, in points (N17), when
  /// TodayData does not give them.
  void load(double? load, double? room) {
    _load = load;
    _room = room;
    _poke();
  }

  /// Today was opened: N17 is withdrawn.
  void todayOpened() {
    _todayOpenedAt = appNow();
    _poke();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _onScreen = state == AppLifecycleState.resumed;
    _poke();
  }

  void _onLink() {
    final now = appNow();
    if (link.syncing && !_wasSyncing) {
      _progressAt = now;
      _records = link.syncedRecords;
    } else if (link.syncing && link.syncedRecords != _records) {
      _progressAt = now;
      _records = link.syncedRecords;
    }
    if (_wasSyncing && !link.syncing) _failures = link.syncError == null ? 0 : _failures + 1;
    _wasSyncing = link.syncing;
    if (link.awaySpans.length > _awaySeen) {
      final a = link.awaySpans.last;
      _back = BackNews(from: a.from, to: a.to, flat: Duration.zero);
    }
    _awaySeen = link.awaySpans.length;
    // Run at once when something that decides a notification changed.
    final shape = (link.charging == true, link.phase, link.syncing, link.wearing);
    if (shape != _lastShape) {
      _lastShape = shape;
      run();
    } else {
      _poke();
    }
  }

  void _onGaps() {
    final b = _back;
    if (b == null) return;
    var flat = Duration.zero;
    for (final g in gaps!.lastGaps) {
      if (g.cause != GapCause.flat || !g.end.isAfter(b.from) || !g.start.isBefore(b.to)) continue;
      final s = g.start.isBefore(b.from) ? b.from : g.start, e = g.end.isAfter(b.to) ? b.to : g.end;
      flat += e.difference(s);
    }
    _back = BackNews(from: b.from, to: b.to, flat: flat);
    run();
  }

  /// A run soon, at most every 30 s.
  void _poke() {
    final last = _lastRun;
    if (last == null || appNow().difference(last) >= const Duration(seconds: 30)) run();
  }

  NotifyInputs inputs() {
    final now = appNow();
    final connected = link.phase == LinkPhase.live;
    final t = _today;
    final pic = t?.picture;
    final plan = pic == null ? null : TonightPlan.of(pic, tank: t?.tank);
    final tank = t?.tank;
    final settings = _settings;
    return NotifyInputs(
      now: now,
      enabled: (id) => settings?.on(id) ?? NotifySettings.defaults[id] ?? false,
      paired: link.savedId != null && !link.userStopped,
      connected: connected,
      contact: link.lastContact,
      pct: connected ? link.batteryPct : null,
      charging: connected && link.charging == true,
      worn: connected ? link.wearing : null,
      drainPerHour: link.batteryDrainPerHour,
      windDown: plan?.windDown,
      inBedBy: plan?.inBedBy,
      usualWake: plan?.wake,
      needSeconds: plan?.need,
      planLearned: plan?.learned ?? false,
      sessionOpen: liveSession.sessionId != null,
      onScreen: _onScreen,
      stalledSince: link.syncing && connected ? _progressAt : null,
      failedDownloads: _failures,
      morning: _morning,
      planned: _planned,
      back: _back,
      bouts: _bouts,
      loadToday: _load ?? tank?.loadSoFar,
      roomToday: _room ?? tank?.loadRoom,
      todayOpenedAt: _todayOpenedAt,
    );
  }

  /// Decides and applies. One run at a time; a call meanwhile runs again after.
  Future<void> run() async {
    if (_settings == null) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        _lastRun = appNow();
        final plan = decide(inputs(), _mem);
        if (plan.isEmpty) continue;
        if (plan.askPermission) await notes.requestPermission();
        for (final id in plan.cancel) {
          await notes.cancel(id);
        }
        for (final (n, at) in plan.schedule) {
          await notes.schedule(n, at: at);
        }
        if (plan.schedule.isNotEmpty || plan.cancel.isNotEmpty) {
          link.note('notify: ${[for (final (n, at) in plan.schedule) '${n.id}${at == null ? ' now' : ' at $at'}', for (final c in plan.cancel) '-$c'].join(', ')}');
        }
        (await SharedPreferences.getInstance()).setString(_prefMemory, _mem.toJson());
      } while (_again);
    } finally {
      _running = false;
    }
  }
}
