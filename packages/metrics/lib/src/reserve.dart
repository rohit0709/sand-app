import 'dart:math' as math;

import 'energy.dart' show Sex;
import 'second.dart';

// Sleep / Load / Reserve: one tank. Spec and validation:
// docs/metrics/30-sleep-load-reserve.md; constants from
// docs/metrics/calibration/calibrate.py on the user's WHOOP history.

// ---------------------------------------------------------------------------
// 1. Morning level (measured).
// ---------------------------------------------------------------------------

/// Nights the morning level compares against, and the fewest it needs.
const int kMorningBaselineNights = 30;
const int kMorningMinNights = 7;

/// Composite → 0–100: quantiles of the composite and of the user's historical
/// morning scores, at 0, 5, … 100 %.
const kMorningCurveZ = <double>[
  -5.8815, -1.9434, -1.3205, -0.9600, -0.7338, -0.5373, -0.4192, -0.2579, -0.1159, -0.0076, 0.1020,
  0.1969, 0.3078, 0.3979, 0.4928, 0.5975, 0.6974, 0.8303, 0.9814, 1.2837, 2.0857,
];
const kMorningCurveScore = <double>[
  1.0, 12.0, 21.0, 26.0, 30.0, 34.0, 38.0, 43.0, 47.0, 50.0, 53.0,
  57.0, 61.0, 64.0, 69.0, 75.0, 78.0, 83.0, 88.0, 93.0, 99.0,
];

/// One night's inputs to the morning level.
class NightPhysiology {
  const NightPhysiology({required this.lnRmssd, required this.restingHr, this.breathing});
  final double? lnRmssd;
  final double? restingHr;
  final double? breathing;
}

class MorningLevel {
  const MorningLevel({
    required this.score,
    required this.composite,
    required this.zHrv,
    required this.zRestingHr,
    required this.zBreathing,
    required this.baselineNights,
    this.importedNights = 0,
    this.seed = const [],
  });

  /// 0–100, or null while calibrating (fewer than [kMorningMinNights] earlier
  /// nights) or when tonight's HRV or resting HR is missing.
  final double? score;
  final double? composite;
  final double? zHrv;
  final double? zRestingHr;
  final double? zBreathing;

  /// Earlier nights the baseline rests on, imported ones included.
  final int baselineNights;

  /// How many of [baselineNights] came from another app's export
  /// (docs/features/switching-from-whoop-noop.md). Above 0, the level is
  /// seeded from earlier history.
  final int importedNights;

  /// The imported nights still in the window, oldest first, already shifted
  /// to SAND's level ([seedNights]). Empty without an import.
  final List<NightPhysiology> seed;

  bool get calibrating => score == null && baselineNights < kMorningMinNights;
}

/// The morning level for [tonight], compared with [earlier] nights (oldest
/// first; only the last [kMorningBaselineNights] are used).
///
/// Composite = 0.6 z(ln RMSSD) − 0.3 z(resting HR) − 0.1 max(0, z(breathing)),
/// each z against the earlier nights' mean and sample SD.
///
/// [imported]: nights from another app's export that came before SAND's own
/// (oldest first). They fill the window ahead of [earlier], so each own night
/// pushes one out; see [seedNights] for the level shift.
MorningLevel morningLevel(NightPhysiology tonight, List<NightPhysiology> earlier,
    {List<NightPhysiology> imported = const []}) {
  final seed = seedNights(imported, earlier);
  final all = [...seed, ...earlier];
  final window = all.length > kMorningBaselineNights ? all.sublist(all.length - kMorningBaselineNights) : all;
  final fromSeed = math.max(0, seed.length - (all.length - window.length));
  final kept = window.take(fromSeed).toList();
  final importedNights = kept.where((n) => n.lnRmssd != null && n.restingHr != null).length;
  double? z(double? v, Iterable<double?> history) {
    final h = history.whereType<double>().toList();
    if (v == null || h.length < kMorningMinNights) return null;
    final sd = sampleSd(h);
    if (sd <= 0) return null;
    return (v - mean(h)) / sd;
  }

  final zh = z(tonight.lnRmssd, window.map((n) => n.lnRmssd));
  final zr = z(tonight.restingHr, window.map((n) => n.restingHr));
  final zbRaw = z(tonight.breathing, window.map((n) => n.breathing));
  final zb = zbRaw == null ? 0.0 : math.max(0.0, zbRaw);
  final nights = window.where((n) => n.lnRmssd != null && n.restingHr != null).length;
  if (zh == null || zr == null) {
    return MorningLevel(
        score: null, composite: null, zHrv: zh, zRestingHr: zr, zBreathing: zbRaw, baselineNights: nights, importedNights: importedNights, seed: kept);
  }
  final comp = 0.6 * zh - 0.3 * zr - 0.1 * zb;
  return MorningLevel(
    score: morningScore(comp),
    composite: comp,
    zHrv: zh,
    zRestingHr: zr,
    zBreathing: zbRaw,
    baselineNights: nights,
    importedNights: importedNights,
    seed: kept,
  );
}

/// Shrinkage for the level shift: own nights that count as much as the prior
/// "no offset". Chosen on a replay of 829 nights of WHOOP history from 145
/// start dates, with simulated method offsets of none, small (HRV −10 %, resting
/// HR +2) and large (HRV +30 %, resting HR −5): 8 was best or within 0.6 points
/// of best on every night 1–14 (docs/features/switching-from-whoop-noop.md).
const double kSeedShrinkNights = 8;

/// [imported] nights shifted, signal by signal, toward the level of SAND's own
/// [own] nights: by (median(own) − median(imported)) · n / (n + [kSeedShrinkNights]),
/// n the own values of that signal. Another app measures HRV and breathing its
/// own way, and only the person's z counts, so an offset between methods must
/// not read as a change; but a few own nights are too noisy to take at face
/// value, so the shift grows with them.
List<NightPhysiology> seedNights(List<NightPhysiology> imported, List<NightPhysiology> own) {
  if (imported.isEmpty) return const [];
  double shift(double? Function(NightPhysiology) f) {
    final o = own.map(f).whereType<double>().toList();
    final i = imported.map(f).whereType<double>().toList();
    if (o.isEmpty || i.isEmpty) return 0;
    return (median(o) - median(i)) * o.length / (o.length + kSeedShrinkNights);
  }

  final dh = shift((n) => n.lnRmssd), dr = shift((n) => n.restingHr), db = shift((n) => n.breathing);
  return [
    for (final n in imported)
      NightPhysiology(
        lnRmssd: n.lnRmssd == null ? null : n.lnRmssd! + dh,
        restingHr: n.restingHr == null ? null : n.restingHr! + dr,
        breathing: n.breathing == null ? null : n.breathing! + db,
      ),
  ];
}

/// Composite → 0–100 by linear interpolation on the calibration curve.
double morningScore(double composite) {
  const z = kMorningCurveZ, s = kMorningCurveScore;
  if (composite <= z.first) return s.first;
  if (composite >= z.last) return s.last;
  for (var i = 1; i < z.length; i++) {
    if (composite <= z[i]) {
      final t = (composite - z[i - 1]) / (z[i] - z[i - 1]);
      return s[i - 1] + t * (s[i] - s[i - 1]);
    }
  }
  return s.last;
}

// ---------------------------------------------------------------------------
// 2. Load (estimated during the day).
// ---------------------------------------------------------------------------

/// The owner's highest heart rate from their WHOOP workouts (third-highest
/// maximum). Only for zone pictures that do not yet take the person's own;
/// Load uses [personalHrMax].
const int kHrMaxSeed = 202;

/// Points of tomorrow's level per unit of heart-rate impulse.
const double kLoadPointsPerImpulse = 0.04765;

/// Seconds below this fraction of heart-rate reserve add no Load: the top of
/// "very light" intensity (< 30 % HRR, ACSM; Garber et al. 2011). Checked
/// against WHOOP day strain on the owner's history (spec 30, Load check).
const double kLoadFloor = 0.30;

/// Max heart rate from age: Tanaka, Monahan & Seals 2001 (208 − 0.7 · age;
/// meta-analysis of 18,712 people plus 514 lab tests), and for women Gulati et
/// al. 2010 (206 − 0.88 · age; 5,437 women, symptom-limited treadmill tests).
/// docs/metrics/prior-art/max-hr.md.
double hrMaxForAge(double age, {Sex sex = Sex.male}) => sex == Sex.female ? 206 - 0.88 * age : 208 - 0.7 * age;

/// Age used for [hrMaxForAge] when the profile has no birth year.
const double kHrMaxDefaultAge = 30;

/// Imported workouts needed before their maxima stand for the person's own.
const int kHrMaxHistoryMin = 20;

/// A person's max heart rate: their own imported workout history (third-highest
/// maximum, once there are [kHrMaxHistoryMin]), else the age formula for
/// [sex]; raised by
/// any higher rate SAND has seen held while moving ([heldCeilings]).
double personalHrMax({double? age, Sex sex = Sex.male, List<num> historyMaxima = const [], Iterable<num> heldCeilings = const []}) {
  var m = hrMaxForAge(age ?? kHrMaxDefaultAge, sex: sex);
  if (historyMaxima.length >= kHrMaxHistoryMin) {
    final sorted = [...historyMaxima]..sort((a, b) => b.compareTo(a));
    m = sorted[2].toDouble();
  }
  for (final c in heldCeilings) {
    if (c > m) m = c.toDouble();
  }
  return m;
}

/// Banister's weighting k · e^(b·x), as published for men (0.64, 1.92) and for
/// women (0.86, 1.67) (Banister 1991; Morton, Fitz-Clarke & Banister 1990).
(double, double) banisterCoefficients(Sex sex) => sex == Sex.female ? (0.86, 1.67) : (0.64, 1.92);

/// Banister heart-rate impulse for one second at [hr]: (1/60) · x · k · e^(b·x),
/// x = fraction of heart-rate reserve, clamped 0–1; zero below [kLoadFloor].
double impulsePerSecond(num hr, double restingHr, double hrMax, {Sex sex = Sex.male}) {
  final x = ((hr - restingHr) / (hrMax - restingHr)).clamp(0.0, 1.0);
  if (x < kLoadFloor) return 0;
  final (k, b) = banisterCoefficients(sex);
  return x * k * math.exp(b * x) / 60;
}

/// Impulse over [seconds] (1 Hz records; missing heart rate counts as zero:
/// no reading, no load claimed).
double impulse(Iterable<Second> seconds, {required double restingHr, required double hrMax, Sex sex = Sex.male}) {
  var sum = 0.0;
  for (final s in seconds) {
    final hr = s.hr;
    if (hr != null && hr > 0) sum += impulsePerSecond(hr, restingHr, hrMax, sex: sex);
  }
  return sum;
}

/// Load in Reserve points for an impulse.
double loadPoints(double impulse) => impulse * kLoadPointsPerImpulse;

// ---------------------------------------------------------------------------
// 3. Tomorrow's forecast and tonight's sleep.
// ---------------------------------------------------------------------------

const _intercept = 46.7534;
const _usual = 0.3039;
const _carry = 0.1094;
const kSleepPointsPerHour = 8.2653;
const kSleepGainCapHours = 1.0;

/// Half the width of the range half of past forecasts landed in, and 80 %.
const double kForecastHalfWidth50 = 15.6;
const double kForecastHalfWidth80 = 26.8;

class Forecast {
  const Forecast({required this.expected, required this.low, required this.high});
  final double expected;

  /// The range half of past mornings landed in.
  final double low;
  final double high;
}

/// Tomorrow morning's level.
///
/// [usual]: mean of the last 30 mornings. [thisMorning]: today's level.
/// [impulse]: today's heart-rate impulse so far (or planned total).
/// [sleepVsUsualHours]: tonight's sleep minus the usual (median of the last
/// 30 nights); 0 means a usual night. Gains are capped at +1 h.
Forecast forecastTomorrow({
  required double usual,
  required double thisMorning,
  required double impulse,
  double sleepVsUsualHours = 0,
}) {
  final sleep = sleepVsUsualHours.clamp(-4.0, kSleepGainCapHours);
  final e = (_intercept +
          _usual * usual +
          _carry * (thisMorning - usual) +
          kSleepPointsPerHour * sleep -
          kLoadPointsPerImpulse * impulse)
      .clamp(0.0, 100.0)
      .toDouble();
  return Forecast(
    expected: e,
    low: (e - kForecastHalfWidth50).clamp(0.0, 100.0).toDouble(),
    high: (e + kForecastHalfWidth50).clamp(0.0, 100.0).toDouble(),
  );
}

/// Extra sleep tonight (hours, 0–1) that brings tomorrow's forecast back to
/// [usual], given today's [impulse].
double extraSleepTonight({required double usual, required double thisMorning, required double impulse}) {
  final f = forecastTomorrow(usual: usual, thisMorning: thisMorning, impulse: impulse).expected;
  if (f >= usual) return 0;
  return ((usual - f) / kSleepPointsPerHour).clamp(0.0, kSleepGainCapHours).toDouble();
}

// ---------------------------------------------------------------------------
// 4. Through the day: the awake drain (two-process model, Process S).
// ---------------------------------------------------------------------------
//
// Sleep pressure S rises while awake toward 1 with time constant 18.2 h and
// falls during sleep toward 0 with 4.2 h (Daan, Beersma & Borbély 1984). It
// is the textbook "tank" of sleep science, so the everyday drain of being
// awake is taken from it as published, not fitted. With 16 h awake and 8 h
// asleep it settles at S ≈ 0.62 at bedtime and ≈ 0.09 at waking, leaving
// (1 − 0.62)/(1 − 0.09) ≈ 41 % of the morning level by bedtime.

const double kSleepPressureRiseHours = 18.2;
const double kSleepPressureFallHours = 4.2;

/// Steady-state sleep pressure at bedtime for 16 h awake / 8 h asleep.
const double kSleepPressureAtBedtime = 0.6235;

/// Sleep pressure on waking after [sleepHours] (from a usual bedtime level).
double sleepPressureAtWake(double sleepHours) =>
    kSleepPressureAtBedtime * math.exp(-math.max(0, sleepHours) / kSleepPressureFallHours);

/// Sleep pressure after [hoursAwake] since waking with [atWake].
double sleepPressure(double hoursAwake, double atWake) =>
    1 - (1 - atWake) * math.exp(-math.max(0, hoursAwake) / kSleepPressureRiseHours);

/// Share of the morning level left after [hoursAwake] from being awake alone.
double awakeShare(double hoursAwake, double atWake) =>
    (1 - sleepPressure(hoursAwake, atWake)) / (1 - atWake);

/// Reserve at a moment: the morning level, less the awake drain and Load.
/// May go below zero: a deficit carried into the night.
double reserveAt({
  required double morning,
  required double hoursAwake,
  required double lastSleepHours,
  required double loadSoFar,
}) =>
    morning * awakeShare(hoursAwake, sleepPressureAtWake(lastSleepHours)) - loadSoFar;
