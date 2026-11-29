import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import '../../data/clock.dart';
import '../../data/database.dart';
import '../../data/exercises.dart';
import '../../data/live_session.dart';
import '../../data/training.dart';
import '../../design/analytics.dart';
import '../../design/charts.dart' show hhmm;
import '../../design/components.dart';
import '../../design/sand_icons.dart';
import '../../design/sand_lift.dart';
import '../../design/sand_bjj.dart' show EffortRow;
import '../../design/sand_lift_equipment.dart';
import '../../design/sand_live.dart';
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import '../../design/statistics.dart';
import '../strap_entry.dart';
import 'common.dart';
import 'session_heart.dart';
import 'library_screen.dart';
import '../../design/sand_motion_nav.dart' show SandRoute;

/// What the exercise is loaded with (docs/design/session-logging.md §3).
enum _Load { bar, dumbbell, kettlebell, pin, none }

_Load _loadOf(String? equipment) => switch (equipment) {
  'barbell' || 'e-z curl bar' => _Load.bar,
  'dumbbell' => _Load.dumbbell,
  'kettlebells' => _Load.kettlebell,
  'machine' || 'cable' => _Load.pin,
  _ => _Load.none,
};

String _kgText(double v) => double.parse(v.toStringAsFixed(2)).toString().replaceAll(RegExp(r'\.0$'), '');

/// Plates for one side of [kg] on [bar]: the largest load that can be made at
/// or below it when [kg] itself cannot.
List<double> _sides(double kg, double bar) {
  for (var k = kg; k > bar; k -= 0.25) {
    final p = platesPerSide(k, bar: bar);
    if (p != null) return p;
  }
  return const [];
}

/// One card's state, worked out from its rows.
/// How long a logged set stays lit (session-logging.md; motion.md §6).
const _kFlashLength = Duration(milliseconds: 1700);

class _Hand {
  _Hand({
    required this.group,
    required this.work,
    required this.next,
    required this.row,
    required this.idx,
    required this.fixing,
    required this.exercise,
    required this.load,
    required this.strength,
    required this.timed,
    required this.kg,
    required this.bar,
    required this.perSide,
  });
  final List<SetLogRow> group, work;

  /// The first undone working set, null once all are done.
  final SetLogRow? next;

  /// The set the load and reps belong to: the one being fixed, the next, or
  /// the last when all are done.
  final SetLogRow? row;

  /// Index of [row] in [work] (work.length when all are done).
  final int idx;
  final bool fixing;
  final Exercise? exercise;
  final _Load load;
  final bool strength, timed;
  final double? kg;
  final double bar;
  final List<double> perSide;
  int get position => group.first.position;
  String? get exerciseId => group.first.exerciseId;
}

/// What the rest panel says about the set just logged.
class _Feedback {
  _Feedback({required this.position, required this.title, required this.sub, required this.tone, required this.badgeBest});
  final int position;
  final String title, sub;
  final RestTone tone;
  final bool badgeBest;
}

/// What Undo puts back.
class _Undo {
  _Undo({required this.rowId, required this.extra, required this.prev, required this.startedRest});
  final int rowId;
  final bool extra, startedRest;
  final SetLogRow? prev;
}

/// Logging a session: live (rest timer, strap buzz) or afterwards (times
/// fixed, numbers only). One card per exercise; the owner taps the load, then
/// the reps done, and that logs the set (docs/design/session-logging.md).
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.sessionId});
  final int sessionId;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  TrainingSessionRow? _s;
  ExerciseLibrary? _lib;
  final Map<String, List<LoggedSet>> _history = {};
  final Map<String, List<SetLogRow>> _lastSets = {};
  final Set<String> _fetching = {};
  final Map<int, int> _restFor = {};

  /// Per planned item: today's target and the coaching tip.
  final Map<int, (Target?, String)> _plan = {};
  Timer? _tick;
  StreamSubscription<List<SetLogRow>>? _rowsSub;
  List<SetLogRow> _rows = const [];
  DateTime? _restEnd;
  int _restTotal = 0;

  final PageController _pages = PageController();
  int _current = 0;
  int? _wantPosition;

  /// Bar weight per exercise, for this screen only.
  final Map<String, double> _bars = {};

  /// The plates actually loaded on one side, per card (position), in the order
  /// they went on. Used while they still add up to the set's weight, so a 10
  /// and a 5 stay two plates instead of becoming one 15.
  final Map<int, List<double>> _loaded = {};
  int? _fixingId;
  _Feedback? _fb;
  _Undo? _undo;
  bool _flash = false;
  (int, int)? _fresh;
  int? _badgeFor;
  final List<Timer> _timers = [];
  final List<double> _restHr = [];

  int? _holdPos;
  DateTime? _holdBegin;
  bool _holdBuzzed = false;

  bool get _live => _s != null && _s!.endUtc == null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  @override
  void dispose() {
    _tick?.cancel();
    for (final t in _timers) {
      t.cancel();
    }
    _rowsSub?.cancel();
    _pages.dispose();
    // Still open: Today keeps the set, but its button goes.
    if (_live) liveSession.detach();
    super.dispose();
  }

  void _later(Duration d, VoidCallback f) {
    _timers.add(
      Timer(d, () {
        if (mounted) f();
      }),
    );
  }

  Future<void> _load() async {
    final db = AppScope.dbOf(context);
    final s = await db.trainingSessionById(widget.sessionId);
    final lib = await ExerciseLibrary.load(db);
    if (s?.plannedId != null) {
      final planned = await db.plannedById(s!.plannedId!);
      final program = planned == null ? null : await db.programById(planned.programId);
      for (final i in await db.itemsOf(s.plannedId!)) {
        final day = DateTime.fromMillisecondsSinceEpoch(s.startUtc * 1000);
        final t = program == null ? targetOf(i) : await targetToday(db, i, program, day);
        if (t?.restSeconds != null) _restFor[i.id] = t!.restSeconds!;
        _plan[i.id] = (t, i.notes);
      }
    }
    if (!mounted) return;
    setState(() {
      _s = s;
      _lib = lib;
    });
    _rowsSub = db.watchSetsOf(widget.sessionId).listen((r) {
      if (!mounted) return;
      setState(() => _rows = r);
      _prefetch();
      _publish();
      final want = _wantPosition;
      if (want != null) {
        final i = _positions.indexOf(want);
        if (i >= 0) {
          _wantPosition = null;
          WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(i));
        }
      }
    });
  }

  /// History and last time for every exercise on the screen.
  void _prefetch() {
    final db = AppScope.dbOf(context);
    for (final id in {
      for (final r in _rows)
        if (r.exerciseId != null) r.exerciseId!,
    }) {
      if (_history.containsKey(id) || !_fetching.add(id)) continue;
      () async {
        final rows = await db.setsForExercise(id);
        _history[id] = loggedSets([
          for (final r in rows)
            if (r.sessionId != widget.sessionId) r,
        ]);
        final lastRows = await lastTime(db, id, excludeSession: widget.sessionId);
        _lastSets[id] = [
          for (final r in lastRows)
            if (r.done && !r.warmup) r,
        ];
        if (!mounted) return;
        setState(() {});
        _publish();
      }();
    }
  }

  // --------------------------------------------------------------- derived

  List<int> get _positions => (_rows.map((r) => r.position).toSet().toList()..sort());

  List<SetLogRow> _group(int position) => [
    for (final r in _rows)
      if (r.position == position) r,
  ];

  _Hand _hand(List<SetLogRow> group) {
    final work = [
      for (final r in group)
        if (!r.warmup) r,
    ];
    final nextI = work.indexWhere((r) => !r.done);
    final next = nextI < 0 ? null : work[nextI];
    final fixI = _fixingId == null ? -1 : work.indexWhere((r) => r.id == _fixingId);
    final row = fixI >= 0 ? work[fixI] : (next ?? (work.isEmpty ? null : work.last));
    final first = group.first;
    final ex = first.exerciseId == null ? null : _lib?.byId[first.exerciseId!];
    final strength = group.any((r) => r.kg != null || r.reps != null);
    final timed = !strength && group.any((r) => r.seconds != null);
    var load = strength ? _loadOf(ex?.equipment) : _Load.none;
    // A weight on something unknown still needs a way to change it.
    if (load == _Load.none && row?.kg != null) load = _Load.pin;
    final bar = _bars[first.exerciseId] ?? (ex?.equipment == 'e-z curl bar' ? 10.0 : 20.0);
    double? kg = row?.kg;
    if (strength) {
      kg ??= switch (load) {
        _Load.bar => bar,
        _Load.dumbbell => kDumbbells.first,
        _Load.kettlebell => kKettlebells.first,
        _Load.pin => 5.0,
        _Load.none => null,
      };
    }
    return _Hand(
      group: group,
      work: work,
      next: next,
      row: row,
      idx: fixI >= 0 ? fixI : (nextI < 0 ? work.length : nextI),
      fixing: fixI >= 0,
      exercise: ex,
      load: load,
      strength: strength,
      timed: timed,
      kg: kg,
      bar: bar,
      perSide: load == _Load.bar && kg != null ? _plates(first.position, kg, bar) : const [],
    );
  }

  /// The plates on one side: what was loaded on this card if it still makes
  /// [kg], otherwise the plates worked out from [kg] (prefilled or set from
  /// the target chip).
  List<double> _plates(int position, double kg, double bar) {
    final mine = _loaded[position];
    if (mine != null && (bar + 2 * mine.fold(0.0, (a, b) => a + b) - kg).abs() < 0.01) return mine;
    return _sides(kg, bar);
  }

  /// Every earlier set of this exercise: other sessions, and today's done ones.
  List<LoggedSet> _earlierSets(String id, {int? except}) => [
    ...?_history[id],
    ...loggedSets([
      for (final r in _rows)
        if (r.exerciseId == id && r.id != except) r,
    ]),
  ];

  Set<int> _prReps(String? id, double? kg) {
    if (id == null || kg == null || kg <= 0) return const {};
    final earlier = _earlierSets(id);
    final best = recordsOf(earlier).bestE1rm;
    if (earlier.isEmpty || best == null) return const {};
    return {
      for (var r = 1; r <= 30; r++)
        if (kg * (1 + r / 30) > best + 1e-9) r,
    };
  }

  String _setWhat(SetLogRow r, double? kg) {
    if (r.seconds != null && r.reps == null) return '${r.seconds} s';
    final k = kg ?? r.kg;
    return [if (k != null) '${_kgText(k)} kg', if (r.reps != null) (k != null ? '× ${r.reps}' : '${r.reps} reps')].join(' ');
  }

  String _nextText(_Hand h) {
    final n = h.work.where((r) => !r.done).firstOrNull;
    if (n == null) return 'All sets done · swipe on, or log an extra';
    return 'Next · set ${h.work.indexOf(n) + 1} · ${_setWhat(n, h.kg)}';
  }

  /// Which card the lock screen logs on: the one in rest, else the one shown,
  /// else the first with a set left.
  List<SetLogRow>? _handGroup() {
    final keys = _positions;
    if (keys.isEmpty) return null;
    if (_restEnd != null && _fb != null && keys.contains(_fb!.position)) return _group(_fb!.position);
    if (_current < keys.length && _hand(_group(keys[_current])).next != null) return _group(keys[_current]);
    for (final k in keys) {
      if (_hand(_group(k)).next != null) return _group(k);
    }
    return null;
  }

  // --------------------------------------------------------------- publish

  void _setRest(DateTime? end, {int? total}) {
    setState(() {
      _restEnd = end;
      if (total != null) _restTotal = total;
    });
    _publish();
  }

  /// Tells Today and the lock screen the set in hand, the rest left and
  /// whether the set would be a record.
  void _publish() {
    if (!mounted || !_live) return;
    final group = _handGroup();
    if (group == null) {
      liveSession.update(sessionId: widget.sessionId, restEnd: _restEnd, setsDone: _rows.where((r) => r.done).length, setsTotal: _rows.length);
      return;
    }
    final h = _hand(group);
    final row = h.next ?? h.row;
    if (row == null) return;
    final exId = h.exerciseId;
    final resting = _restEnd != null && _fb?.position == h.position;
    final target = h.next == null ? '' : _setWhat(h.next!, h.kg);
    var record = false;
    if (h.next?.reps != null && h.kg != null && exId != null) {
      final earlier = _earlierSets(exId);
      record = isPr(LoggedSet(at: appNow(), reps: h.next!.reps!, kg: h.kg!), earlier);
    }
    final position = h.position;
    liveSession.update(
      sessionId: widget.sessionId,
      restEnd: _restEnd,
      exercise: row.title,
      setText: 'set ${(h.idx + 1).clamp(1, h.work.length)} of ${h.work.length}',
      target: target,
      recordIfDone: record,
      setsDone: h.work.where((r) => r.done).length,
      setsTotal: h.work.length,
      logCurrentSet: () => _log(position, reps: _hand(_group(position)).next?.reps, seconds: _hand(_group(position)).next?.seconds),
      logReps: (n) => _log(position, reps: n),
      kg: h.strength ? h.kg : null,
      unit: h.load == _Load.dumbbell ? 'kg each' : 'kg',
      bar: h.load == _Load.bar ? h.bar : null,
      perSide: h.perSide,
      targetReps: row.reps,
      prReps: exId == null ? const {} : _prReps(exId, h.kg),
      restTotal: _restTotal,
      feedbackTitle: resting ? _fb?.title : null,
      feedbackTone: resting ? _fb?.tone.name : null,
      nextText: resting ? _nextText(h) : null,
      setIndex: h.idx.clamp(0, h.work.length),
      setsPlanned: h.work.length,
    );
  }

  int _lastMinute = -1;

  /// Redraws while a rest countdown or a hold runs, and once a minute for the
  /// elapsed time.
  void _onTick() {
    if (!mounted) return;
    final hr = strapHeartRate();
    if (_live) liveSession.sampleHr(hr);
    var redraw = false;
    final end = _restEnd;
    if (end != null) {
      if (hr != null) _restHr.add(hr.toDouble());
      if (!appNow().isBefore(end)) {
        _restEnd = null;
        Feel.alert();
        strapBuzz(times: 2);
        _publish();
      }
      redraw = true;
    }
    final begin = _holdBegin;
    if (begin != null) {
      final h = _hand(_group(_holdPos!));
      final target = h.row?.seconds ?? 30;
      if (!_holdBuzzed && appNow().difference(begin).inSeconds >= target) {
        _holdBuzzed = true;
        strapBuzz(times: 1);
        Feel.start();
      }
      redraw = true;
    }
    final m = appNow().minute;
    if (_live && m != _lastMinute) {
      _lastMinute = m;
      redraw = true;
    }
    if (redraw) setState(() {});
  }

  // --------------------------------------------------------------- editing

  Future<int> _addSet(List<SetLogRow> group, {double? kg}) {
    final last = group.last;
    return AppScope.dbOf(context).addSet(
      SetLogsCompanion.insert(
        sessionId: widget.sessionId,
        itemId: Value(last.itemId),
        exerciseId: Value(last.exerciseId),
        title: last.title,
        position: last.position,
        setIndex: last.setIndex + 1,
        reps: Value(last.reps),
        kg: Value(kg ?? last.kg),
        seconds: Value(last.seconds),
        meters: Value(last.meters),
      ),
    );
  }

  /// Writes a new load to the set in hand and every later undone set.
  Future<void> _setLoad(List<SetLogRow> group, double kg) async {
    final h = _hand(group);
    if (h.row == null || kg < 0) return;
    final db = AppScope.dbOf(context);
    Feel.commit();
    final rows = h.fixing
        ? [h.row!]
        : [
            for (final r in h.work)
              if (!r.done) r,
          ];
    for (final r in rows) {
      await db.updateSet(SetLogsCompanion(id: Value(r.id), kg: Value(kg)));
    }
    if (rows.isEmpty) {
      // All done: the next extra set starts at this load.
      await db.updateSet(SetLogsCompanion(id: Value(h.row!.id), kg: Value(kg)));
    }
  }

  /// Logs a set on the card at [position]: [reps] (or [seconds] for a hold) at
  /// the load shown. Starts rest, unless a done set is being fixed.
  Future<void> _log(int position, {int? reps, int? seconds}) async {
    final group = _group(position);
    if (group.isEmpty || _s == null) return;
    final db = AppScope.dbOf(context);
    final h = _hand(group);
    var row = h.fixing ? h.row : h.next;
    var extra = false;
    if (row == null) {
      extra = true;
      final id = await _addSet(group, kg: h.strength ? h.kg : null);
      row = SetLogRow(
        id: id,
        sessionId: widget.sessionId,
        itemId: group.last.itemId,
        exerciseId: group.last.exerciseId,
        title: group.last.title,
        position: position,
        setIndex: group.last.setIndex + 1,
        reps: group.last.reps,
        kg: h.kg,
        seconds: group.last.seconds,
        meters: group.last.meters,
        done: false,
        warmup: false,
        loggedAtUtc: null,
      );
    }
    final fixing = h.fixing;
    final setNo = h.work.indexWhere((r) => r.id == row!.id);
    final number = (setNo < 0 ? h.work.length : setNo) + 1;
    final kg = h.strength ? h.kg : row.kg;
    final at = _live ? appNow() : DateTime.fromMillisecondsSinceEpoch(_s!.startUtc * 1000);
    final fb = fixing ? null : _feedbackFor(h, row, number, reps: reps, seconds: seconds, kg: kg);
    await db.updateSet(
      SetLogsCompanion(
        id: Value(row.id),
        done: const Value(true),
        loggedAtUtc: Value(fixing && row.loggedAtUtc != null ? row.loggedAtUtc : at.millisecondsSinceEpoch ~/ 1000),
        reps: reps != null ? Value(reps) : const Value.absent(),
        seconds: seconds != null ? Value(seconds) : const Value.absent(),
        kg: h.strength && kg != null ? Value(kg) : const Value.absent(),
      ),
    );
    if (!mounted) return;
    Feel.commit();
    final startRest = _live && !fixing;
    _undo = _Undo(rowId: row.id, extra: extra, prev: extra ? null : row, startedRest: startRest);
    _fixingId = null;
    _flash = true;
    _fresh = (_positions.indexOf(position), (setNo < 0 ? h.work.length : setNo));
    _badgeFor = position;
    _restHr.clear();
    if (fb != null) _fb = fb;
    setState(() {});
    _later(
      const Duration(seconds: 2),
      () => setState(() {
        _badgeFor = null;
        _fresh = null;
      }),
    );
    _later(_kFlashLength, () => setState(() => _flash = false));
    final undo = _undo;
    _later(const Duration(seconds: 6), () {
      if (_undo == undo) setState(() => _undo = null);
    });
    if (startRest) {
      final total = row.itemId != null ? (_restFor[row.itemId!] ?? 120) : 120;
      _setRest(appNow().add(Duration(seconds: total)), total: total);
    } else {
      _publish();
    }
  }

  Future<void> _undoLast() async {
    final u = _undo;
    if (u == null) return;
    final db = AppScope.dbOf(context);
    setState(() {
      _undo = null;
      _badgeFor = null;
      _fresh = null;
    });
    if (u.extra) {
      await db.deleteSet(u.rowId);
    } else if (u.prev != null) {
      final p = u.prev!;
      await db.updateSet(
        SetLogsCompanion(
          id: Value(p.id),
          done: Value(p.done),
          reps: Value(p.reps),
          kg: Value(p.kg),
          seconds: Value(p.seconds),
          loggedAtUtc: Value(p.loggedAtUtc),
        ),
      );
    }
    if (u.startedRest) _setRest(null);
  }

  /// §7: the tone and words for a set, from the Epley estimate against the
  /// best so far and against the same set last time.
  _Feedback _feedbackFor(_Hand h, SetLogRow row, int number, {int? reps, int? seconds, double? kg}) {
    final id = h.exerciseId;
    final last = id == null ? null : _lastSets[id];
    final lastRow = last == null || last.isEmpty ? null : last[(number - 1).clamp(0, last.length - 1)];
    if (reps != null && kg != null && kg > 0 && id != null) {
      final earlier = _earlierSets(id, except: row.id);
      final set = LoggedSet(at: appNow(), reps: reps, kg: kg);
      if (isPr(set, earlier)) {
        final e = set.estimate ?? kg * (1 + reps / 30);
        return _Feedback(
          position: h.position,
          title: 'New best',
          sub: 'Est. max ${_kgText(double.parse(e.toStringAsFixed(1)))} kg',
          tone: RestTone.best,
          badgeBest: true,
        );
      }
      final sub = 'Set $number · ${_kgText(kg)} kg × $reps';
      if (lastRow?.reps != null && lastRow?.kg != null) {
        final now = kg * (1 + reps / 30), then = lastRow!.kg! * (1 + lastRow.reps! / 30);
        if (now > then + 1e-9) {
          return _Feedback(position: h.position, title: 'Better than last time', sub: sub, tone: RestTone.better, badgeBest: false);
        }
        if ((now - then).abs() <= 1e-9) {
          return _Feedback(position: h.position, title: 'Matched last time', sub: sub, tone: RestTone.same, badgeBest: false);
        }
      }
      return _Feedback(position: h.position, title: 'Set $number done', sub: sub, tone: RestTone.same, badgeBest: false);
    }
    final what = seconds != null ? '$seconds s' : (reps != null ? '$reps reps' : '');
    final sub = 'Set $number${what.isEmpty ? '' : ' · $what'}';
    if (seconds != null && lastRow?.seconds != null) {
      if (seconds > lastRow!.seconds!) {
        return _Feedback(position: h.position, title: 'Better than last time', sub: sub, tone: RestTone.better, badgeBest: false);
      }
      if (seconds == lastRow.seconds) {
        return _Feedback(position: h.position, title: 'Matched last time', sub: sub, tone: RestTone.same, badgeBest: false);
      }
    }
    return _Feedback(position: h.position, title: 'Set $number done', sub: sub, tone: RestTone.same, badgeBest: false);
  }

  Future<void> _append(Exercise e, int position) async {
    final db = AppScope.dbOf(context);
    final last = await lastTime(db, e.id);
    for (var k = 0; k < (last.isEmpty ? 3 : last.length); k++) {
      await db.addSet(
        SetLogsCompanion.insert(
          sessionId: widget.sessionId,
          exerciseId: Value(e.id),
          title: e.name,
          position: position,
          setIndex: k,
          reps: Value(last.isEmpty ? 8 : last[k].reps),
          kg: Value(last.isEmpty ? null : last[k].kg),
        ),
      );
    }
    _wantPosition = position;
  }

  Future<void> _addExercise(int position) async {
    final e = await Navigator.of(context).push<Exercise>(
      SandRoute(
        builder: (ctx) => LibraryScreen(title: 'Add an exercise', onPick: (x) => Navigator.of(ctx).pop(x)),
      ),
    );
    if (e == null || !mounted) return;
    await _append(e, position);
  }

  void _openExercise(String id) {
    final e = _lib?.byId[id];
    if (e != null) Navigator.of(context).push(SandRoute(builder: (_) => ExerciseScreen(exercise: e)));
  }

  Future<void> _swap(List<SetLogRow> group) async {
    final lib = _lib;
    final id = group.first.exerciseId;
    final e = id == null ? null : lib?.byId[id];
    if (lib == null || e == null) return;
    final alts = lib.alternatives(e).take(12).toList();
    final picked = await showSandSheet<Exercise>(
      context,
      (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Swap ${group.first.title}', style: SandType.title.copyWith(color: context.signal.text)),
          Text('Same movement, same main muscles', style: SandType.footnote.copyWith(color: context.signal.textSecondary)),
          const SizedBox(height: Gap.s12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: SingleChildScrollView(
              child: SandGroup(children: [
                for (final a in alts)
                  SandRow(
                    title: a.name,
                    subtitle: capitalise(a.equipment),
                    leading: SandIconDot(SandIcons.swapOrLoop, color: context.signal.sand, muted: true),
                    onTap: () => Navigator.of(sheet).pop(a),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    final db = AppScope.dbOf(context);
    for (final r in group) {
      await db.updateSet(SetLogsCompanion(id: Value(r.id), exerciseId: Value(picked.id), title: Value(picked.name)));
    }
  }

  /// Swap or remove the exercise on this card.
  Future<void> _more(_Hand h) async {
    final c = context.signal;
    final v = await showSandSheet<String>(
      context,
      (sheet) => SandGroup(children: [
        if (h.exerciseId != null)
          SandRow(
            title: 'Swap for another',
            leading: SandIconDot(SandIcons.swapOrLoop, color: c.sand, muted: true),
            onTap: () => Navigator.of(sheet).pop('swap'),
          ),
        SandRow(
          title: 'Remove',
          titleColor: c.warning,
          leading: SandIconDot(SandIcons.delete, color: c.warning, muted: true),
          onTap: () => Navigator.of(sheet).pop('remove'),
        ),
      ]),
    );
    if (!mounted) return;
    switch (v) {
      case 'swap':
        await _swap(h.group);
      case 'remove':
        await _remove(h.group);
    }
  }

  Future<void> _remove(List<SetLogRow> group) async {
    final db = AppScope.dbOf(context);
    for (final r in group) {
      await db.deleteSet(r.id);
    }
  }

  Future<void> _finish() async {
    final db = AppScope.dbOf(context);
    final c = context.signal;
    double rpe = 7;
    final notes = TextEditingController();
    final ok = await showSandSheet<bool>(
      context,
      (sheet) => StatefulBuilder(
        builder: (ctx, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How hard was the whole session?', style: SandType.title.copyWith(color: c.text)),
            const SizedBox(height: Gap.s4),
            Text(rpeWords(rpe), style: SandType.body.copyWith(color: c.textSecondary)),
            const SizedBox(height: Gap.s16),
            EffortRow(from: 0, value: rpe.round(), onPick: (v) => set(() => rpe = v.toDouble())),
            const SizedBox(height: Gap.s16),
            SandField(controller: notes, hint: 'Notes: how you felt, any pain or tweak (optional)'),
            const SizedBox(height: Gap.s16),
            SandButton('Save session', color: c.sand, feel: Feel.commit, onTap: () => Navigator.of(sheet).pop(true)),
          ],
        ),
      ),
    );
    if (ok != true) {
      notes.dispose();
      return;
    }
    await finishSession(
      db,
      widget.sessionId,
      rpe: rpe,
      notes: notes.text.trim(),
      end: _live ? appNow() : DateTime.fromMillisecondsSinceEpoch(_s!.endUtc! * 1000),
    );
    notes.dispose();
    liveSession.clear();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(SandRoute(fullscreenDialog: true, builder: (_) => SessionSummaryScreen(sessionId: widget.sessionId)));
  }

  // --------------------------------------------------------------- holds

  void _holdStart(int position) {
    Feel.choose();
    setState(() {
      _holdPos = position;
      _holdBegin = appNow().add(const Duration(seconds: 3));
      _holdBuzzed = false;
    });
  }

  Future<void> _holdStop(int position) async {
    final begin = _holdBegin;
    setState(() {
      _holdPos = null;
      _holdBegin = null;
    });
    if (begin == null) return;
    final s = appNow().difference(begin).inSeconds;
    if (s < 1) return; // stopped in the lead-in
    await _log(position, seconds: s);
  }

  Future<void> _otherSeconds(int position) async {
    final c = context.signal;
    final v = await showSandSheet<int>(
      context,
      (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How many seconds?', style: SandType.title.copyWith(color: c.text)),
          const SizedBox(height: Gap.s12),
          Wrap(
            spacing: Gap.s8,
            runSpacing: Gap.s8,
            children: [
              for (var s = 5; s <= 150; s += 5)
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 56),
                  child: SandButton('$s', color: c.text, kind: SandButtonKind.tinted, height: 40, expand: false, onTap: () => Navigator.of(sheet).pop(s)),
                ),
            ],
          ),
        ],
      ),
    );
    if (v == null || !mounted) return;
    setState(() {
      _holdPos = null;
      _holdBegin = null;
    });
    await _log(position, seconds: v);
  }

  // --------------------------------------------------------------- paging

  void _goTo(int i) {
    if (!_pages.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(i);
    } else {
      _pages.animateToPage(i, duration: Motion.base, curve: Motion.move);
    }
  }

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final s = _s;
    if (s == null) return const SandLivePage(child: Align(alignment: Alignment.topLeft, child: BackLink()));
    final start = DateTime.fromMillisecondsSinceEpoch(s.startUtc * 1000);
    final elapsed = appNow().difference(start);
    final keys = _positions;
    final hands = [for (final k in keys) _hand(_group(k))];
    final hr = strapHeartRate();
    final current = _current.clamp(0, keys.length);
    return SandLivePage(
      bottom: false,
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.s16),
              child: SandLiveBar(
                title: s.title,
                line: _live
                    ? Text.rich(TextSpan(children: [
                        TextSpan(text: '${elapsed.inMinutes} min'),
                        if (hr != null) ...[
                          const TextSpan(text: ' · '),
                          WidgetSpan(alignment: PlaceholderAlignment.middle, child: SandIcon(SandIcons.dot, size: 7, color: c.heart)),
                          TextSpan(text: ' $hr bpm'),
                        ],
                      ]))
                    : Text('Logging afterwards: ${hhmm(start)} to ${hhmm(DateTime.fromMillisecondsSinceEpoch(s.endUtc! * 1000))}'),
                trailing: SandButton('Finish', color: c.sand, kind: SandButtonKind.text, height: 44, expand: false, onTap: _finish),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [for (var i = 0; i < hands.length; i++) _chip(hands[i], i, i == current), _addChip(keys.length, current == keys.length)],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: SessionLine(
                planned: [for (final h in hands) h.work.length],
                done: [for (final h in hands) h.work.where((r) => r.done).length],
                currentExercise: current.clamp(0, hands.isEmpty ? 0 : hands.length - 1),
                fresh: _fresh,
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: hands.length + 1,
                onPageChanged: (i) {
                  setState(() => _current = i);
                  _publish();
                },
                itemBuilder: (context, i) => Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + MediaQuery.paddingOf(context).bottom),
                  child: i == hands.length ? _addCard(hands, keys.isEmpty ? 0 : keys.last + 1) : _card(hands[i], i, hands.length),
                ),
              ),
            ),
          ],
        ),
    );
  }

  Widget _chip(_Hand h, int i, bool on) {
    final c = context.signal;
    final done = h.work.where((r) => r.done).length;
    final full = h.work.isNotEmpty && done >= h.work.length;
    final name = h.group.first.title;
    return SandPress(
      onTap: () => _goTo(i),
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Center(
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? c.sand.withValues(alpha: 0.14) : null,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: on ? c.sand : c.hairlineStrong),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name.length > 14 ? '${name.substring(0, 13).trimRight()}…' : name,
                  style: SandType.footnote.copyWith(fontWeight: FontWeight.w500, color: on ? c.text : c.textSecondary),
                ),
                const SizedBox(width: 6),
                Text('$done/${h.work.length}', style: SandType.footnote.copyWith(color: full ? c.recovery : c.textTertiary)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _addChip(int i, bool on) {
    final c = context.signal;
    return Semantics(
      label: 'Add an exercise',
      button: true,
      child: SandPress(
        onTap: () => _goTo(i),
        child: Center(
          child: Container(
            width: 44,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? c.sand.withValues(alpha: 0.14) : null,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: on ? c.sand : c.hairlineStrong),
            ),
            child: SandIcon(SandIcons.add, size: 16, color: on ? c.sand : c.textSecondary),
          ),
        ),
      ),
    );
  }

  /// §8: the last card.
  Widget _addCard(List<_Hand> hands, int position) {
    final c = context.signal;
    final lib = _lib;
    final inSession = {
      for (final h in hands)
        if (h.exerciseId != null) h.exerciseId!,
    };
    final last = hands.isEmpty ? null : hands.last.exercise;
    final ideas = lib == null || last == null ? const <Exercise>[] : lib.alternatives(last).where((e) => !inSession.contains(e.id)).take(3).toList();
    return ListView(
      children: [
        Text('Add an exercise', style: SandType.title.copyWith(color: c.text)),
        const SizedBox(height: Gap.s12),
        SandGroup(children: [
          for (final e in ideas)
            SandRow(
              title: e.name,
              subtitle: capitalise(e.equipment),
              leading: SandIconDot(SandIcons.add, color: c.sand, muted: true),
              onTap: () => _append(e, position),
            ),
          SandRow(
            title: 'Search the library',
            leading: SandIconDot(SandIcons.search, color: c.sand, muted: true),
            onTap: () => _addExercise(position),
          ),
        ]),
      ],
    );
  }

  // --------------------------------------------------------------- the card

  Widget _card(_Hand h, int index, int count) {
    final c = context.signal;
    final row = h.row;
    final id = h.exerciseId;
    final last = id == null ? const <SetLogRow>[] : (_lastSets[id] ?? const <SetLogRow>[]);
    final lastRow = last.isEmpty ? null : last[h.idx.clamp(0, last.length - 1)];
    final plan = row?.itemId == null ? null : _plan[row!.itemId!];
    final targetKg = plan?.$1?.kg;
    final plannedSets = plan?.$1?.sets ?? h.work.length;
    final position = h.position;
    final resting = _restEnd != null && _fb?.position == position;
    final holding = _holdPos == position && _holdBegin != null;
    final kg = h.kg;

    String lastLine = '';
    if (last.isNotEmpty) {
      final kgs = {for (final r in last) r.kg};
      final reps = last.map((r) => r.reps ?? r.seconds ?? 0).join(' · ');
      lastLine = h.timed
          ? 'Last time ${last.map((r) => '${r.seconds ?? 0} s').join(' · ')}'
          : kgs.length == 1 && last.first.kg != null
          ? 'Last time ${_kgText(last.first.kg!)} kg × $reps'
          : 'Last time ${last.map((r) => '${r.kg == null ? '' : '${_kgText(r.kg!)}×'}${r.reps ?? r.seconds ?? 0}').join(' · ')}';
    }

    // Target and last-time chips.
    Widget? targetChip;
    if (h.strength && kg != null && targetKg != null && !h.fixing) {
      final d = kg - targetKg;
      targetChip = d.abs() < 1e-6
          ? const TargetChip(tone: LiftChipTone.good, text: '✓ On target')
          : d > 0
          ? TargetChip(tone: LiftChipTone.over, text: '+${_kgText(d)} kg over target')
          : TargetChip(tone: LiftChipTone.outline, text: 'Load target ${_kgText(targetKg)} kg', onTap: () => _setLoad(h.group, targetKg));
    }
    Widget? lastChip;
    if (h.strength && kg != null) {
      if (lastRow?.kg == null) {
        lastChip = const TargetChip(tone: LiftChipTone.neutral, text: 'First time');
      } else {
        final d = kg - lastRow!.kg!;
        lastChip = d > 1e-6
            ? TargetChip(tone: LiftChipTone.good, text: '+${_kgText(d)} kg on last time')
            : d.abs() <= 1e-6
            ? const TargetChip(tone: LiftChipTone.neutral, text: 'Same weight as last time')
            : TargetChip(tone: LiftChipTone.neutral, text: '${_kgText(-d)} kg under last time');
      }
    }

    // Hero.
    String heroText;
    String unit;
    if (h.timed) {
      heroText = '${row?.seconds ?? 0}';
      unit = 's to hold';
    } else if (h.strength && kg != null) {
      heroText = _kgText(kg);
      unit = h.load == _Load.dumbbell ? 'kg each' : 'kg';
    } else if (h.strength) {
      heroText = '${row?.reps ?? 0}';
      unit = 'reps';
    } else {
      heroText = '${h.work.where((r) => r.done).length}/${h.work.length}';
      unit = 'done';
    }

    final status = h.fixing
        ? 'Fixing set ${h.idx + 1}'
        : h.next == null
        ? 'Extra set'
        : h.idx >= plannedSets
        ? 'Extra set'
        : 'Set ${h.idx + 1} of ${h.work.length}';

    final picture = _picture(h);
    final showBadge = _badgeFor == position;

    Widget action;
    if (resting && !h.fixing) {
      final fb = _fb!;
      final left = _restEnd!.difference(appNow()).inSeconds.clamp(0, 1 << 20);
      action = RestPanel(
        key: const ValueKey('rest-panel'),
        secondsLeft: left,
        secondsTotal: _restTotal,
        title: fb.title,
        tone: fb.tone,
        sub: fb.sub,
        onUndo: _undo == null || _undo!.rowId == -1 ? null : _undoLast,
        heartRate: List.of(_restHr),
        bpm: _restHr.isEmpty ? null : _restHr.last.round(),
        onAdd30: () => _setRest(_restEnd!.add(const Duration(seconds: 30)), total: _restTotal + 30),
        onSkip: () => _setRest(null),
        next: _nextText(h),
      );
    } else if (h.timed) {
      action = _holdPanel(h, holding, lastRow);
    } else if (h.strength) {
      final target = row?.reps ?? plan?.$1?.reps ?? 8;
      action = RepRow(
        key: ValueKey('rep-row-$position-${h.idx}-${h.fixing}'),
        target: target.clamp(1, 30),
        lastTime: lastRow?.reps,
        prs: _prReps(id, kg),
        onLog: (n) => _log(position, reps: n),
      );
    } else {
      action = SandButton('Mark done', color: c.sand, feel: Feel.commit, onTap: () => _log(position));
    }

    return CardGlow(
      flash: _flash,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 8, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SandPress(
                            onTap: h.exerciseId == null ? null : () => _openExercise(h.exerciseId!),
                            child: Text(
                              h.group.first.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SandType.title.copyWith(color: c.text),
                            ),
                          ),
                          if (lastLine.isNotEmpty)
                            Text(
                              lastLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SandType.footnote.copyWith(color: c.textTertiary),
                            ),
                        ],
                      ),
                    ),
                    _chevron(SandIcons.back, 'Previous exercise', index > 0 ? () => _goTo(index - 1) : null),
                    _chevron(SandIcons.forward, 'Next exercise', () => _goTo(index + 1)),
                    _chevron(SandIcons.more, 'More', () => _more(h)),
                  ],
                ),
                const SizedBox(height: Gap.s8),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(
                    children: [
                      SetDots(
                        planned: h.work.length,
                        done: h.work.where((r) => r.done).length.clamp(0, h.work.length),
                        fixing: h.fixing ? h.idx : null,
                        fresh: _badgeFor == position ? _fresh?.$2 : null,
                        onFix: (i) => setState(() => _fixingId = h.work[i].id),
                      ),
                      const Spacer(),
                      Text(status, style: SandType.footnote.copyWith(fontWeight: FontWeight.w500, color: h.fixing || status == 'Extra set' ? c.sand : c.textSecondary)),
                      if (h.fixing)
                        Padding(
                          padding: const EdgeInsets.only(left: Gap.s4),
                          child: SandButton('Cancel', color: c.textSecondary, kind: SandButtonKind.text, height: 40, expand: false,
                              onTap: () => setState(() => _fixingId = null)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Gap.s8),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _Bump(
                        value: heroText,
                        child: Text(heroText, style: SandType.display.copyWith(color: c.text)),
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(unit, style: SandType.body.copyWith(color: c.textSecondary)),
                      ),
                      const Spacer(),
                      if (showBadge) SetCheckBadge(best: _fb?.badgeBest ?? false),
                    ],
                  ),
                ),
                const SizedBox(height: Gap.s8),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Wrap(spacing: 8, runSpacing: 6, children: [if (targetChip != null) IntrinsicWidth(child: targetChip), if (lastChip != null) IntrinsicWidth(child: lastChip)]),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              color: c.canvas,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(width: box.maxWidth, child: picture),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AnimatedSwitcher(
                    duration: Motion.base,
                    child: KeyedSubtree(key: ValueKey(resting && !h.fixing), child: action),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chevron(IconData icon, String label, VoidCallback? onTap) {
    final c = context.signal;
    return Semantics(
      label: label,
      button: true,
      child: SandPress(
        onTap: onTap,
        child: SizedBox(width: 36, height: 44, child: SandIcon(icon, size: 20, color: onTap == null ? c.hairlineStrong : c.textSecondary)),
      ),
    );
  }

  /// §3: the load, drawn from the equipment.
  Widget _picture(_Hand h) {
    final c = context.signal;
    final kg = h.kg;
    switch (h.load) {
      case _Load.bar:
        final per = h.perSide;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BarLoad(
              bar: h.bar,
              perSide: per,
              onBarTap: () {
                final id = h.exerciseId ?? '';
                final next = h.bar == 20 ? 15.0 : (h.bar == 15 ? 10.0 : 20.0);
                setState(() => _bars[id] = next);
                final loaded = per.fold(0.0, (a, b) => a + b);
                _setLoad(h.group, next + 2 * loaded);
              },
              onTakeOff: () {
                if (per.isEmpty) return;
                // Off comes the outer plate, exactly as loaded.
                final left = per.sublist(0, per.length - 1);
                _loaded[h.group.first.position] = left;
                _setLoad(h.group, h.bar + 2 * left.fold(0.0, (a, b) => a + b));
              },
            ),
            const SizedBox(height: 8),
            PlateRack(
              onAdd: (p) {
                if (per.length >= 5) return;
                final now = [...per, p];
                _loaded[h.group.first.position] = now;
                _setLoad(h.group, h.bar + 2 * now.fold(0.0, (a, b) => a + b));
              },
            ),
          ],
        );
      case _Load.dumbbell:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DumbbellPicture(kg: kg ?? kDumbbells.first),
            const SizedBox(height: 8),
            WeightPicker(values: kDumbbells, value: kg ?? kDumbbells.first, shape: WeightShape.hex, onPick: (v) => _setLoad(h.group, v)),
          ],
        );
      case _Load.kettlebell:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KettlebellPicture(kg: kg ?? kKettlebells.first),
            const SizedBox(height: 8),
            WeightPicker(values: kKettlebells, value: kg ?? kKettlebells.first, shape: WeightShape.bell, onPick: (v) => _setLoad(h.group, v)),
          ],
        );
      case _Load.pin:
        final machine = h.exercise != null && _loadOf(h.exercise!.equipment) == _Load.pin;
        return PinStack(step: machine ? 5 : 2.5, max: 150, value: kg ?? 5, onPick: (v) => _setLoad(h.group, v));
      case _Load.none:
        return Container(
          height: 96,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(48), side: BorderSide(color: c.hairline)),
          ),
          child: Text('Nothing to load', style: SandType.footnote.copyWith(color: c.textTertiary)),
        );
    }
  }

  /// §6: the ring, the Start / Stop button and "Other number".
  Widget _holdPanel(_Hand h, bool holding, SetLogRow? lastRow) {
    final c = context.signal;
    final position = h.position;
    final target = h.row?.seconds ?? 30;
    final begin = _holdBegin;
    int seconds = 0;
    int? countdown;
    if (holding && begin != null) {
      final d = begin.difference(appNow());
      if (d > Duration.zero) {
        countdown = (d.inMilliseconds / 1000).ceil().clamp(1, 3);
      } else {
        seconds = appNow().difference(begin).inSeconds;
      }
    }
    final best = _lastSets[h.exerciseId]?.map((r) => r.seconds ?? 0).fold(0, (a, b) => a > b ? a : b);
    final lastText = lastRow?.seconds == null ? null : 'Last time ${lastRow!.seconds} s${best != null && best > 0 ? ' · best $best s' : ''}';
    final running = holding && countdown == null;
    final reached = running && seconds >= target;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        HoldRing(seconds: seconds, target: target, countdown: countdown, lastText: lastText),
        const SizedBox(height: 12),
        SandButton(
          !_live
              ? 'Log the seconds'
              : running
              ? 'Stop · log $seconds s'
              : holding
              ? 'Cancel'
              : 'Start',
          color: reached ? c.recovery : c.sand,
          height: 66,
          onTap: !_live
              ? () => _otherSeconds(position)
              : holding
              ? () => _holdStop(position)
              : () => _holdStart(position),
        ),
        if (_live)
          SandButton('Other number', color: c.textSecondary, kind: SandButtonKind.text, height: 40,
              onTap: () => _otherSeconds(position)),
      ],
    );
  }
}

/// The hero number moves up 8 pt and settles whenever its value changes.
class _Bump extends StatelessWidget {
  const _Bump({required this.value, required this.child});
  final String value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(value),
      tween: Tween(begin: 8, end: 0),
      duration: Motion.base,
      curve: Motion.settle,
      builder: (_, v, ch) => Transform.translate(offset: Offset(0, -v), child: ch),
      child: child,
    );
  }
}

String rpeWords(double r) => switch (r.round()) {
  0 => '0, rest',
  1 => '1, very, very easy',
  2 => '2, easy',
  3 => '3, moderate',
  4 => '4, somewhat hard',
  5 || 6 => '${r.round()}, hard',
  7 || 8 => '${r.round()}, very hard',
  9 => '9, very, very hard',
  _ => '10, maximal',
};

/// A finished session: what you did, what it cost, what it set.
class SessionSummaryScreen extends StatelessWidget {
  const SessionSummaryScreen({super.key, required this.sessionId});
  final int sessionId;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    return FutureBuilder(
      future: sessionSummary(db, sessionId),
      builder: (context, snap) {
        final d = snap.data;
        if (d == null || d.session == null) return const ReadingPage(children: []);
        final s0 = d.session!;
        final sets = d.sets;
        final strap = d.load == null || d.meanHr == null ? null : (meanHr: d.meanHr!, load: d.load!);
        final mins = s0.endUtc == null ? 0.0 : (s0.endUtc! - s0.startUtc) / 60;
        final done = d.done;
        final prs = d.prs;
        final groups = <int, List<SetLogRow>>{};
        for (final r in sets) {
          groups.putIfAbsent(r.position, () => []).add(r);
        }
        return ReadingPage(
          children: [
            ReadingHero(
              eyebrow: s0.title,
              value: Quantity.of('${mins.round()}', 'min'),
              color: c.strain,
              story:
                  '${hhmm(DateTime.fromMillisecondsSinceEpoch(s0.startUtc * 1000))} to '
                  '${s0.endUtc == null ? 'now' : hhmm(DateTime.fromMillisecondsSinceEpoch(s0.endUtc! * 1000))}'
                  '${s0.rpe == null ? '' : ', effort ${s0.rpe!.round()} of 10'}${prs.isEmpty ? '' : ', ${prs.length} PR${prs.length == 1 ? '' : 's'}'}.',
            ),
            const SizedBox(height: Gap.s16),
            StatGrid([
              if (s0.rpe != null)
                Stat('Session load', Quantity.of('${sessionLoad(s0.rpe!, mins).round()}', 'AU'), c.strain, note: 'effort × minutes'),
              Stat('Volume', Quantity.of(volume(done).round().toString(), 'kg'), c.strain, note: '${done.length} working sets'),
              if (strap != null) Stat('Heart rate', Quantity.of('${strap.meanHr.round()}', 'bpm avg'), c.heart, note: 'from the strap'),
              if (strap != null) Stat('Load', Quantity.of(strap.load.toStringAsFixed(1), 'pts'), c.strain, note: 'heart-rate cost'),
              // No heart data for the session: said, never estimated (S5).
              if (strap == null && s0.endUtc != null) Stat('Load', Quantity.none, c.strain, note: 'not measured'),
            ]),
            if (s0.endUtc != null)
              SessionHeart(
                start: s0.startUtc,
                end: s0.endUtc!,
                ticks: [
                  for (final r in sets)
                    if (r.done && r.loggedAtUtc != null) r.loggedAtUtc!,
                ],
              ),
            if (prs.isNotEmpty) ...[
              const SandSectionTitle('Records', top: Gap.s32),
              SandGroup(children: [
                for (final p in prs)
                  SandRow(
                    title: sets.firstWhere((r) => r.exerciseId == p.exerciseId).title,
                    value: '${p.kg % 1 == 0 ? p.kg.toStringAsFixed(0) : p.kg} kg × ${p.reps}',
                    valueColor: c.sand,
                    valueNote: p.estimate == null ? null : 'e1RM ${p.estimate!.toStringAsFixed(1)} kg',
                  ),
              ]),
            ],
            const SandSectionTitle('What you did', top: Gap.s32),
            for (final g in (groups.keys.toList()..sort()).map((k) => groups[k]!)) ...[
              Text(g.first.title, style: SandType.headline.copyWith(color: c.text)),
              const SizedBox(height: Gap.s4),
              if (g.every((r) => !r.done))
                Text('Skipped', style: SandType.body.copyWith(color: c.textTertiary))
              else
                DataTableView(
                  columns: const [('Set', false), ('Weight', true), ('Reps', true), ('Time', true), ('Done', true)],
                  rows: [
                    for (final r in g)
                      [
                        '${r.setIndex + 1}',
                        r.kg == null ? '–' : '${r.kg} kg',
                        r.reps == null ? '–' : '${r.reps}',
                        r.seconds == null ? '–' : '${(r.seconds! / 60).toStringAsFixed(1)} min',
                        r.done ? 'yes' : 'no',
                      ],
                  ],
                ),
              const SizedBox(height: Gap.s12),
            ],
            if (s0.notes.isNotEmpty) ...[
              const SandSectionTitle('Notes', top: Gap.s32),
              Text(s0.notes, style: SandType.body.copyWith(color: c.textSecondary)),
            ],
            const SizedBox(height: Gap.s32),
            sessionActions(
              context,
              onEdit: () => Navigator.of(context).push(SandRoute(settings: const RouteSettings(name: 'session'), builder: (_) => SessionScreen(sessionId: sessionId))),
              onDelete: () async {
                await db.deleteTrainingSession(sessionId);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}
