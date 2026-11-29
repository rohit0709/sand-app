import 'dart:math' as math;

import 'beats.dart';
import 'second.dart';

// Heart rate variability. Spec: docs/metrics/10-beats-hrv-rhr.md.
// Definitions: Task Force of ESC/NASPE 1996 (RMSSD, SDNN, 5-min windows).

const int kWindowSeconds = 300;
const int kMinDifferences = 20;
const double kMinCoverage = 0.6;
const double kMaxCoverage = 1.1;
const int kMinValidWindows = 6;

/// HRV of one 5-minute window.
class WindowHrv {
  const WindowHrv({
    required this.start,
    required this.rmssd,
    required this.sdnn,
    required this.meanNn,
    required this.differences,
    required this.coverage,
    required this.meanHr,
    required this.motion,
  });

  final int start;
  final double? rmssd;
  final double? sdnn;
  final double? meanNn;
  final int differences;

  /// Σ kept RR ÷ window length. Valid range 0.6–1.1.
  final double coverage;
  final double? meanHr;

  /// Mean change of the gravity vector per second (g); a stillness measure.
  final double? motion;

  bool get valid =>
      rmssd != null && differences >= kMinDifferences && coverage >= kMinCoverage && coverage <= kMaxCoverage;
}

/// RMSSD over kept beats, using only differences between contiguous beats.
/// Task Force 1996: square root of the mean squared successive difference.
double? rmssdOf(List<Beat> beats) {
  var sum = 0.0;
  var n = 0;
  for (var i = 1; i < beats.length; i++) {
    final b = beats[i];
    if (!b.continuesPrevious) continue;
    final d = b.rrMs - beats[i - 1].rrMs;
    sum += d * d;
    n++;
  }
  return n == 0 ? null : math.sqrt(sum / n);
}

int _differences(List<Beat> beats) {
  var n = 0;
  for (var i = 1; i < beats.length; i++) {
    if (beats[i].continuesPrevious) n++;
  }
  return n;
}

/// Splits [from, to) into 5-min windows and computes HRV in each.
List<WindowHrv> windowedHrv(List<Second> seconds, int from, int to) {
  final cleaned = cleanBeats(seconds).beats;
  final out = <WindowHrv>[];
  for (var w = from; w + kWindowSeconds <= to; w += kWindowSeconds) {
    final end = w + kWindowSeconds;
    final inWin = cleaned.where((b) => b.ts >= w && b.ts < end).toList();
    // The first beat of a window may not difference with the previous window.
    final local = <Beat>[
      for (var i = 0; i < inWin.length; i++)
        i == 0 ? Beat(inWin[i].ts, inWin[i].rrMs, kept: inWin[i].kept, continuesPrevious: false) : inWin[i],
    ];
    final kept = local.where((b) => b.kept).map((b) => b.rrMs).toList();
    final secs = seconds.where((s) => s.ts >= w && s.ts < end).toList();
    final hrs = [for (final s in secs) if (s.hr != null) s.hr!.toDouble()];
    out.add(WindowHrv(
      start: w,
      rmssd: rmssdOf(local),
      sdnn: kept.length >= 2 ? sampleSd(kept) : null,
      meanNn: kept.isEmpty ? null : mean(kept),
      differences: _differences(local),
      coverage: kept.fold(0.0, (a, v) => a + v) / (kWindowSeconds * 1000),
      meanHr: hrs.isEmpty ? null : mean(hrs),
      motion: _motion(secs),
    ));
  }
  return out;
}

double? _motion(List<Second> secs) {
  final d = <double>[];
  for (var i = 1; i < secs.length; i++) {
    final a = secs[i - 1], b = secs[i];
    if (a.ax == null || b.ax == null || b.ts - a.ts != 1) continue;
    final dx = b.ax! - a.ax!, dy = b.ay! - a.ay!, dz = b.az! - a.az!;
    d.add(math.sqrt(dx * dx + dy * dy + dz * dz));
  }
  return d.isEmpty ? null : mean(d);
}

/// One night's HRV summary.
class NightHrv {
  const NightHrv({
    required this.rmssd,
    required this.lnRmssd,
    required this.sdnnIndex,
    required this.meanNn,
    required this.validWindows,
    required this.totalWindows,
    required this.keptFraction,
    required this.quietRmssd,
  });

  /// Primary: median of valid 5-min RMSSD windows (ms).
  final double? rmssd;
  final double? lnRmssd;

  /// Mean of 5-min SDNN (Task Force "SDNN index").
  final double? sdnnIndex;
  final double? meanNn;
  final int validWindows;
  final int totalWindows;

  /// Fraction of beats that survived cleaning.
  final double keptFraction;

  /// Research: median RMSSD of the calmest third of windows (lowest HR and
  /// motion), a slow-wave-sleep proxy (Herzig et al. 2018).
  final double? quietRmssd;

  bool get available => rmssd != null;

  /// 0–1 from how much of the night yielded valid windows and kept beats.
  double get confidence {
    if (!available || totalWindows == 0) return 0;
    final w = validWindows / totalWindows;
    return (0.6 * w + 0.4 * keptFraction).clamp(0, 1).toDouble();
  }
}

/// Nightly HRV over the main sleep period [sleepStart, sleepEnd).
NightHrv nightlyHrv(List<Second> seconds, int sleepStart, int sleepEnd) {
  final inSleep = seconds.where((s) => s.ts >= sleepStart && s.ts < sleepEnd).toList();
  final windows = windowedHrv(inSleep, sleepStart, sleepEnd);
  final valid = windows.where((w) => w.valid).toList();
  final cleaned = cleanBeats(inSleep);
  if (valid.length < kMinValidWindows) {
    return NightHrv(
      rmssd: null,
      lnRmssd: null,
      sdnnIndex: null,
      meanNn: null,
      validWindows: valid.length,
      totalWindows: windows.length,
      keptFraction: cleaned.keptFraction,
      quietRmssd: null,
    );
  }
  final rm = median([for (final w in valid) w.rmssd!]);

  // Calmest third: rank by mean HR plus motion (both ascending).
  final ranked = [...valid.where((w) => w.meanHr != null)];
  ranked.sort((a, b) => (a.meanHr! + 1000 * (a.motion ?? 0)).compareTo(b.meanHr! + 1000 * (b.motion ?? 0)));
  final quiet = ranked.take((ranked.length / 3).ceil()).toList();

  return NightHrv(
    rmssd: rm,
    lnRmssd: math.log(rm),
    sdnnIndex: mean([for (final w in valid) if (w.sdnn != null) w.sdnn!]),
    meanNn: mean([for (final w in valid) if (w.meanNn != null) w.meanNn!]),
    validWindows: valid.length,
    totalWindows: windows.length,
    keptFraction: cleaned.keptFraction,
    quietRmssd: quiet.length >= 3 ? median([for (final w in quiet) w.rmssd!]) : null,
  );
}
