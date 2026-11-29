import 'dart:convert';

import 'package:store/store.dart';

import 'package:metrics/metrics.dart' show StressDay, StressWindow;

import 'nightly.dart';
import 'tank.dart';

/// Version of the methods behind a stored day. Bump when a daily measure
/// changes so finished days are rebuilt.
const kDayAlgorithm = 'day-v8'; // v8 (tank-v4): calories and steps over the calendar day you woke on (were from the midnight before the next sleep, so a day ending at 03:00 had 3 h of them); yesterday's carry-over on yesterday's waking rest; a finished day ends at the next night's motion onset (no nap inside the night) (metric sweep 2026-11); v7: rides (GPS speed) cut out and named Commute, errands need the phone carried (activity audit 2026-11); v6: morning baseline over 60 calendar days, re-learning after an absence, nights under 3 h unscored, no carry-over after a partial day; v5: one waking rest base (mean sleeping HR, 7-night median) for every daytime number, calorie flex at 40 %; v4: activity listing, naps, commute split; Load floor, own max and coefficients (tank-v2); v3: stress-v3

String dayKey(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

/// Everything worth keeping about a day, from its tank.
Map<String, Object?> daySummary(TankToday t) {
  final e = t.day.energy;
  final r = t.reserve;
  return {
    'wake': t.wake.millisecondsSinceEpoch ~/ 1000,
    'morning': t.morning.score,
    'usual': t.usual,
    'sleepHours': t.lastSleepHours,
    'restingHr': t.restingHr,
    'wakingRestHr': t.wakingRest,
    'impulse': t.impulseSoFar,
    'load': t.loadSoFar,
    'trainingLoad': t.bouts.where((b) => b.isTraining).fold<double>(0, (a, b) => a + b.points),
    'energy': e == null ? null : {'resting': e.restingKcal, 'active': e.activeKcal, 'total': e.totalKcal},
    'steps': t.day.steps,
    'distanceM': t.day.distanceM,
    'floors': t.day.floors,
    'zones': t.day.zones,
    'activeMinutes': t.day.whoMinutes,
    'vo2max': t.day.vo2max,
    'stress': [for (final w in t.day.stress.windows) [w.start, w.si]],
    'naps': [for (final n in t.naps) [n.$1, n.$2]],
    'loadRoom': t.loadRoom,
    'hrMax': t.hrMax,
    'hrCeiling': t.bouts.map((b) => b.hrCeiling).whereType<int>().fold<int?>(null, (a, b) => a == null || b > a ? b : a),
    'illness': t.illness?.state.name,
    'dayHr': t.day.heartRate == null
        ? null
        : {
            'mean': t.day.heartRate!.mean,
            'lowest30': t.day.heartRate!.lowest30,
            'highest': t.day.heartRate!.highest,
            'raisedMinutes': t.day.heartRate!.minutesRaised,
          },
    'reserveAtBed': r?.bedtimeValue,
    // The forecast made for the next morning, kept to check it against what happened.
    'forecast': t.tomorrow == null
        ? null
        : {'expected': t.tomorrow!.expected, 'low': t.tomorrow!.low, 'high': t.tomorrow!.high},
    'activities': [
      for (final b in t.bouts)
        {
          'start': b.a.start,
          'end': b.a.end,
          'label': b.activity?.name,
          'confirmed': b.confirmed != null,
          'guess': b.recognition?.top.name,
          'confidence': b.recognition?.confidence,
          'training': b.isTraining,
          'points': b.points,
          'meanHr': b.a.meanHr,
          'peakHr': b.a.peakHr,
          'hrr': b.hrr,
          // What recognition saw, so a label can be checked afterwards
          // (docs/metrics/42): phone activity, steps, wrist, place.
          'features': b.features?.toJson(),
          'evidence': b.recognition?.evidence,
          'hrCeiling': b.hrCeiling,
        },
    ],
  };
}

Future<void> _save(AppDatabase db, TankToday t, {required bool isFinal}) async {
  final summary = daySummary(t);
  // The phone keeps steps for 7 days only: a rebuild keeps the count stored
  // earlier, unless it was counted before day-v8 (from the wrong midnight, so
  // often a few hours' worth): unknown is better than too few.
  if (summary['steps'] == null) {
    final old = await db.dayFor(dayKey(t.wake));
    if (old != null && dayVersion(old.algorithmVersion) >= 8) summary['steps'] = StoredDay(old).steps;
  }
  await db.saveDay(DailySummariesCompanion.insert(
    day: dayKey(t.wake),
    wakeUtc: t.wake.millisecondsSinceEpoch ~/ 1000,
    payload: jsonEncode(summary),
    algorithmVersion: kDayAlgorithm,
    isFinal: isFinal,
    computedAtUtc: DateTime.now().millisecondsSinceEpoch ~/ 1000,
  ));
}

/// Saves today as it stands (called whenever today's tank is rebuilt).
Future<void> saveToday(AppDatabase db, TankToday t) async {
  final stored = await db.dayFor(dayKey(t.wake));
  if (stored != null && stored.isFinal && stored.algorithmVersion == kDayAlgorithm) return;
  await _save(db, t, isFinal: false);
}

bool _running = false;

/// Finishes every day that has a following night: rebuilt as it stood at
/// that night's sleep onset, and marked final. Days already final with the
/// current methods are skipped.
Future<void> updateDays(AppDatabase db) async {
  if (_running) return;
  _running = true;
  try {
    final rows = await db.nightsSince(0);
    final nights = [for (final r in rows) StoredNight(r)];
    for (var i = 0; i + 1 < nights.length; i++) {
      final wake = DateTime.fromMillisecondsSinceEpoch(nights[i].wake * 1000);
      final stored = await db.dayFor(dayKey(wake));
      if (stored != null && stored.isFinal && stored.algorithmVersion == kDayAlgorithm) continue;
      // The day ends where the next night's still stretch begins (within the
      // tank's 20-hour window): heart rate can place sleep onset an hour and
      // more into it, and that stillness is the night, not a nap
      // (audit-2026-11 #5).
      final next = nights[i + 1];
      final lieDown = next.motionOnset == null || next.motionOnset! > next.onset ? next.onset : next.motionOnset!;
      var end = DateTime.fromMillisecondsSinceEpoch(lieDown * 1000);
      final cap = wake.add(const Duration(hours: 20, minutes: -1));
      if (end.isAfter(cap)) end = cap;
      if (!end.isAfter(wake)) continue;
      final t = await loadTank(db, end);
      if (t == null || t.wake != wake) continue;
      await _save(db, t, isFinal: true);
    }
  } finally {
    _running = false;
  }
}

/// The N of a stored day's 'day-vN', or 0.
int dayVersion(String v) => int.tryParse(RegExp(r'^day-v(\d+)').firstMatch(v)?.group(1) ?? '') ?? 0;

/// One stored day, read back.
class StoredDay {
  StoredDay(DailySummaryRow r)
      : day = r.day,
        isFinal = r.isFinal,
        p = jsonDecode(r.payload) as Map<String, Object?>;
  final String day;
  final bool isFinal;
  final Map<String, Object?> p;

  DateTime get date => DateTime.parse(day);
  double? n(String k) => (p[k] as num?)?.toDouble();
  double? get morning => n('morning');
  double get load => n('load') ?? 0;
  double get trainingLoad => n('trainingLoad') ?? 0;
  double? get sleepHours => n('sleepHours');
  double? get kcal => ((p['energy'] as Map?)?['total'] as num?)?.toDouble();
  double? get activeKcal => ((p['energy'] as Map?)?['active'] as num?)?.toDouble();
  int? get steps => (p['steps'] as num?)?.toInt();
  int get activeMinutes => (p['activeMinutes'] as num?)?.toInt() ?? 0;
  double? get impulse => n('impulse');
  StressDay get stress => StressDay(windows: [
        for (final w in (p['stress'] as List?) ?? const []) StressWindow((w as List)[0] as int, (w[1] as num).toDouble()),
      ]);

  List<int> get zones => [for (final z in (p['zones'] as List?) ?? const []) (z as num).toInt()];
  ({double expected, double low, double high})? get forecast {
    final f = p['forecast'] as Map?;
    if (f == null) return null;
    return (
      expected: (f['expected'] as num).toDouble(),
      low: (f['low'] as num).toDouble(),
      high: (f['high'] as num).toDouble(),
    );
  }

  List<Map<String, Object?>> get activities =>
      [for (final a in (p['activities'] as List?) ?? const []) (a as Map).cast<String, Object?>()];
}
