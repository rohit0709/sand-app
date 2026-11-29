import 'dart:math' as math;


import 'beats.dart';
import 'second.dart';

// Stress while awake. Spec: docs/metrics/50-stress.md.
//
// Each 5-minute window of waking time is scored only when you are still
// (wrist movement too small to disturb beat timing) and not exercising
// (outside detected activities, heart rate under 30 % of reserve), as
// Firstbeat does: movement makes wrist HRV unreadable. The score is the
// Baevsky Stress Index of the window's cleaned beat intervals ([baevskySi],
// our own), judged against your own still windows (stress-v3).
// Baevsky's published bands come from ECG at rest; wrist pulse intervals are
// noisier, which lowers the index across the board (on the owner's strap
// almost every window read under 50, "calm"), so the bands are personal from
// the start and the day reads "learning" until there are enough windows.
// It measures autonomic tension, not feelings: caffeine, heat, digestion
// and illness raise it too.

enum StressLevel { calm, normal, stressed, high }

/// Where calm ends, stressed begins and high begins, in Stress Index units.
class StressBands {
  const StressBands(this.calm, this.stressed, this.high, {this.personal = false, this.windows = 0});

  /// Baevsky's ECG resting bands. Kept for reference and tests; the app does
  /// not judge levels with them (see the note at the top).
  static const population = StressBands(50, 150, 500);

  /// Not enough of your own windows yet: levels are not judged, and the day
  /// shows how far learning has got.
  const StressBands.learning(int windows) : this(50, 150, 500, windows: windows);

  /// Still windows needed for personal bands: six hours of waking
  /// stillness, a day or two of ordinary days. A median and MAD over 72
  /// values are stable to a few percent.
  static const minWindows = 72;

  /// Your own bands from your history of still windows: on the log scale
  /// (the index is strongly right-skewed), calm below your median minus one
  /// robust standard deviation, stressed above median plus one, high above
  /// plus two. The same "against your normal" rule as HRV; null until there
  /// are [minWindows] windows.
  static StressBands? fromHistory(List<double> si) {
    final v = [for (final x in si) if (x > 0) math.log(x)]..sort();
    if (v.length < minWindows) return null;
    final median = v[v.length ~/ 2];
    final dev = [for (final x in v) (x - median).abs()]..sort();
    final sd = math.max(dev[dev.length ~/ 2] * 1.4826, 0.05);
    return StressBands(math.exp(median - sd), math.exp(median + sd), math.exp(median + 2 * sd),
        personal: true, windows: v.length);
  }

  final double calm;
  final double stressed;
  final double high;
  final bool personal;
  final int windows;

  StressLevel levelOf(double si) => si < calm
      ? StressLevel.calm
      : si < stressed
          ? StressLevel.normal
          : si < high
              ? StressLevel.stressed
              : StressLevel.high;
}

/// The bands in use. The app sets personal bands once your history allows;
/// everything else (tests, a fresh install) uses the population bands.
StressBands stressBands = StressBands.population;

/// Whether levels can be judged yet (personal bands in use).
bool get stressLearned => stressBands.personal;

StressLevel stressLevelOf(double si) => stressBands.levelOf(si);

class StressWindow {
  const StressWindow(this.start, this.si);

  /// Unix seconds; each window is 5 minutes.
  final int start;

  /// Baevsky Stress Index.
  final double si;
  /// Until your own bands are learned every window reads normal: SAND does
  /// not call a window calm or stressed on bands that do not fit wrist data.
  StressLevel get level => stressLearned ? stressLevelOf(si) : StressLevel.normal;
}

const int kStressWindowSec = 300;

/// Share of a window's seconds that must be still, and the movement (degrees
/// of forearm angle change per second) below which a second is still.
const double kStillShare = 0.8;
const double kStillDegPerSec = 2.0;

/// A window needs this share of its beats to survive cleaning, and this many
/// clean beats (about half the beats of 5 minutes at rest).
const double kStressMinKept = 0.6;
const int kStressMinBeats = 120;

/// Width of the interval histogram's bins (Baevsky's standard, 50 ms).
const double kStressBinMs = 50;

/// Smallest interval range (ms) the index is computed on. Beats are timed to
/// the ms; at rest the range is 150–500 ms.
const double kStressMinRangeMs = 10;

/// Baevsky's stress index of one short stretch of clean beat intervals [nn]
/// (ms): SI = AMo / (2 · Mo · MxDMn), with Mo the centre of the most filled
/// 50-ms bin (s), AMo the share of intervals in it (%), and MxDMn the range
/// (s) (Baevsky & Chernikova 2017, Cardiometry 10:66; our implementation).
/// Null with under 2 intervals or a range under [kStressMinRangeMs]: that is
/// beat-timing resolution, not variability, and makes the index explode.
double? baevskySi(List<double> nn) {
  if (nn.length < 2) return null;
  final counts = <int, int>{};
  for (final v in nn) {
    final b = (v / kStressBinMs).floor();
    counts[b] = (counts[b] ?? 0) + 1;
  }
  var modeBin = 0, modeCount = 0;
  for (final e in counts.entries) {
    // Ties go to the shorter interval, so the result does not depend on order.
    if (e.value > modeCount || (e.value == modeCount && e.key < modeBin)) {
      modeBin = e.key;
      modeCount = e.value;
    }
  }
  final mo = (modeBin + 0.5) * kStressBinMs / 1000;
  final amo = 100 * modeCount / nn.length;
  final range = (nn.reduce(math.max) - nn.reduce(math.min)) / 1000;
  if (range * 1000 < kStressMinRangeMs) return null;
  return amo / (2 * mo * range);
}

/// Stress windows over waking [seconds] (1 Hz, oldest first), skipping
/// [exclude] spans (activities) and windows that are not still.
List<StressWindow> stressWindows(
  List<Second> seconds, {
  required double restingHr,
  required double hrMax,
  List<(int, int)> exclude = const [],
}) {
  if (seconds.isEmpty) return const [];
  final ceiling = restingHr + 0.30 * (hrMax - restingHr);
  final byWin = <int, List<Second>>{};
  for (final s in seconds) {
    byWin.putIfAbsent(s.ts ~/ kStressWindowSec * kStressWindowSec, () => []).add(s);
  }
  final out = <StressWindow>[];
  for (final start in byWin.keys.toList()..sort()) {
    final end = start + kStressWindowSec;
    if (exclude.any((e) => start < e.$2 && end > e.$1)) continue;
    final ss = byWin[start]!;
    if (ss.length < kStressWindowSec * 0.8) continue;
    // Still enough?
    var still = 0, hrN = 0;
    var hrSum = 0.0;
    double? prev;
    for (final s in ss) {
      final x = s.ax, y = s.ay, z = s.az;
      if (x != null && y != null && z != null) {
        final a = math.atan2(z, math.sqrt(x * x + y * y)) * 180 / math.pi;
        if (prev != null && (a - prev).abs() < kStillDegPerSec) still++;
        prev = a;
      }
      if (s.hr != null && s.hr! > 0) {
        hrSum += s.hr!;
        hrN++;
      }
    }
    if (still < ss.length * kStillShare || hrN < ss.length * 0.8) continue;
    if (hrSum / hrN >= ceiling) continue;
    // The index expects cleaned intervals: one misread beat widens the range
    // (MxDMn) and drives the score towards zero. Same cleaning as HRV; a
    // window that loses more than 40 % of its beats is not trusted.
    final cleaned = cleanBeats(ss);
    if (cleaned.keptFraction < kStressMinKept || cleaned.kept.length < kStressMinBeats) continue;
    final nn = [for (final b in cleaned.kept) b.rrMs];
    final si = baevskySi(nn);
    if (si == null || !si.isFinite) continue;
    out.add(StressWindow(start, si));
  }
  return out;
}

/// The day in stress: minutes at each level, and the median index.
class StressDay {
  const StressDay({required this.windows});
  final List<StressWindow> windows;

  int minutes(StressLevel l) => windows.where((w) => w.level == l).length * kStressWindowSec ~/ 60;
  int get scoredMinutes => windows.length * kStressWindowSec ~/ 60;
  int get stressedMinutes => minutes(StressLevel.stressed) + minutes(StressLevel.high);

  double? get medianSi {
    if (windows.isEmpty) return null;
    final v = [for (final w in windows) w.si]..sort();
    return v[v.length ~/ 2];
  }

  /// Stretches of 20 minutes or more of stress, (start, end) unix seconds;
  /// one unscored or calmer window inside does not break a stretch.
  List<(int, int)> get stretches {
    final out = <(int, int)>[];
    int? a;
    int? b;
    var lull = 0;
    for (final w in windows) {
      final stressed = w.level == StressLevel.stressed || w.level == StressLevel.high;
      final adjacent = b != null && w.start - b <= 2 * kStressWindowSec;
      if (stressed) {
        if (a == null || !adjacent) {
          if (a != null && b! - a >= 1200) out.add((a, b));
          a = w.start;
        }
        b = w.start + kStressWindowSec;
        lull = 0;
      } else if (a != null) {
        lull++;
        if (lull > 1 || !adjacent) {
          if (b! - a >= 1200) out.add((a, b));
          a = null;
          b = null;
          lull = 0;
        }
      }
    }
    if (a != null && b! - a >= 1200) out.add((a, b));
    return out;
  }
}
