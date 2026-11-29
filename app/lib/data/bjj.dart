import 'dart:convert';

import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import 'training.dart';

// A BJJ class as stored in `training_sessions.extra` (docs/features/bjj-live-session.md,
// "Agreements"), and what the live screen derives from past classes.

Map<String, Object?> _map(Object? o) => o is Map ? o.cast<String, Object?>() : <String, Object?>{};

int? _int(Object? o) => o is num ? o.toInt() : null;

/// A sub: [by] is 'me' (you got it) or 'them' (you were caught in it).
class BjjSub {
  const BjjSub(this.by, this.name);
  final String by, name;

  @override
  bool operator ==(Object other) => other is BjjSub && other.by == by && other.name == name;

  @override
  int get hashCode => Object.hash(by, name);
}

/// One round. Keys this code does not know stay in [raw] and are written back.
class BjjRound {
  BjjRound(this.raw);

  factory BjjRound.started(int n, int start) => BjjRound({'n': n, 'start': start, 'status': 'rolled'});

  final Map<String, Object?> raw;

  /// 1-based, as shown and stored.
  int get n => _int(raw['n']) ?? 0;
  int get start => _int(raw['start']) ?? 0;
  int? get end => _int(raw['end']);
  set end(int? v) => raw['end'] = v;

  /// Rounds from before the timer existed have no status and were rolled.
  bool get satOut => raw['status'] == 'sat_out';
  bool get endedEarly => raw['endedEarly'] == true;
  int? get effort => _int(raw['effort']);
  set effort(int? v) => raw['effort'] = v;

  /// 'top', 'even' or 'bottom'.
  String? get place => raw['place'] as String?;
  set place(String? v) => raw['place'] = v;

  bool get subsLogged => raw['subsLogged'] == true;
  set subsLogged(bool v) => raw['subsLogged'] = v;

  List<BjjSub> get subs => [
    for (final e in (raw['subs'] as List?) ?? const [])
      if (e is Map) BjjSub((e['by'] ?? 'me') as String, (e['name'] ?? '') as String),
  ];
  set subs(List<BjjSub> v) => raw['subs'] = [
    for (final s in v) {'by': s.by, 'name': s.name},
  ];

  /// How many times each sub was tapped, for [by].
  Map<String, int> counts(String by) {
    final m = <String, int>{};
    for (final s in subs) {
      if (s.by == by) m[s.name] = (m[s.name] ?? 0) + 1;
    }
    return m;
  }

  /// A tap on a sub cycles 1 → ×2 → clear (docs/design/bjj-session.md §5).
  void cycleSub(String by, String name) {
    final n = counts(by)[name] ?? 0;
    final rest = [
      for (final s in subs)
        if (!(s.by == by && s.name == name)) s,
    ];
    final next = n == 0 ? 1 : (n == 1 ? 2 : 0);
    subs = [...rest, for (var i = 0; i < next; i++) BjjSub(by, name)];
    subsLogged = false;
  }

  /// "No subs" is a real answer: an empty list that is marked as logged.
  void noSubs() {
    subs = const [];
    subsLogged = true;
  }

  bool get hasSubsAnswer => subsLogged || subs.isNotEmpty;

  /// Subs, top or bottom and effort all answered.
  bool get logged => hasSubsAnswer && place != null && effort != null;

  Map<String, Object?> toJson() => raw;
}

/// The plan on the wheels.
typedef BjjPlan = ({int? count, int roundSec, int restSec});

const kBjjDefaultPlan = (count: 6, roundSec: 300, restSec: 60);

/// A typed view of a BJJ session's `extra`. Unknown keys are kept, so old
/// sessions survive a save.
class BjjExtra {
  BjjExtra(this.raw);

  factory BjjExtra.fromJson(Map<String, Object?> json) => BjjExtra({...json});

  factory BjjExtra.fromRow(TrainingSessionRow s) {
    try {
      return BjjExtra.fromJson(_map(jsonDecode(s.extra)));
    } catch (_) {
      return BjjExtra({});
    }
  }

  final Map<String, Object?> raw;

  /// The timer's plan, or null before it was set (and for old classes).
  BjjPlan? get plan {
    final p = raw['roundsPlan'];
    if (p is! Map) return null;
    return (count: _int(p['count']), roundSec: _int(p['roundSec']) ?? 300, restSec: _int(p['restSec']) ?? 60);
  }

  set plan(BjjPlan? p) => raw['roundsPlan'] = p == null ? null : {'count': p.count, 'roundSec': p.roundSec, 'restSec': p.restSec};

  /// Epoch s: the end of "before rounds". Null until Start round 1.
  int? get roundsStart => _int(raw['roundsStart']);
  set roundsStart(int? v) => raw['roundsStart'] = v;

  /// Epoch s: when End rounds was tapped.
  int? get roundsEnd => _int(raw['roundsEnd']);
  set roundsEnd(int? v) => raw['roundsEnd'] = v;

  BjjGoal? get goal {
    for (final g in BjjGoal.values) {
      if (g.name == raw['goal']) return g;
    }
    return null;
  }

  set goal(BjjGoal? g) => raw['goal'] = g?.name;

  List<BjjRound> get rounds => [
    for (final e in (raw['rounds'] as List?) ?? const [])
      if (e is Map) BjjRound(e.cast<String, Object?>()),
  ];

  /// Writes [v] back; the rounds are edited in place, so call this after
  /// adding one.
  set rounds(List<BjjRound> v) => raw['rounds'] = [for (final r in v) r.toJson()];

  List<Map<String, Object?>> get techniques => [
    for (final e in (raw['techniques'] as List?) ?? const [])
      if (e is Map) e.cast<String, Object?>(),
  ];

  List<Map<String, Object?>> get tweaks => [
    for (final e in (raw['tweaks'] as List?) ?? const [])
      if (e is Map) e.cast<String, Object?>(),
  ];

  /// What the live screen needs to rebuild itself after the app was killed:
  /// when the phase in hand ends and whether the next round is sat out.
  Map<String, Object?> get live => _map(raw['live']);
  set live(Map<String, Object?> v) => raw['live'] = v;

  Map<String, Object?> toJson() => raw;

  String encode() => jsonEncode(raw);
}

/// Subs to offer when there is no history (design §5).
const kUsualGotDefault = ['Armbar', 'Triangle', 'Rear naked', 'Kimura'];
const kUsualCaughtDefault = ['Rear naked', 'Guillotine', 'Armbar', 'Kimura'];

/// The 4 subs tapped most in the last 20 BJJ classes, for [by] ('me' or
/// 'them'); the defaults fill what history does not.
Future<List<String>> usualSubs(AppDatabase db, {required String by}) async {
  final counts = <String, int>{};
  for (final s in await _recentBjj(db, 20)) {
    for (final r in BjjExtra.fromRow(s).rounds) {
      for (final sub in r.subs) {
        if (sub.by == by && sub.name.isNotEmpty) counts[sub.name] = (counts[sub.name] ?? 0) + 1;
      }
    }
  }
  final top = counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  final out = top.take(4).toList();
  for (final d in by == 'me' ? kUsualGotDefault : kUsualCaughtDefault) {
    if (out.length == 4) break;
    if (!out.contains(d)) out.add(d);
  }
  return out;
}

/// Newest first.
Future<List<TrainingSessionRow>> _recentBjj(AppDatabase db, int n, {int? before}) async {
  final all = await db.allTrainingSessions();
  return [
    for (final s in all.reversed)
      if (s.sport == 'bjj' && (before == null || s.startUtc < before)) s,
  ].take(n).toList();
}

typedef PlanPreset = ({String name, int? count, int roundSec, int restSec});

/// Three plan tiles (design §3.5): the last class, the plan used most, and
/// today's program; fallbacks fill what history does not.
Future<List<PlanPreset>> planPresets(AppDatabase db, {Target? planned}) async {
  final plans = <BjjPlan>[];
  for (final s in await _recentBjj(db, 20)) {
    final p = BjjExtra.fromRow(s).plan;
    if (p != null) plans.add(p);
  }
  final out = <PlanPreset>[];
  void add(String name, BjjPlan? p) {
    if (p == null || out.length == 3) return;
    if (out.any((o) => o.count == p.count && o.roundSec == p.roundSec && o.restSec == p.restSec)) return;
    out.add((name: name, count: p.count, roundSec: p.roundSec, restSec: p.restSec));
  }

  if (planned != null && planned.kind == TargetKind.rounds) {
    add('Today’s plan', (count: planned.rounds, roundSec: planned.roundSeconds ?? 300, restSec: planned.restSeconds ?? 60));
  }
  add('Last class', plans.isEmpty ? null : plans.first);
  final tally = <BjjPlan, int>{};
  for (final p in plans) {
    tally[p] = (tally[p] ?? 0) + 1;
  }
  final common = tally.keys.toList()..sort((a, b) => tally[b]!.compareTo(tally[a]!));
  add('Most used', common.isEmpty ? null : common.first);
  add('Standard', kBjjDefaultPlan);
  add('Open mat', (count: null, roundSec: 300, restSec: 60));
  add('Short rounds', (count: 8, roundSec: 180, restSec: 30));
  return out;
}

/// The plan to start the wheels on: the planned rounds item, else the last
/// class's plan, else 6 × 5:00 with 1:00 rest.
Future<BjjPlan> startingPlan(AppDatabase db, TrainingSessionRow session) async {
  if (session.plannedId != null) {
    for (final i in await db.itemsOf(session.plannedId!)) {
      final t = targetOf(i);
      if (t.kind == TargetKind.rounds) {
        return (count: t.rounds, roundSec: t.roundSeconds ?? 300, restSec: t.restSeconds ?? 60);
      }
    }
  }
  for (final s in await _recentBjj(db, 20, before: session.startUtc)) {
    final p = BjjExtra.fromRow(s).plan;
    if (p != null) return p;
  }
  return kBjjDefaultPlan;
}

/// The goal used last, for the default (design §3.6).
Future<BjjGoal?> lastGoal(AppDatabase db, TrainingSessionRow session) async {
  for (final s in await _recentBjj(db, 20, before: session.startUtc)) {
    final g = BjjExtra.fromRow(s).goal;
    if (g != null) return g;
  }
  return null;
}

/// A class as B01's goal functions read it. Sat-out rounds are left out.
Future<BjjClassSummary> summaryOf(AppDatabase db, TrainingSessionRow session) async {
  final x = BjjExtra.fromRow(session);
  final rounds = [
    for (final r in x.rounds)
      if (r.end != null) (start: r.start, end: r.end!, satOut: r.satOut),
  ];
  final plan = x.plan;
  final first = rounds.isEmpty ? null : rounds.first;
  final roundSec = plan?.roundSec ?? (first == null ? 300 : first.end - first.start);
  var restSec = plan?.restSec;
  if (restSec == null) {
    restSec = 60;
    if (rounds.length > 1) restSec = rounds[1].start - rounds[0].end;
  }
  final planned = plan == null ? rounds.length : (plan.count ?? 0);
  final seconds = <Second>[];
  if (rounds.isNotEmpty) {
    final from = rounds.first.start - 10;
    final to = rounds.last.end + 70;
    for (final r in await db.strapSamplesBetween(from, to)) {
      if (r.hr != null && r.hr! > 0) seconds.add(Second(ts: r.tsEpoch, hr: r.hr));
    }
  }
  return bjjClassSummary(seconds: seconds, rounds: rounds, planned: planned, roundSec: roundSec, restSec: restSec);
}

/// Past classes' summaries before [session], oldest first (B01 wants newest
/// last). Only classes that ran on the timer carry rounds.
Future<List<BjjClassSummary>> pastSummaries(AppDatabase db, TrainingSessionRow session) async {
  final out = <BjjClassSummary>[];
  for (final s in (await _recentBjj(db, 12, before: session.startUtc)).reversed) {
    if (s.endUtc == null) continue;
    final x = BjjExtra.fromRow(s);
    if (x.rounds.isEmpty) continue;
    out.add(await summaryOf(db, s));
  }
  return out;
}

/// Goals that make sense for a rest of [restSec]: with under 65 s there is no
/// minute-after reading, so no drop goal.
List<BjjGoal> goalsFor(int restSec) => [
  if (restSec >= 65) BjjGoal.drop,
  BjjGoal.hr,
  BjjGoal.rounds,
];

/// "Drop 27 bpm in the minute after", or the learning line without a target.
String goalLine(BjjGoal g, double? target) {
  if (target == null) return 'First classes: we’re learning your numbers';
  final t = target.round();
  return switch (g) {
    BjjGoal.drop => 'Drop $t bpm in the minute after',
    BjjGoal.hr => 'Average $t bpm or lower on the same rounds',
    BjjGoal.rounds => 'Roll $t rounds',
  };
}
