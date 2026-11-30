import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart'
    show IllnessWatch, kMorningMinNights, stressLearned;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart' show AppDatabase, StrapGap, TrainingSessionRow;

import '../data/clock.dart';
import '../data/eating.dart';
import '../data/plan_cost.dart';
import '../data/add_suggestion.dart' show addDay;
import '../data/profile.dart';
import '../data/findings.dart' show hm;
import '../data/gaps.dart';
import '../data/database.dart';
import '../data/days.dart' show StoredDay, dayKey;
import '../data/history.dart';
import '../data/live_session.dart';
import '../data/nightly.dart';
import '../data/tank.dart';
import '../data/today_data.dart';
import '../data/tonight.dart';
import '../data/training.dart';
import '../devices/notify/engine.dart' show PlannedNews;
import '../data/verdict.dart';
import '../design/charts.dart';
import '../design/components.dart' show hoursMinutesLong;
import '../design/sand_dashboard.dart';
import '../design/sand_day_line.dart';
import '../design/sand_day_share.dart';
import '../design/sand_gaps.dart';
import '../design/sand_motion.dart' show SandBreathe;
import '../design/sand_day.dart';
import '../design/sand_days.dart';
import '../design/sand_icons.dart';
import '../design/sand_parts.dart';
import '../design/sand_strap.dart' show BatteryRing;
import '../design/sand_tide.dart';
import '../design/sand_tide_slide.dart';
import '../today/today_model.dart' show ReservePoint;
import '../devices/phone_places.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import 'activity_screen.dart';
import 'day_marks.dart';
import 'detail_screens.dart';
import 'gap_cards.dart';
import 'gap_words.dart';
import 'no_night_cards.dart';
import 'reading_data.dart' show baselineOf;
import 'strap_entry.dart';
import 'stress_screen.dart';
import 'tab_common.dart' show openPage, LiveReading, PullSyncHeader;
import 'training/training_section.dart' show sessionPage;
import 'you_screen.dart';

/// Today: how am I, what should I do, and how the day is going, live
/// (docs/design/tabs.md). The hero is Reserve now; three tiles show the day
/// so far as pictures; the timeline puts the past above Now and what is next
/// below it.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, this.day});

  /// A past day to open on (its waking date); null for today, live.
  final DateTime? day;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
  Timer? _tick;
  /// The day the content shows (null: today, live). It changes only once
  /// that day has loaded, so the old day stays up instead of a blank gap.
  DateTime? _day;

  /// The day picked in the week strip; moves at once so its circle slides.
  DateTime? _picked;
  PastDay? _shown;
  bool _shownLoaded = false;
  int _loads = 0;

  /// A past day's step count as stored, for when the phone no longer has it.
  int? _storedSteps;

  Future<(PastDay?, int?)> _loadPast(AppDatabase db, DateTime day) async {
    final p = await loadDay(db, day);
    final row = p == null ? null : await db.dayFor(dayKey(p.tank.wake));
    return (p, row == null ? null : StoredDay(row).steps);
  }

  /// Loads [day] and swaps it in when ready; a later pick wins.
  void _show(DateTime day) {
    final n = ++_loads;
    _loadPast(AppScope.dbOf(context), day).then((r) {
      if (!mounted || n != _loads) return;
      setState(() {
        _day = day;
        _shown = r.$1;
        _storedSteps = r.$2;
        _shownLoaded = true;
      });
    });
  }

  List<DateTime> _dates = const [];

  // Gaps (docs/design/data-gaps-and-notifications.md §3): the gaps record of
  // the last 14 days, when the strap went off the wrist, and the Back card
  // already put away.
  GapState _gap = const NoGap();
  List<StrapGap> _gaps = const [];
  String? _gapsFor;
  DateTime? _offSince;
  int? _backGone;

  void _loadGaps(GapState gap, DateTime now) {
    final key = '${gap.runtimeType}|${now.hour}|${now.day}|${strapNow().contact?.at}';
    if (_gapsFor == key) return;
    _gapsFor = key;
    final db = AppScope.dbOf(context);
    () async {
      final gaps = await db.gapsBetween(now.subtract(const Duration(days: 14)), now);
      int? gone;
      try {
        gone = (await SharedPreferences.getInstance()).getInt('backCard.gone');
      } catch (_) {}
      if (!mounted || _gapsFor != key) return;
      setState(() {
        _gaps = gaps;
        _backGone = gone;
      });
    }();
  }
  String? _datesFor;
  bool _datesLoaded = false;
  // Today's plan and what depends on it, loaded together once per day and
  // whenever a bout or Load changes.
  WeekPlan? _week;
  HardDays? _hard;
  String? _extrasFor;

  // The session in progress or just finished, from the training log.
  StreamSubscription<List<TrainingSessionRow>>? _sessionsSub;
  Timer? _second;
  TrainingSessionRow? _openSession;
  TrainingSessionRow? _lastEnded;
  SessionSummary? _doneSummary;
  int? _doneFor;

  void _onSessions(List<TrainingSessionRow> rows) {
    final now = appNow();
    final today = dateOnly(now);
    TrainingSessionRow? open, ended;
    for (final r in rows) {
      final start = DateTime.fromMillisecondsSinceEpoch(r.startUtc * 1000);
      if (r.endUtc == null) {
        if (dateOnly(start) == today && (open == null || r.startUtc > open.startUtc)) open = r;
      } else if (r.endUtc! * 1000 <= now.millisecondsSinceEpoch && (ended == null || r.endUtc! > ended.endUtc!)) {
        ended = r;
      }
    }
    if (!mounted) return;
    setState(() {
      _openSession = open;
      _lastEnded = ended;
    });
    // A once-a-second clock only while a session is open.
    if (open != null && _second == null) {
      _second = Timer.periodic(const Duration(seconds: 1), (_) {
        liveSession.sampleHr(strapHeartRate());
        if (mounted) setState(() {});
      });
    } else if (open == null) {
      _second?.cancel();
      _second = null;
    }
    if (ended != null && _doneFor != ended.id) {
      final id = _doneFor = ended.id;
      sessionSummary(AppScope.dbOf(context), id).then((v) {
        if (mounted && _doneFor == id) setState(() => _doneSummary = v);
      });
    }
  }

  void _go(DateTime? day) {
    addDay.value = day;
    setState(() => _picked = day);
    if (day != null) return _show(day);
    _loads++;
    setState(() {
      _day = null;
      _shown = null;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_datesLoaded) {
      _datesLoaded = true;
      final db = AppScope.dbOf(context);
      if (widget.day != null) {
        _day = _picked = widget.day;
        _show(widget.day!);
      }
      _sessionsSub = db.watchTrainingSessions().listen(_onSessions);
      _loadPlace();
    }
  }

  /// Where the window's sun and moon are seen from: the last fix, refreshed
  /// once a day when location is already allowed (never asks here).
  SkyPlace? _place;

  // Where Reserve's scale sits on the window (scene points), so the sun's
  // disc never lands on it (TideScene.at's avoid).
  final _beachKey = GlobalKey();
  final _scaleKey = GlobalKey();
  final _verdictKey = GlobalKey();
  double? _scaleY;

  // A long sentence pushes the verdict down: the horizon follows it, so the
  // scale and its words never sit on the bright sea.
  double _horizon = Tide.horizon;

  void _measureScale() {
    // While sliding the verdict is the moment's, not the page's.
    if (!mounted || _slide.value != null) return;
    final beach = _beachKey.currentContext?.findRenderObject() as RenderBox?;
    final scale = _scaleKey.currentContext?.findRenderObject() as RenderBox?;
    final verdict = _verdictKey.currentContext?.findRenderObject() as RenderBox?;
    double? y;
    var horizon = Tide.horizon;
    if (beach != null && beach.attached) {
      // The window starts Tide.above over the top of the screen.
      final top = beach.localToGlobal(Offset.zero).dy + Tide.above;
      // The scale's bar is its first 14 pt. A button hides what is behind
      // it: only the room under it is kept clear.
      final bar = (_scaleKey.currentWidget as KeyedSubtree?)?.child is ReserveScale;
      if (scale != null && scale.attached) y = scale.localToGlobal(Offset(0, bar ? 7 : math.max(7, scale.size.height - 14))).dy - top;
      if (verdict != null && verdict.attached) {
        final bottom = verdict.localToGlobal(Offset(0, verdict.size.height)).dy - top;
        horizon = (bottom + Gap.s12).clamp(Tide.horizon, Tide.horizonLowest);
      }
    }
    final sameY = y == _scaleY || (y != null && _scaleY != null && (y - _scaleY!).abs() < 1);
    if (sameY && (horizon - _horizon).abs() < 1) return;
    setState(() {
      _scaleY = y;
      _horizon = horizon;
    });
  }

  /// What sits under the verdict, keyed so the sun and moon keep off it.
  Widget? _keyed(Widget? below) => below == null ? null : KeyedSubtree(key: _scaleKey, child: below);

  /// The moment shown while sliding the window; null at rest.
  final _slide = ValueNotifier<DateTime?>(null);

  /// Today as the window slides through it: from falling asleep last night
  /// to bedtime, Reserve from the night's refill, the day's line and the
  /// forecast.
  TideDay? _tideDay(TankToday t, TonightPlan? plan, double? live, DateTime now) {
    final r = t.reserve;
    if (r == null || live == null) return null;
    final from = DateTime.fromMillisecondsSinceEpoch(t.night.onset * 1000);
    final to = plan?.inBedBy ?? r.bedtime;
    if (!from.isBefore(t.wake) || !now.isBefore(to)) return null;
    double along(List<ReservePoint> pts, DateTime m) {
      if (m.isBefore(pts.first.time) || pts.length == 1) return pts.first.value;
      for (var i = 1; i < pts.length; i++) {
        final a = pts[i - 1], b = pts[i];
        if (!m.isAfter(b.time)) {
          final span = b.time.difference(a.time).inSeconds;
          final k = span <= 0 ? 1.0 : m.difference(a.time).inSeconds / span;
          return a.value + (b.value - a.value) * k;
        }
      }
      return pts.last.value;
    }

    final day = [
      ReservePoint(t.wake, r.wakeValue),
      for (final p in r.past)
        if (p.time.isAfter(t.wake) && p.time.isBefore(now)) p,
      ReservePoint(now, live),
    ];
    final ahead = [
      ReservePoint(now, live),
      for (final p in r.forecast)
        if (p.time.isAfter(now) && p.time.isBefore(to)) p,
      ReservePoint(to, r.bedtimeValue),
    ];
    double reserveAt(DateTime m) {
      if (m.isBefore(t.wake)) {
        final k = m.difference(from).inSeconds / t.wake.difference(from).inSeconds;
        return r.yesterdayEnd + (r.wakeValue - r.yesterdayEnd) * (1 - math.pow(1 - k.clamp(0.0, 1.0), 1.7));
      }
      return m.isAfter(now) ? along(ahead, m) : along(day, m);
    }

    return TideDay(
      from: from,
      wake: t.wake,
      now: now,
      to: to,
      place: _place ?? skyPlaceFromZone(now),
      reserveAt: reserveAt,
      spans: [
        for (final b in t.bouts)
          if (b.isTraining || b.points >= 1) (start: b.start, end: b.end, name: b.label, planned: false, points: b.points),
      ],
    );
  }

  /// Today's share picture around the day's rows, set by the page.
  DayShareCard Function(List<Widget> rows, String? note)? _shareCard;
  Future<void> _loadPlace() async {
    try {
      await _readPlace();
    } catch (_) {
      // No settings store (tests) or no fix: the time zone stands in.
    }
  }

  Future<void> _readPlace() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble('sky.lat'), lon = prefs.getDouble('sky.lon'), at = prefs.getInt('sky.at') ?? 0;
    if (lat != null && lon != null && mounted) setState(() => _place = (lat: lat, lon: lon));
    if (DateTime.now().millisecondsSinceEpoch - at < const Duration(days: 1).inMilliseconds) return;
    final allowed = await PhonePlaces.status();
    if (allowed != PlacesPermission.always && allowed != PlacesPermission.whenInUse) return;
    final fix = await PhonePlaces.current();
    if (fix == null) return;
    await prefs.setDouble('sky.lat', fix.lat);
    await prefs.setDouble('sky.lon', fix.lon);
    await prefs.setInt('sky.at', DateTime.now().millisecondsSinceEpoch);
    if (mounted) setState(() => _place = (lat: fix.lat, lon: fix.lon));
  }

  /// Reserve when you last looked at Today, for "−6 since 08:10" beside the
  /// number (your-day-tide.md §5). Rolled once per visit: on opening and on
  /// coming back to the app.
  ({double value, DateTime at})? _seen;
  bool _seenRolled = false;

  Future<void> _rollSeen(double live, DateTime now) async {
    if (_seenRolled) return;
    _seenRolled = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getDouble('today.seen.v'), at = prefs.getInt('today.seen.at');
      if (v != null && at != null && mounted) setState(() => _seen = (value: v, at: DateTime.fromMillisecondsSinceEpoch(at)));
      await prefs.setDouble('today.seen.v', live);
      await prefs.setInt('today.seen.at', now.millisecondsSinceEpoch);
    } catch (_) {
      // No settings store (tests): the line counts from waking.
    }
  }

  /// "−6 since 08:10", or since waking when you have not looked yet today.
  String? _sinceLine(TankToday t, double live, DateTime now) {
    String moved(double d) => d.round() == 0 ? 'steady' : '${d < 0 ? '−' : '+'}${d.round().abs()}';
    final s = _seen;
    if (s != null && s.at.isAfter(t.wake) && now.difference(s.at).inMinutes >= 10) {
      return '${moved(live - s.value)} since ${hhmm(s.at)}';
    }
    final woke = t.reserve?.wakeValue ?? t.morning.score;
    return woke == null ? null : '${moved(live - woke)} since waking';
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _seenRolled = false;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    planVersion.addListener(_planChanged);
  }

  void _planChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _slide.dispose();
    _tick?.cancel();
    _second?.cancel();
    _sessionsSub?.cancel();
    planVersion.removeListener(_planChanged);
    addDay.value = null;
    super.dispose();
  }

  void _openStrap() {
    final page = strapScreen();
    if (page != null) _open(page);
  }

  void _open(Widget page) => openPage(context, page);

  void _loadExtras(TankToday? t, DayToday? d, DateTime now) {
    final load = t?.loadSoFar ?? d?.loadSoFar;
    final key = '${now.year}-${now.month}-${now.day}|${t?.bouts.length}|${load?.round()}|${planVersion.value}';
    if (_extrasFor == key) return;
    _extrasFor = key;
    final db = AppScope.dbOf(context);
    () async {
      // Planned sessions only feed their reminders: Today shows no program.
      final due = await dueSessions(db, now);
      final week = await weekPlan(db, now, todayLoad: load);
      final hard = await hardDays(db, now);
      notifyPlanned([
        for (final d in due)
          if (d.doneToday == null && !d.later && scheduleOf(d.session).at != null)
            PlannedNews(
              id: '${d.session.id}',
              name: d.session.name,
              at: _planAt(now, scheduleOf(d.session).at!),
              exercises: (await db.itemsOf(d.session.id)).length,
            ),
      ]);
      if (!mounted || _extrasFor != key) return;
      setState(() {
        _week = week;
        _hard = hard;
      });
    }();
  }

  static DateTime _planAt(DateTime now, String at) {
    final p = at.split(':');
    return DateTime(now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
  }

  /// The days with a night, and today, which always has its live page.
  List<DateTime> get _days {
    final today = dateOnly(appNow());
    return [for (final d in _dates) if (d.isBefore(today)) d, today];
  }

  /// Reloads the days with a night when a new night arrives or the date
  /// turns, so this morning's night is not mistaken for the latest day.
  void _loadDates(int? lastWake, DateTime now) {
    final key = '${dateOnly(now)}|$lastWake';
    if (_datesFor == key) return;
    _datesFor = key;
    daysWithNights(AppScope.dbOf(context)).then((d) {
      if (mounted && _datesFor == key) setState(() => _dates = d);
    });
  }

  /// One day back (−1) or forward (1) among the days with a night.
  void _step(int by) {
    if (_dates.isEmpty) return;
    final days = _days;
    final shown = _picked ?? days.last;
    final i = days.indexOf(shown) + by;
    if (i < 0 || i >= days.length) return;
    _go(i == days.length - 1 && widget.day == null ? null : days[i]);
  }

  @override
  Widget build(BuildContext context) {
    final now = appNow();
    final data = TodayScope.of(context);
    _gap = data.gap;
    _loadGaps(_gap, now);
    _loadDates(data.picture?.last.wake, now);
    if (_day == null) {
      return _page(data.tank, data.picture, now, loaded: data.loaded, anyNight: data.anyNight, past: false);
    }
    // Same tree as today's, so moving to or from today animates too.
    final p = _shown;
    return _page(
      p?.tank,
      p?.picture,
      p?.end ?? now,
      loaded: _shownLoaded,
      anyNight: true,
      past: !(p?.isToday ?? false),
    );
  }

  static const _weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  /// "Monday 19 October".
  static String _dateTitle(DateTime d) => '${_weekdayNames[d.weekday - 1]} ${d.day} ${_monthNames[d.month - 1]}';

  /// The line under the date and whether it is a warning (ember): §3.1 rows
  /// 2–9. Null: none (no strap paired).
  (String, bool)? _headerLine(
    ({bool connected, double? pct, bool charging, double? hoursLeft, DateTime? lastSyncAt})? g, {
    required DateTime now,
  }) {
    if (g == null) return null;
    final st = strapNow();
    if (st.worn == false) {
      _offSince ??= now;
    } else {
      _offSince = null;
    }
    return todayHeaderLine(HeaderInput(
      connected: g.connected,
      pct: g.pct,
      charging: g.charging,
      lastSyncAt: g.lastSyncAt,
      contact: st.contact,
      gap: _gap,
      now: now,
      syncing: st.syncing,
      offWristFor: _offSince == null ? null : now.difference(_offSince!),
    ));
  }

  Widget _page(
    TankToday? t,
    SleepPicture? pic,
    DateTime now, {
    required bool loaded,
    required bool anyNight,
    required bool past,
  }) {
    final c = context.signal;
    final plan = pic == null ? null : TonightPlan.of(pic, tank: t);
    final live = t?.reserveNow(now);
    final r = t?.reserve;
    // Today's Readings follow new data, so pull to sync on them shows the
    // sync; a past day's stay as opened.
    Widget follow(Widget Function(TankToday tank, DateTime now) page) =>
        past ? page(t!, now) : LiveReading((d) => page(d.tank ?? t!, appNow()));

    final mode = past
        ? TodayMode.day
        : todayMode(now, open: _openSession, lastEnded: _lastEnded, plan: plan);
    final eveningMode = mode == TodayMode.evening && plan?.inBedBy != null;
    final lateNow = eveningMode && plan!.late;
    // The hero is the bedtime itself ("22:30 in bed by") until it has passed.
    final bedHero = eveningMode && !lateNow;
    final summary = _doneSummary;
    final ended = _lastEnded;
    final load = summary?.load;
    final top = summary?.topPr;
    String sentence;
    if (lateNow) {
      sentence = 'Sleep as soon as you can. You need ${hm(plan.need)} of sleep.';
    } else if (!past && gapSentence(_gap, noNight: t == null) != null) {
      sentence = gapSentence(_gap, noNight: t == null)!;
    } else if (past) {
      final lead = t == null ? 'Nothing recorded this day.' : 'Slept ${hoursMinutesLong(t.night.asleep / 60)}.';
      sentence = live == null ? lead : '$lead Reserve ended the day at ${live.round()}.';
    } else {
      sentence = todaySentence(TodayVerdictInput(
        tank: t,
        picture: pic,
        plan: plan,
        now: now,
        anyNight: anyNight,
        lastSession: mode == TodayMode.after && ended != null && load != null
            ? (
                title: ended.title,
                cost: load,
                record: top == null ? null : 'A ${summary!.titleOf(top).toLowerCase()} record',
                end: DateTime.fromMillisecondsSinceEpoch(ended.endUtc! * 1000),
              )
            : null,
        // The bedtime difference needs the day's Load without the session,
        // which the tank cannot give: the whole training allowance stands in.
        tonightEarlierMin: plan == null ? null : (plan.training / 60).round(),
      ));
    }

    final gapNow = _gap;
    // A first start with no strap paired: pairing comes before wearing.
    final unpaired = !past && t == null && !anyNight && strapGlance() == null;
    if (unpaired) sentence = 'Pair your strap, then wear it tonight.';
    final fullSentence = !past && gapNow is NightCutShort ? '$sentence ${nightCutLine(gapNow, confirmed: gapNow.confirmed)}' : sentence;
    final normal = t == null ? null : baselineOf(t.morningsByDay).normal;
    // A night under 3 h has no Reserve but is not "learning" (S2).
    final learning = t != null && t.morning.score == null && t.night.asleep >= kMinScoredSleepSeconds;
    final noNight = t == null && !past;
    final shownDay = _day ?? now;
    if (!past) _loadExtras(t, TodayScope.of(context).day, now);
    if (!past && live != null) _rollSeen(live, now);
    // The window is up from the first frame, so loading never swaps a plain
    // page for the beach; the skeleton sits on it in the sky's ink.
    final onWindow = mode != TodayMode.live;
    final width = MediaQuery.sizeOf(context).width - 2 * Gap.margin;
    final scene = TideScene.at(
      moment: now,
      place: _place ?? skyPlaceFromZone(now),
      reserve: live,
      colors: c,
      width: width,
      avoid: _scaleY,
      horizon: _horizon,
      sandTo: _WindowCard.sandTo,
    );
    final tide = past || t == null ? null : _tideDay(t, plan, live, now);
    TideScene sceneAt(DateTime m) => TideScene.at(
          moment: m,
          place: tide?.place ?? _place ?? skyPlaceFromZone(now),
          reserve: tide?.reserveAt(m) ?? live,
          colors: c,
          width: width,
          avoid: _slide.value == null ? _scaleY : null,
          horizon: _horizon,
          sandTo: _WindowCard.sandTo,
        );
    _shareCard = !loaded || t == null
        ? null
        : (rows, note) => DayShareCard(
              scene: TideScene.at(moment: now, place: _place ?? skyPlaceFromZone(now), reserve: live, colors: c, width: DayShareCard.width),
              date: _dateTitle(shownDay),
              value: live?.round().toString(),
              label: live == null ? null : (past ? 'Reserve at day end' : 'Reserve now'),
              word: live == null ? null : todayWord(t),
              note: note,
              rows: rows,
            );
    Widget inked(Widget w) => TideInk(scene: scene, child: w);
    final VoidCallback? openReserve = t == null
        ? null
        : t.reserve == null
        ? () => _open(follow((t, _) => RecoveryScreen(tank: t)))
        : () => _open(follow((t, now) => ReserveScreen(tank: t, now: now)));

    final window = KeyedSubtree(
      key: _beachKey,
      child: tide == null
          ? GestureDetector(onTap: openReserve, child: TideBeach(scene: scene))
          : TideWindow(day: tide, moment: _slide, scene: sceneAt, onTap: openReserve),
    );
    final page = SandPage(
      title: '',
      tone: Tone.today,
      header: ListenableBuilder(
        listenable: strapListenable(),
        builder: (context, _) {
          final live = mode == TodayMode.live && strapConnected();
          final line = past || !loaded ? null : (live ? ('Live from your strap', false) : _headerLine(strapGlance(), now: now));
          return PullSyncHeader(builder: (sync) => PeriodHeader(
            syncLine: sync,
            title: _dateTitle(shownDay),
            line: line?.$1,
            lineColor: live ? c.strain : (line?.$2 == true ? c.load : c.textSecondary),
            latestLabel: _day != null ? 'Latest' : null,
            onLatest: () => _go(null),
            dropDown: DayMarksBuilder(
              since: _dates.isEmpty ? null : _dates.first,
              builder: (context, marks) => DaySwitcher(
                inCard: true,
                selected: _picked ?? dateOnly(appNow()),
                days: _days,
                today: appNow(),
                tone: Tone.today,
                marks: marks,
                onSelect: (d) => _go(d == dateOnly(appNow()) && widget.day == null ? null : d),
              ),
            ),
            actions: [
              if (_day == null) _StrapAvatar(onTap: () => _open(const YouScreen())),
            ],
          ));
        },
      ),
      onRefresh: past ? null : strapSync,
      turn: (_day, loaded),
      children: [
        if (!loaded)
          _WindowCard(window: window, child: _VerdictSkeleton(color: scene.inkLine))
        else ...[
          if (onWindow)
          _WindowCard(
            window: window,
            // The scale on glass at the card's foot, following the slide.
            foot: bedHero || learning || live == null
                ? null
                : ValueListenableBuilder<DateTime?>(
                    valueListenable: _slide,
                    builder: (context, m, _) => ReserveGlass(
                      now: live,
                      woke: t?.morning.score,
                      bed: past || lateNow ? null : r?.bedtimeValue,
                      usual: normal,
                      at: m == null || tide == null ? null : tide.reserveAt(m),
                    ),
                  ),
            child: KeyedSubtree(
            key: _verdictKey,
            child: ValueListenableBuilder<DateTime?>(
            valueListenable: _slide,
            builder: (context, m, rest) {
              if (m == null || tide == null) return rest!;
              final sm = sceneAt(m);
              return TideInk(
                scene: sm,
                child: VerdictBlock(
                  sentence: tide.momentLine(m),
                  value: tide.reserveAt(m)?.round().toString(),
                  label: 'Reserve at ${hhmm(m)}',
                  word: m.isAfter(now) ? 'forecast' : null,
                  wordColor: sm.ink2,
                  onTap: openReserve,
                ),
              );
            },
            child: inked(GestureDetector(
            // Swipe the verdict to step a day back or forward.
            onHorizontalDragEnd: (e) => _step((e.primaryVelocity ?? 0) > 0 ? -1 : 1),
            child: VerdictBlock(
              // Where this morning's refill lands (screens/opening.dart).
              opening: !past && widget.day == null && !eveningMode,
              // The number flies into Reserve's Reading, where it reads the same.
              shared: bedHero || live == null || past ? null : 'reserve-now',
              sentence: fullSentence,
              // Late, the sentence says sleep now and the number is Reserve.
              value: bedHero ? hhmm(plan!.inBedBy!) : live?.round().toString(),
              valueColor: bedHero ? scene.sleep : null,
              label: bedHero ? 'in bed by' : (live == null ? null : (past ? 'Reserve at day end' : 'Reserve now')),
              // How it moved since you last looked; the sentence says how it is.
              word: bedHero ? '${hm(plan!.need)} of sleep' : (live == null || past ? null : _sinceLine(t!, live, now)),
              wordColor: bedHero ? scene.ink2 : scene.reserve,
              // On the window: the slim scale, so the number has its 0–100.
              below: _keyed(bedHero
                  ? null
                  : learning
                  ? _LearningBelow(nights: t.morning.baselineNights)
                  : live == null
                  ? (unpaired
                        ? _PairStrap(onTap: _openStrap)
                        : noNight && anyNight && !gapExplainsNoNight(gapNow)
                        ? _SyncNow()
                        : null)
                  : null),
              onTap: openReserve,
            ),
          )),
          ),
          ),
          ),
          ..._gapCards(now, past: past, t: t, pic: pic, plan: plan),
          if (learning) ...[
            const SizedBox(height: Gap.s12),
            Text(
              '${t.relearnNightsToGo != null ? 'Re-learning your normal' : 'SAND is learning your normal'} HRV, resting heart rate and sleep. Wear the strap each night.',
              style: SandType.footnote.copyWith(color: c.textSecondary),
            ),
          ],
          // Reserve seeded from a WHOOP or NOOP export (switching-from-whoop-noop.md).
          if (!learning && t != null && t.morning.score != null && t.morning.importedNights > 0) ...[
            const SizedBox(height: Gap.s12),
            Text(
              'Reserve uses ${t.morning.importedNights} ${t.morning.importedNights == 1 ? 'night' : 'nights'} from your earlier app until SAND has measured its own.',
              style: SandType.footnote.copyWith(color: c.textSecondary),
            ),
          ],
          if (t?.illness != null && t!.illness!.state != IllnessWatch.clear) ...[
            const SizedBox(height: Gap.s16),
            _IllnessNote(t.illness!.state, t.illness!.reasons),
          ],
          if (t != null) ..._body(mode, t, pic, plan, now, past),
        ],
      ],
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureScale());
    return page;
  }

  /// The Back card and the Strap card (§3.3, §3.2), and in a no-night state
  /// the cards that stay: Next, So far today, Yesterday, Tonight.
  List<Widget> _gapCards(DateTime now, {required bool past, required TankToday? t, required SleepPicture? pic, required TonightPlan? plan}) {
    if (past) return const [];
    final gap = _gap;
    final c = context.signal;
    const space = SizedBox(height: Gap.s16);
    final st = strapNow();
    final run = lastRun(_gaps);
    final backBody = backCardBody(_gaps, gap: gap, now: now);
    final lostGap = gap is DaysMissing || gap is OffWristLastNight;
    final showBack = lostGap && run != null && backBody != null && _backGone != run.end.millisecondsSinceEpoch ~/ 1000 && strapConnected();
    final away = gap is ProbablyFlat || gap is NotSeen;
    final contact = gap is ProbablyFlat ? gap.last : st.contact;
    final noNight = t == null;
    final dayNow = TodayScope.of(context).day;
    final last = pic?.last;
    final lastWake = last == null ? null : DateTime.fromMillisecondsSinceEpoch(last.wake * 1000);
    return [
      if (showBack) ...[
        space,
        st.syncing
            ? const BackCard.downloading()
            : BackCard.done(
                body: backBody,
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setInt('backCard.gone', run.end.millisecondsSinceEpoch ~/ 1000);
                  if (mounted) setState(() => _backGone = run.end.millisecondsSinceEpoch ~/ 1000);
                },
              ),
      ],
      if (away && contact != null) ...[
        space,
        StrapCard(contact: contact, gap: gap, now: now, onOpen: () => _openStrap()),
      ],
      if (noNight && (TodayScope.of(context).anyNight || dayNow != null)) ...[
        space,
        if (dayNow != null) ...[
          SoFarNoNightCard(day: dayNow, now: now, flat: gap is ProbablyFlat),
          if (dayNow.sessions.isNotEmpty || dayNow.bouts.any((b) => b.session == null)) ...[space, ActivityNoNightCard(day: dayNow)],
        ] else
          SandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('So far today', style: SandType.headline.copyWith(color: c.text)),
                const SizedBox(height: Gap.s4),
                Text(
                  gap is ProbablyFlat ? 'Not measured today: strap flat' : 'Not measured yet today',
                  style: SandType.subhead.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        if (last != null && lastWake != null) ...[
          space,
          SandCard(
            onTap: () => _go(dateOnly(lastWake)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dateOnly(lastWake) == dateOnly(now.subtract(const Duration(days: 1))) ? 'Yesterday' : _dateTitle(lastWake),
                    style: SandType.headline.copyWith(color: c.text)),
                const SizedBox(height: Gap.s4),
                Text(
                  'Slept ${hm(last.asleep)}${last.hrv == null ? '' : ' · HRV ${last.hrv!.round()} ms'}${last.rhr == null ? '' : ' · resting ${last.rhr!.round()} bpm'}',
                  style: SandType.subhead.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
        if (plan != null && plan.inBedBy != null && now.hour >= 17) ...[space, _TonightRow(plan: plan)],
      ],
    ];
  }

  /// The cards under the window, in one order all day: Your day, So far
  /// today, This week, Tonight. An open session leads with its own card.
  /// No planned sessions: those live on Activity.
  List<Widget> _body(TodayMode mode, TankToday t, SleepPicture? pic, TonightPlan? plan, DateTime now, bool past) {
    Widget follow(Widget Function(TankToday tank, DateTime now) page) =>
        past ? page(t, now) : LiveReading((d) => page(d.tank ?? t, appNow()));
    const gap = SizedBox(height: Gap.s16);
    final sess = mode == TodayMode.live ? _openSession : null;
    return [
      if (sess != null) ...[_liveCard(sess, t, now), gap] else const SizedBox(height: Gap.s24),
      _YourDay(
        tank: t,
        picture: pic,
        now: now,
        past: past,
        slide: _slide,
        hard: _hard,
        open: _open,
        follow: follow,
        liveStart: sess == null ? null : DateTime.fromMillisecondsSinceEpoch(sess.startUtc * 1000),
        share: _shareCard == null ? null : (rows, note) => showDayShare(context, _shareCard!(rows, note)),
      ),
      gap,
      _SoFar(tank: t, now: now, past: past, storedSteps: _storedSteps, open: _open, follow: follow),
      if (!past && _week != null) _WeekBlock(week: _week!, tank: t),
      // In the evening the window already says tonight's bedtime.
      if (!past && plan != null && mode != TodayMode.evening)
        _TonightRow(plan: plan, detail: sess == null ? null : 'moves earlier once the session is done'),
    ];
  }

  /// The session in progress, live.
  Widget _liveCard(TrainingSessionRow sess, TankToday t, DateTime now) {
    final start = DateTime.fromMillisecondsSinceEpoch(sess.startUtc * 1000);
    final mine = liveSession.sessionId == sess.id;
    final rest = mine ? liveSession.restEnd : null;
    final left = rest?.difference(now);
    return ListenableBuilder(
            listenable: liveSession,
            builder: (context, _) {
              final l = liveSession;
              final hr = strapHeartRate();
              return LiveSessionCard(
                elapsed: '${_clockLong(now.difference(start))} in session',
                title: sess.title,
                hr: hr,
                hrCurve: mine ? [...l.hrCurve] : const [],
                set: mine && l.exercise != null
                    ? LiveSet(
                        exercise: l.exercise!,
                        setLabel: l.setText ?? '',
                        target: l.target ?? '',
                        isRecord: l.recordIfDone,
                        setsDone: l.setsDone,
                        setsTotal: l.setsTotal,
                      )
                    : null,
                restLeft: left == null || left.isNegative ? null : left,
                onSetDone: mine ? l.logCurrentSet : null,
                loadLine: 'Load today ${t.loadSoFar.toStringAsFixed(1)} pts',
                onOpen: () => _open(sessionPage(sess)),
              );
            },
          );
  }
}

enum TodayMode { day, live, after, evening }

/// How Today orders itself now: a session open, up to 2 h after one ends, or
/// from 60 min before wind-down (21:00 without a plan).
TodayMode todayMode(DateTime now, {TrainingSessionRow? open, TrainingSessionRow? lastEnded, TonightPlan? plan}) {
  if (open != null && dateOnly(DateTime.fromMillisecondsSinceEpoch(open.startUtc * 1000)) == dateOnly(now)) {
    return TodayMode.live;
  }
  final wind = plan?.windDown;
  final eveningFrom = wind == null ? DateTime(now.year, now.month, now.day, 21) : wind.subtract(const Duration(minutes: 60));
  // Evening runs until about 4 am, never into the morning: a plan still
  // pointing at last night must not show bedtime after waking.
  final morning = now.hour >= 4 && now.hour < 12;
  if (!morning && !now.isBefore(eveningFrom)) return TodayMode.evening;
  if (lastEnded?.endUtc != null) {
    final ago = now.difference(DateTime.fromMillisecondsSinceEpoch(lastEnded!.endUtc! * 1000));
    if (!ago.isNegative && ago < const Duration(hours: 2)) return TodayMode.after;
  }
  return TodayMode.day;
}

/// "42:10", or "1:05:09" past an hour.
String _clockLong(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  String two(int n) => n.toString().padLeft(2, '0');
  return s >= 3600 ? '${s ~/ 3600}:${two(s % 3600 ~/ 60)}:${two(s % 60)}' : '${two(s ~/ 60)}:${two(s % 60)}';
}

/// Builds a Reading of today that follows new data (a past day's as opened).
typedef _Follow = Widget Function(Widget Function(TankToday tank, DateTime now) page);

/// "1 h 05 m" past an hour, else "42 min".
String _activeTime(int min) => min < 60 ? '$min min' : '${min ~/ 60} h ${(min % 60).toString().padLeft(2, '0')} m';

String _thousands(int n) => n < 1000 ? '$n' : '${n ~/ 1000},${(n % 1000).toString().padLeft(3, '0')}';

/// Your day as one row of moments under the window card: waking, each bout
/// and nap, now, and winding down. Tapping one slides the window there;
/// sliding the window moves the row. A bout to name opens it.
class _YourDay extends StatelessWidget {
  const _YourDay({
    required this.tank,
    required this.picture,
    required this.now,
    required this.past,
    required this.slide,
    required this.hard,
    required this.open,
    required this.follow,
    this.liveStart,
    this.share,
  });
  final TankToday tank;
  final SleepPicture? picture;
  final DateTime now;
  final bool past;

  /// The moment the window shows; null at now.
  final ValueNotifier<DateTime?> slide;

  /// A session is open: when it began. The row stops there.
  final DateTime? liveStart;
  final HardDays? hard;
  final void Function(Widget) open;
  final _Follow follow;

  /// Shares the whole day as a picture.
  final void Function(List<Widget> rows, String? note)? share;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final t = tank;
    final r = t.reserve;
    final plan = picture == null || past ? null : TonightPlan.of(picture!, tank: t);
    final bed = plan?.inBedBy ?? r?.bedtime;
    final live = past ? null : t.reserveNow(now);
    String signed(double v, {int digits = 0}) => '${v < 0 ? '−' : '+'}${v.abs().toStringAsFixed(digits)}';
    // Past days and late evenings have nothing to slide: the row only opens.
    void go(DateTime at) => slide.value = past || !at.isBefore(now.subtract(const Duration(minutes: 1))) && !at.isAfter(now.add(const Duration(minutes: 1))) ? null : at;

    final moments = <DayStop>[
      DayStop(
        at: t.wake,
        time: hhmm(t.wake),
        title: 'Woke up',
        effect: r == null ? hoursMinutesLong(t.night.asleep / 60) : signed(r.wakeValue - r.yesterdayEnd),
        effectColor: r == null ? null : c.sleep,
        onTap: () => go(t.wake),
      ),
    ];
    final timed = <DayStop>[];
    for (final b in t.bouts) {
      if (liveStart != null && !b.start.isBefore(liveStart!)) continue;
      final ask = b.needsAnswer && b.session == null;
      void openIt() => open(follow((tank, _) => ActivityScreen(
            bout: tank.bouts.firstWhere((x) => x.start == b.start, orElse: () => b),
            tank: tank,
          )));
      timed.add(DayStop(
        at: b.start,
        time: hhmm(b.start),
        title: ask ? '${b.activity?.title ?? 'Exercise'}?' : b.label,
        effect: signed(-b.points, digits: 1),
        effectColor: b.isTraining || ask ? c.load : c.textSecondary,
        ask: ask,
        onTap: ask ? openIt : () => go(b.start),
      ));
    }
    for (final (a, b) in t.naps) {
      final at = DateTime.fromMillisecondsSinceEpoch(a * 1000);
      timed.add(DayStop(at: at, time: hhmm(at), title: 'Nap', effect: '${(b - a) ~/ 60} min', onTap: () => go(at)));
    }
    timed.sort((x, y) => x.at.compareTo(y.at));
    moments.addAll(timed);
    if (!past) {
      final at = liveStart ?? now;
      moments.add(DayStop(
        at: at,
        time: hhmm(at),
        title: liveStart == null ? 'Now' : 'In session',
        effect: live?.round().toString(),
        effectColor: c.reserveHigh,
        onTap: () => slide.value = null,
      ));
      if (bed != null && bed.isAfter(now) && plan?.late != true) {
        final wind = plan?.windDown ?? bed.subtract(const Duration(minutes: 30));
        moments.add(DayStop(
          at: wind,
          time: hhmm(wind),
          title: 'Wind down',
          effect: r == null ? null : 'about ${r.bedtimeValue.round()}',
          toCome: true,
          onTap: () => go(wind),
        ));
      }
    }

    final isHard = hard != null && isHardLoad(t.loadSoFar, hard!);
    // The day's balance: what the night gave, what the day has taken.
    final note = r == null || live == null
        ? null
        : [
            '${signed(r.wakeValue - r.yesterdayEnd)} overnight',
            '${signed(live - r.wakeValue)} today',
            if (isHard) 'a hard day',
          ].join(' · ');
    final everyday = t.loadSoFar - t.bouts.fold<double>(0, (a, b) => a + b.points);

    return ValueListenableBuilder<DateTime?>(
      valueListenable: slide,
      builder: (context, m, _) {
        final target = m ?? (past ? moments.last.at : liveStart ?? now);
        var selected = 0;
        for (var i = 1; i < moments.length; i++) {
          if ((moments[i].at.difference(target)).abs() < (moments[selected].at.difference(target)).abs()) selected = i;
        }
        final s = share;
        return DayAgenda(
          note: note,
          noteColor: isHard ? c.strain : null,
          onShare: s == null
              ? null
              : () => s([
                    for (final x in moments)
                      LedgerRow(time: x.time, title: x.title, effect: x.effect, effectColor: x.effectColor, toCome: x.toCome),
                    if (!past && everyday >= 0.5)
                      LedgerRow(time: 'all day', title: 'Everyday movement', effect: signed(-everyday, digits: 1), effectColor: c.textSecondary),
                  ], note),
          children: [DayMoments(moments: moments, selected: selected)],
        );
      },
    );
  }
}

/// Load, Active, Burned and Stress since waking, as cards.
class _SoFar extends StatelessWidget {
  const _SoFar({required this.tank, required this.now, required this.past, this.storedSteps, required this.open, required this.follow});
  final TankToday tank;
  final DateTime now;
  final bool past;
  final int? storedSteps;
  final void Function(Widget) open;
  final _Follow follow;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final t = tank;
    final room = t.loadRoom;
    final stress = t.day.stress;
    final steps = t.day.steps ?? (past ? storedSteps : null);
    final target = room == null ? null : t.loadSoFar + math.max(room, 0);
    void loadReading() => open(follow((t, _) => LoadScreen(tank: t, past: past)));
    return ValueListenableBuilder<ProfileData>(
      valueListenable: profile,
      builder: (context, p, _) {
        final eat = past ? null : dayTargets(p, t, now);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SandSectionTitle(past ? 'That day' : 'So far today', top: Gap.s16),
            DashGrid([
              DashCard(
                title: 'Load',
                color: c.strain,
                value: t.loadSoFar.toStringAsFixed(1),
                unit: 'pts',
                shared: past ? null : 'load-today',
                picture: BulletStrip(value: t.loadSoFar, target: target, color: c.strain),
                // No status word: against the whole day's allowance it would
                // always read "Usual"; the note says the room instead.
                note: room == null
                    ? (past ? 'that day' : 'so far')
                    : room >= 0.5
                    ? 'room for ${room.toStringAsFixed(1)}'
                    : 'past your usual',
                onTap: loadReading,
              ),
              // Nothing to say yet: the card waits (Load then takes the row).
              if (t.day.whoMinutes > 0 || steps != null)
                DashCard(
                  title: 'Active',
                  color: c.sand,
                  value: _activeTime(t.day.whoMinutes),
                  note: steps == null ? null : '${_thousands(steps)} steps',
                ),
              if (eat != null && t.day.energy != null)
                DashCard(
                  title: 'Burned',
                  color: c.recovery,
                  value: _thousands(t.day.energy!.totalKcal.round()),
                  unit: 'kcal',
                  note: 'eat ${_thousands(eat.kcal.round())} today',
                  onTap: () => TodayScope.go(context, AppTab.nutrition),
                ),
              if (stressLearned && stress.scoredMinutes > 0)
                DashCard(
                  title: 'Stress',
                  color: c.load,
                  value: '${stress.stressedMinutes}',
                  unit: 'min',
                  picture: StripPicture(
                    from: t.wake.millisecondsSinceEpoch ~/ 1000,
                    to: math.max(now.millisecondsSinceEpoch ~/ 1000, t.wake.millisecondsSinceEpoch ~/ 1000 + 1),
                    segments: [for (final (a, b, l) in stressRuns(stress)) (a, b, stressColor(c, l))],
                  ),
                  pictureHeight: 52,
                  note: stress.stressedMinutes * 4 < stress.scoredMinutes ? 'mostly calm' : 'a tense day',
                  onTap: () => open(follow((t, now) => StressReading(today: t.day.stress, wake: t.wake, now: now))),
                ),
            ]),
          ],
        );
      },
    );
  }
}

/// The week as bars, done solid and planned dashed; opens Activity.
class _WeekBlock extends StatelessWidget {
  const _WeekBlock({required this.week, required this.tank});
  final WeekPlan week;
  final TankToday tank;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final w = week;
    final room = tank.loadRoom;
    final allowance = room == null || tank.loadSoFar + room <= 0 ? null : tank.loadSoFar + math.max(room, 0);
    final hasLoad = w.done.any((v) => v != null && v > 0);
    if (!hasLoad && w.plannedCost.every((v) => v == null)) return const SizedBox.shrink();
    final usual = w.usualHard;
    final over = usual != null && w.hardPlanned > usual;
    final soFar = w.done.whereType<double>().fold<double>(0, (a, b) => a + b);
    final line = usual == null
        ? (w.hardPlanned == 0
              ? (soFar < 0.05 ? 'nothing yet' : '${soFar.toStringAsFixed(soFar >= 10 ? 0 : 1)} pts so far')
              : '${w.hardPlanned} hard ${w.hardPlanned == 1 ? 'day' : 'days'}')
        : '${w.hardPlanned} hard ${w.hardPlanned == 1 ? 'day' : 'days'} planned, usual $usual';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Gap.s16),
        SandCard(
          onTap: () => TodayScope.go(context, AppTab.activity),
          padding: Gap.s16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(child: Text('This week', style: SandType.headline.copyWith(color: c.text))),
                  Flexible(
                    child: Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SandType.footnote.copyWith(color: over ? c.strain : c.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.s12),
              WeekChart(
                height: 56,
                done: w.done,
                planned: w.plannedCost,
                todayIndex: w.todayIndex,
                // Today's allowance gives the bars a scale, so a light day is
                // never drawn as a full column.
                usualDay: allowance == null ? null : (allowance * 0.8, allowance * 1.2),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Tonight: in bed by 22:30", one row that opens Sleep.
class _TonightRow extends StatelessWidget {
  const _TonightRow({required this.plan, this.detail});
  final TonightPlan plan;

  /// Replaces the line under the title.
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final bed = plan.inBedBy;
    if (bed == null) return const SizedBox.shrink();
    final extra = ((plan.need - plan.usualNeed) / 60).round();
    final sleep = hoursMinutesLong(plan.need / 60);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.s16),
      child: CompactRow(
        icon: SandIcons.bedtime,
        tint: context.signal.sleep,
        title: plan.late ? 'Sleep as soon as you can' : 'Tonight: in bed by ${hhmm(bed)}',
        detail: detail ?? (plan.late
            ? (plan.learned ? '$sleep of sleep' : '$sleep of sleep. $usingDefaultNeed')
            : !plan.learned
            ? '$sleep of sleep. $usingDefaultNeed'
            : extra >= 1
            ? '$sleep of sleep, $extra min more than usual'
            : 'for your usual ${hoursMinutesLong(plan.usualNeed / 60)}'),
        onTap: () => TodayScope.go(context, AppTab.sleep),
      ),
    );
  }
}

/// The avatar, ringed with the strap's battery. Tap for You.
class _StrapAvatar extends StatelessWidget {
  const _StrapAvatar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return ListenableBuilder(
      listenable: Listenable.merge([strapListenable(), profile]),
      builder: (context, _) {
        final g = strapGlance();
        final initial = profile.value.initial ?? '';
        final pct = g?.pct;
        final connected = g?.connected ?? false;
        final low = pct != null && pct < 15 && !(g?.charging ?? false);
        final ring = !connected
            ? c.textTertiary
            : low
            ? c.warning
            : c.sand;
        return Semantics(
          button: true,
          label: g == null
              ? 'You. Strap not paired'
              : 'You. Strap ${connected ? 'connected' : 'not connected'}${pct == null ? '' : ', battery ${pct.round()} percent'}',
          excludeSemantics: true,
          child: SandPress(
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: BatteryRing(
                size: 44,
                fraction: (pct ?? 0) / 100,
                color: ring,
                child: g?.charging ?? false
                    ? SandIcon(SandIcons.charging, size: 16, color: c.textSecondary)
                    : initial.isEmpty
                    ? SandIcon(SandIcons.you, size: 16, color: c.textSecondary)
                    : Text(initial, style: SandType.headline.copyWith(fontSize: 18, height: 1, color: c.textSecondary)),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Seven segments filled up to the nights measured, until Reserve starts.
class _LearningBelow extends StatelessWidget {
  const _LearningBelow({required this.nights});
  final int nights;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final have = nights.clamp(0, kMorningMinNights);
    final left = kMorningMinNights - have;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Reserve starts in $left ${left == 1 ? 'night' : 'nights'}',
                style: SandType.headline.copyWith(color: c.text),
              ),
            ),
            Text('$have of $kMorningMinNights', style: SandType.footnote.copyWith(color: c.textSecondary)),
          ],
        ),
        const SizedBox(height: Gap.s12),
        Row(
          children: [
            for (var i = 0; i < kMorningMinNights; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: i < have ? c.reserveHigh : c.surfaceRaised,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Today's window in a card: the sky, sea and sand behind the verdict, with
/// the shape and shadow of every other card. The scene keeps the page's
/// geometry (`Tide`), shifted so the card starts [top] points into it.
class _WindowCard extends StatelessWidget {
  const _WindowCard({required this.window, required this.child, this.foot});
  final Widget window;
  final Widget child;

  /// Reserve's scale on glass across the bottom; the card grows to keep
  /// the beach clear of it.
  final Widget? foot;

  /// The room the foot takes, with its inset.
  static const footRoom = 72.0;

  /// Scene points above the card's top edge.
  static const top = 96.0;

  /// The card ends just under the slide's ruler on the sand.
  static const height = Tide.windowBottom - top;

  /// The sand stays solid past the card's bottom edge.
  static const sandTo = Tide.windowBottom + footRoom + 8;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final shape = ContinuousRectangleBorder(borderRadius: BorderRadius.circular(48));
    return DecoratedBox(
      decoration: ShapeDecoration(color: c.surface, shape: shape, shadows: c.cardShadows()),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: Stack(
          children: [
            Positioned(top: -(Tide.above + top), left: 0, right: 0, height: TideBeach.height, child: window),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: height + (foot == null ? 0 : footRoom)),
              child: Padding(
                padding: EdgeInsets.fromLTRB(Gap.margin, Gap.margin, Gap.margin, Gap.s24 + (foot == null ? 0 : footRoom)),
                child: child,
              ),
            ),
            if (foot != null) Positioned(left: 10, right: 10, bottom: 10, child: foot!),
          ],
        ),
      ),
    );
  }
}

/// "Pair your strap", on a first start with none paired; opens the Strap page.
class _PairStrap extends StatelessWidget {
  const _PairStrap({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: _WindowButton('Pair your strap', icon: SandIcons.strap, onTap: onTap),
  );
}

/// The one thing to do, on the window: filled in the sky's ink, so it
/// reads on a bright morning as well as at night.
class _WindowButton extends StatelessWidget {
  const _WindowButton(this.label, {required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    // TideInk's brightness is the sky's: light ink on a dark sky.
    final under = c.brightness == Brightness.light ? SignalColors.light.canvas : SignalColors.dark.canvas;
    return SandButton(label, color: c.sand, foreground: under, icon: icon, expand: false, onTap: onTap);
  }
}

/// "Sync now", when no night has come in since waking.
class _SyncNow extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: _WindowButton('Sync now', icon: SandIcons.sync, onTap: strapSync),
  );
}

/// What the verdict looks like while it loads: sentence lines, the number
/// and the track, pulsing (still under Reduce Motion).
class _VerdictSkeleton extends StatelessWidget {
  const _VerdictSkeleton({this.color});

  /// The bars' colour; the page's raised surface when null.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    Widget bar(double? width, double height, [double factor = 1]) => FractionallySizedBox(
      widthFactor: factor,
      alignment: Alignment.centerLeft,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: color ?? c.surfaceRaised, borderRadius: BorderRadius.circular(height > 30 ? 16 : 8)),
      ),
    );
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: SandBreathe(
          period: const Duration(milliseconds: 2400),
          low: 0.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              bar(null, 22),
              const SizedBox(height: Gap.s8),
              bar(null, 22, 0.9),
              const SizedBox(height: Gap.s8),
              bar(null, 22, 0.6),
              const SizedBox(height: Gap.s16),
              bar(null, 64, 120 / MediaQuery.sizeOf(context).width),
              const SizedBox(height: Gap.s16),
              bar(null, 10),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown under the hero when last night looks like the start of an illness
/// (docs/metrics/43-daytime.md). Never a diagnosis.
class _IllnessNote extends StatelessWidget {
  const _IllnessNote(this.state, this.reasons);
  final IllnessWatch state;
  final List<String> reasons;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final possible = state == IllnessWatch.possible;
    return SandCard(
      tint: (possible ? c.heart : c.load).withValues(alpha: 0.12),
      padding: Gap.s12,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SandIcon(SandIcons.ill, size: 18, color: possible ? c.heart : c.load),
          const SizedBox(width: Gap.s12),
          Expanded(
            child: Text(
              '${possible ? 'Your body may be fighting something' : 'Worth watching'}: ${reasons.join(', ')}.'
              '${possible ? ' An easier day and an early night would help.' : ''}',
              style: SandType.subhead.copyWith(color: c.text),
            ),
          ),
        ],
      ),
    );
  }
}
