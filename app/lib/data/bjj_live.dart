import 'dart:async';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import '../devices/session_clock.dart';
import 'bjj.dart';
import 'clock.dart';
import 'live_session.dart';
import 'training.dart';

/// before → round → rest → round … → ended (docs/design/bjj-session.md §1).
enum BjjPhase { before, round, rest, ended }

/// Rounds are numbered from 1 in storage and on the lock screen ([BjjRound.n],
/// `liveSession.roundIndex`) and from 0 in B02's parts. These two are the only
/// places that convert.
int partIndex(int n) => n - 1;
int roundNumber(int partIndex) => partIndex + 1;

/// The live BJJ class: the round timer and the log of each round, kept in the
/// session's `extra` after every change so a killed app can pick it up again.
///
/// Deadlines run on [SessionClock]; they carry their scheduled time, so a
/// timer that fired late still stores exact starts and ends.
class BjjLive extends ChangeNotifier {
  BjjLive({
    required this.db,
    required this.sessionId,
    required this.clock,
    DateTime Function()? now,
    Future<void> Function({int times})? buzz,
    this.heartRate,
    this.publishToLockScreen = true,
  }) : _now = now ?? (() => appNow()),
       _buzz = buzz ?? (({int times = 1}) async {});

  final AppDatabase db;
  final int sessionId;
  final SessionClock clock;
  final DateTime Function() _now;
  final Future<void> Function({int times}) _buzz;
  final bool publishToLockScreen;

  /// The strap's heart rate now; sampled each second while the class runs.
  final int? Function()? heartRate;
  Timer? _sampler;

  TrainingSessionRow? session;
  BjjExtra x = BjjExtra({});
  BjjPhase phase = BjjPhase.before;
  BjjPlan plan = kBjjDefaultPlan;
  BjjGoal goal = BjjGoal.hr;
  double? target;
  List<BjjClassSummary> _past = const [];
  List<String> usualGot = kUsualGotDefault, usualCaught = kUsualCaughtDefault;
  List<PlanPreset> presets = const [];

  /// When the phase in hand ends (epoch s). Null before rounds.
  int _phaseEnd = 0;
  int _phaseStart = 0;
  bool sitOutNext = false;

  /// All rounds are done and the last rest has run out.
  bool restOver = false;

  /// The lock screen's own place in rest step 1 (pick a sub, another?).
  String? _lockStep;

  final Map<int, int> _hr = {};
  Future<void> _saving = Future.value();

  int get _nowSec => _now().millisecondsSinceEpoch ~/ 1000;
  DateTime _at(int sec) => DateTime.fromMillisecondsSinceEpoch(sec * 1000);

  // ------------------------------------------------------------ reading

  List<BjjRound> get rounds => x.rounds;

  /// Mat time starts with the session.
  int get startUtc => session?.startUtc ?? _nowSec;

  DateTime? get phaseEnd => phase == BjjPhase.before || phase == BjjPhase.ended ? null : _at(_phaseEnd);

  int get secondsLeft => math.max(0, _phaseEnd - _nowSec);

  int get phaseTotal => math.max(1, phase == BjjPhase.round ? plan.roundSec : _phaseEnd - _phaseStart);

  /// 1-based: the round in hand, or in rest the round just finished.
  int get roundIndex {
    final r = _loggingRound;
    return r == null ? 0 : r.n;
  }

  /// The round the rest card logs: the last one that was rolled.
  BjjRound? get _loggingRound {
    final all = rounds;
    for (var i = all.length - 1; i >= 0; i--) {
      if (!all[i].satOut) return all[i];
    }
    return null;
  }

  BjjRound? get restRound => phase == BjjPhase.rest ? _loggingRound : null;

  int get _nextN => rounds.isEmpty ? 1 : rounds.last.n + 1;

  bool get hasNext => plan.count == null || _nextN <= plan.count!;

  /// How many segments to draw: the plan, or for an open count what has run
  /// plus the one to come.
  int get segmentCount => plan.count ?? math.max(4, rounds.length + 1);

  int get rolledCount => rounds.where((r) => !r.satOut).length;

  /// 0-based rounds sat out (for B02's parts).
  Set<int> get satOutParts => {
    for (final r in rounds)
      if (r.satOut) partIndex(r.n),
  };

  /// Rounds that have ended, sat out ones included.
  int get doneCount => rounds.where((r) => r.end != null).length;

  /// Where the lock screen / rest card stands for the round just finished.
  String get restStep {
    final r = _loggingRound;
    if (r == null) return 'subs';
    if (_lockStep != null) return _lockStep!;
    if (!r.hasSubsAnswer) return 'subs';
    if (r.place == null) return 'place';
    if (r.effort == null) return 'effort';
    return 'logged';
  }

  // ------------------------------------------------------------ heart rate

  int? get hrNow {
    final t = _hr.keys.fold<int>(0, math.max);
    return _nowSec - t <= 10 ? _hr[t] : null;
  }

  /// One reading per second, newest last, for the line on the round card.
  List<(int, double?)> hrLine({int seconds = 40}) {
    final end = _nowSec;
    return [for (var t = end - seconds; t <= end; t++) (t, _hr[t]?.toDouble())];
  }

  double? _mean(int from, int to) {
    var sum = 0, n = 0;
    for (var t = from; t <= to; t++) {
      final v = _hr[t];
      if (v != null) {
        sum += v;
        n++;
      }
    }
    return n == 0 ? null : sum / n;
  }

  /// Highest reading in [r].
  int? peakOf(BjjRound r) {
    int? peak;
    for (var t = r.start; t <= (r.end ?? _nowSec); t++) {
      final v = _hr[t];
      if (v != null && (peak == null || v > peak)) peak = v;
    }
    return peak;
  }

  /// Heart rate at the round's end (last 10 s) minus now (last 5 s), once the
  /// minute after has 30 s of readings. Null before that.
  int? get dropSoFar {
    final r = restRound;
    final end = r?.end;
    if (r == null || end == null) return null;
    final now = _nowSec;
    if (now - end < 30) return null;
    var after = 0;
    for (var t = end + 1; t <= now; t++) {
      if (_hr[t] != null) after++;
    }
    if (after < 30) return null;
    final atEnd = _mean(end - 9, end);
    final latest = _mean(now - 4, now);
    if (atEnd == null || latest == null) return null;
    return (atEnd - latest).round();
  }

  void sampleHr(int? hr) {
    if (hr == null) return;
    final now = _nowSec;
    _hr[now] = hr;
    _hr.removeWhere((t, _) => t < now - 1800);
    if (publishToLockScreen) liveSession.sampleHr(hr);
  }

  // ------------------------------------------------------------ loading

  Future<void> load() async {
    final s = await db.trainingSessionById(sessionId);
    if (s == null) return;
    session = s;
    x = BjjExtra.fromRow(s);
    if (s.endUtc != null) {
      // A finished class: nothing runs.
      phase = BjjPhase.ended;
      plan = x.plan ?? kBjjDefaultPlan;
      notifyListeners();
      return;
    }
    usualGot = await usualSubs(db, by: 'me');
    usualCaught = await usualSubs(db, by: 'them');
    _past = await pastSummaries(db, s);
    if (x.roundsStart == null) {
      phase = BjjPhase.before;
      plan = x.plan ?? await startingPlan(db, s);
      goal = x.goal ?? await lastGoal(db, s) ?? BjjGoal.drop;
      _fixGoal();
      Target? planned;
      if (s.plannedId != null) {
        for (final i in await db.itemsOf(s.plannedId!)) {
          final t = targetOf(i);
          if (t.kind == TargetKind.rounds) planned = t;
        }
      }
      presets = await planPresets(db, planned: planned);
      _retarget();
    } else {
      plan = x.plan ?? kBjjDefaultPlan;
      goal = x.goal ?? BjjGoal.hr;
      _retarget();
      await _backfillHr();
      _resume();
    }
    if (heartRate != null && phase != BjjPhase.ended) {
      _sampler = Timer.periodic(const Duration(seconds: 1), (_) {
        sampleHr(heartRate!());
        tick();
      });
    }
    notifyListeners();
    _publish();
  }

  Future<void> _backfillHr() async {
    final from = math.max(x.roundsStart ?? _nowSec, _nowSec - 1800) - 10;
    for (final r in await db.strapSamplesBetween(from, _nowSec + 1)) {
      if (r.hr != null && r.hr! > 0) _hr[r.tsEpoch] = r.hr!;
    }
  }

  /// Rebuilds the phase from `extra` and the clock. What ended meanwhile is
  /// applied in order, at its own time; nothing is invented.
  void _resume() {
    if (x.roundsEnd != null) {
      phase = BjjPhase.ended;
      return;
    }
    final live = x.live;
    sitOutNext = live['sitOut'] == true;
    restOver = live['restOver'] == true;
    final all = rounds;
    if (all.isEmpty) {
      // Started but no round was stored: begin round 1 where the screen was left.
      _beginRound(1, x.roundsStart!, silent: true);
      _catchUp();
      return;
    }
    final last = all.last;
    _phaseStart = (live['phaseStart'] as num?)?.toInt() ?? last.end ?? last.start;
    if (last.end == null) {
      phase = BjjPhase.round;
      _phaseEnd = (live['phaseEnd'] as num?)?.toInt() ?? last.start + plan.roundSec;
    } else {
      phase = BjjPhase.rest;
      _phaseEnd = (live['phaseEnd'] as num?)?.toInt() ?? last.end! + plan.restSec;
    }
    _catchUp();
    _arm();
  }

  void _catchUp() {
    for (var guard = 0; guard < 200; guard++) {
      final now = _nowSec;
      if (phase == BjjPhase.round && now >= _phaseEnd) {
        _endRound(_phaseEnd, silent: true);
      } else if (phase == BjjPhase.rest && !restOver && now >= _phaseEnd) {
        if (!_restDone(_phaseEnd, silent: true)) break;
      } else {
        break;
      }
    }
  }

  // ------------------------------------------------------------ before rounds

  void setPlan(BjjPlan p) {
    if (phase != BjjPhase.before) return;
    plan = p;
    _fixGoal();
    _retarget();
    notifyListeners();
  }

  /// Without 65 s of rest there is no minute-after reading.
  void _fixGoal() {
    final ok = goalsFor(plan.restSec);
    if (!ok.contains(goal)) goal = ok.first;
  }

  void cycleGoal() {
    final ok = goalsFor(plan.restSec);
    goal = ok[(ok.indexOf(goal) + 1) % ok.length];
    _retarget();
    x.goal = goal;
    _save();
    notifyListeners();
  }

  void _retarget() {
    final today = BjjClassSummary(
      planned: plan.count ?? 0,
      rolled: 0,
      roundSec: plan.roundSec,
      restSec: plan.restSec,
      hr: const RoundsSummary(meanHr: null, dropAfter: null, rounds: 0),
    );
    target = goalTarget(goal, today, _past);
  }

  String get goalLineText => goalLine(goal, target);

  /// Start round 1.
  void start() {
    if (phase != BjjPhase.before) return;
    final t = _nowSec;
    x.plan = plan;
    x.goal = goal;
    x.roundsStart = t;
    _beginRound(1, t);
  }

  // ------------------------------------------------------------ the timer

  void _beginRound(int n, int t, {bool silent = false}) {
    x.rounds = [...rounds, BjjRound.started(n, t)];
    phase = BjjPhase.round;
    _phaseStart = t;
    _phaseEnd = t + plan.roundSec;
    restOver = false;
    _lockStep = null;
    if (!silent) _fire(1);
    _changed();
  }

  void _endRound(int t, {bool early = false, bool silent = false}) {
    final all = rounds;
    if (all.isEmpty || all.last.end != null) return;
    all.last.end = t;
    if (early) all.last.raw['endedEarly'] = true;
    x.rounds = all;
    phase = BjjPhase.rest;
    _phaseStart = t;
    _phaseEnd = t + plan.restSec;
    restOver = false;
    _lockStep = null;
    if (!silent) _fire(2);
    _changed();
  }

  /// The rest ran out at [t]. Returns whether the phase moved.
  bool _restDone(int t, {bool silent = false}) {
    if (!hasNext) {
      restOver = true;
      _changed();
      return false;
    }
    if (sitOutNext) {
      sitOutNext = false;
      final n = _nextN;
      final r = BjjRound({'n': n, 'start': t, 'end': t + plan.roundSec, 'status': 'sat_out'});
      x.rounds = [...rounds, r];
      _phaseStart = t;
      _phaseEnd = t + plan.roundSec + plan.restSec;
      _changed();
      return true;
    }
    _beginRound(_nextN, t, silent: silent);
    return true;
  }

  /// Buzzes the strap and the phone, unless the moment is long gone.
  void _fire(int times) {
    _buzz(times: times);
  }

  void _arm() {
    clock.cancel();
    switch (phase) {
      case BjjPhase.round:
        final end = _phaseEnd;
        clock.at(_at(end), () => _endRound(end));
      case BjjPhase.rest:
        if (restOver) return;
        final end = _phaseEnd;
        if (hasNext && end - 3 > _nowSec) {
          clock.at(_at(end - 3), () {
            if (phase == BjjPhase.rest && _phaseEnd == end && hasNext && !sitOutNext) _fire(1);
          });
        }
        clock.at(_at(end), () {
          if (phase == BjjPhase.rest && _phaseEnd == end) _restDone(end);
        });
      case BjjPhase.before || BjjPhase.ended:
        break;
    }
  }

  void endRoundEarly() {
    if (phase != BjjPhase.round) return;
    _endRound(_nowSec, early: true);
  }

  /// Ends the rest at once and starts the next round.
  void startNow() {
    if (phase != BjjPhase.rest || !hasNext) return;
    sitOutNext = false;
    restOver = false;
    _beginRound(_nextN, _nowSec);
  }

  void plusRound() {
    final c = plan.count;
    if (c == null || phase == BjjPhase.before || phase == BjjPhase.ended) return;
    plan = (count: c + 1, roundSec: plan.roundSec, restSec: plan.restSec);
    x.plan = plan;
    _changed();
  }

  void toggleSitOut() {
    if (phase != BjjPhase.rest || !hasNext) return;
    sitOutNext = !sitOutNext;
    _changed();
  }

  /// Clock −5 s / +5 s: moves the end of the round or rest in hand.
  void shift(int seconds) {
    if (phase != BjjPhase.round && phase != BjjPhase.rest) return;
    if (restOver) return;
    _phaseEnd += seconds;
    if (phase == BjjPhase.round) _phaseEnd = math.max(_phaseEnd, rounds.last.start + 1);
    _changed();
  }

  /// Stops the timer. Rounds still going are cut at once.
  void endRounds() {
    if (phase == BjjPhase.ended || phase == BjjPhase.before) return;
    if (phase == BjjPhase.round) {
      _endRound(_nowSec, early: true, silent: true);
    }
    // A sat-out round that is still running is cut at once.
    final all = rounds;
    final last = all.isEmpty ? null : all.last;
    if (last != null && last.satOut && last.end != null && last.end! > _nowSec) {
      last.end = _nowSec;
      x.rounds = all;
    }
    x.roundsEnd = _nowSec;
    phase = BjjPhase.ended;
    sitOutNext = false;
    _changed();
  }

  // ------------------------------------------------------------ rest log

  BjjRound? _edit(void Function(BjjRound r) f) {
    final all = rounds;
    for (var i = all.length - 1; i >= 0; i--) {
      if (!all[i].satOut) {
        f(all[i]);
        x.rounds = all;
        return all[i];
      }
    }
    return null;
  }

  /// A tap on a sub in the app: 1 → ×2 → clear.
  void tapSub(String by, String name) {
    _edit((r) => r.cycleSub(by, name));
    _lockStep = null;
    _changed();
  }

  void setNoSubs() {
    _edit((r) => r.noSubs());
    _lockStep = null;
    _changed();
  }

  void setPlace(String place) {
    _edit((r) => r.place = place);
    _lockStep = null;
    _changed();
  }

  void setEffort(int effort) {
    _edit((r) => r.effort = effort);
    _lockStep = null;
    _changed();
  }

  /// A lock-screen button (B03's `bjjAction`): the same handlers as the app.
  void action(String action, String? value) {
    switch (action) {
      case 'endRound':
        endRoundEarly();
      case 'sitOut':
        toggleSitOut();
      case 'noSubs':
        setNoSubs();
      case 'gotOne':
        _lockStep = 'pick:me';
        _changed();
      case 'gotCaught':
        _lockStep = 'pick:them';
        _changed();
      case 'sub':
        // "me:Armbar" or "them:Guillotine".
        final i = (value ?? '').indexOf(':');
        if (i < 0) return;
        final by = value!.substring(0, i), name = value.substring(i + 1);
        _edit((r) {
          r.subs = [...r.subs, BjjSub(by, name)];
          r.subsLogged = false;
        });
        _lockStep = 'another';
        _changed();
      case 'another':
        _lockStep = value == 'yes' ? 'subs' : null;
        _changed();
      case 'place':
        if (value != null) setPlace(value);
      case 'effort':
        final e = int.tryParse(value ?? '');
        if (e != null) setEffort(e);
    }
  }

  // ------------------------------------------------------------ keeping it

  void _changed() {
    x.live = {
      'phaseEnd': _phaseEnd,
      'phaseStart': _phaseStart,
      'sitOut': sitOutNext,
      'restOver': restOver,
    };
    _arm();
    _save();
    notifyListeners();
    _publish();
  }

  void _save() {
    final json = x.encode();
    _saving = _saving.then((_) => db.updateTrainingSession(TrainingSessionsCompanion(id: Value(sessionId), extra: Value(json))));
  }

  /// Completes when every change has been written.
  Future<void> settled() => _saving;

  String? goalTextFor({bool soFar = false}) {
    final t = target;
    if (t == null) return null;
    final n = t.round();
    final drop = goal == BjjGoal.drop ? dropSoFar : null;
    return switch (goal) {
      BjjGoal.drop => drop == null ? 'beat $n' : '↓ $drop${soFar ? ' so far' : ''} · beat $n',
      BjjGoal.hr => 'avg bpm · beat $n',
      BjjGoal.rounds => '$rolledCount · beat $n',
    };
  }

  String? get goalText => goalTextFor();

  String? get nextText {
    if (phase != BjjPhase.rest || !hasNext) return null;
    final n = _nextN;
    final of = plan.count == null ? '' : ' of ${plan.count}';
    return sitOutNext ? 'Sitting out round $n, then ${n + 1}' : 'Next: round $n$of';
  }

  /// Tells the lock screen and Today where the class stands.
  void _publish() {
    if (!publishToLockScreen) return;
    if (phase == BjjPhase.ended) {
      liveSession.clear();
      return;
    }
    if (phase == BjjPhase.before) return;
    liveSession.update(
      sessionId: sessionId,
      sport: 'bjj',
      bjjPhase: phase == BjjPhase.round ? 'round' : 'rest',
      phaseEnd: _at(_phaseEnd),
      phaseTotal: phaseTotal,
      roundIndex: roundIndex,
      roundsPlanned: plan.count,
      roundsDone: doneCount,
      satOut: {for (final r in rounds) if (r.satOut) r.n},
      restStep: phase == BjjPhase.rest ? restStep : null,
      usualGot: usualGot,
      usualCaught: usualCaught,
      goalText: goalText,
      nextText: nextText,
      sitOutNext: sitOutNext,
      bjjAction: action,
    );
  }

  /// Refreshes what changes without a tap (the goal text as the minute after
  /// fills in). Called once a second by the screen.
  void tick() {
    final text = goalText;
    if (text != _lastGoalText) {
      _lastGoalText = text;
      _publish();
    }
  }

  String? _lastGoalText;

  @override
  void dispose() {
    _sampler?.cancel();
    clock.cancel();
    super.dispose();
  }
}
