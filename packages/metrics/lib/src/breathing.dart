import 'dart:math' as math;

import 'second.dart';

// Breathing rate from respiratory sinus arrhythmia, and the night–day heart
// rate dip. Our own implementation of the published methods:
// docs/metrics/prior-art/breathing.md (Charlton et al. 2016 review; Lomb 1976,
// Scargle 1982 periodogram for uneven samples; DeBoer et al. 1984 beat Nyquist).

/// Window length for one breathing estimate: 5 minutes, the usual length
/// for a stable respiratory peak in a beat series (Charlton et al. 2016).
const int kBreathWindowSeconds = 300;

/// Search band: 6–30 breaths per minute.
const double kBreathLoHz = 0.1, kBreathHiHz = 0.5;

/// A window counts when its peak holds at least this share of the band's
/// power: a clear single rhythm, not broadband noise.
const double kBreathPeakShare = 0.10;

/// Top of the usual breathing band (24 /min, the HRV high-frequency band's
/// 0.40 Hz). Beats sample breathing once per beat, so a window resolves only
/// up to half its beat rate (DeBoer, Karemaker & Strackee 1984); below this a
/// faster breath folds back as a false slower one, so the window is withheld.
const double kBreathBandTopHz = 0.40;

/// Windows needed for a night's rate.
const int kBreathMinWindows = 6;

/// Windows within this many breaths/min of the night's median agree.
const double kBreathAgreement = 2.0;

/// Lomb–Scargle power of [y] (mean removed) sampled at times [t] (s), at
/// frequency [hz].
double lombScargle(List<double> t, List<double> y, double hz) {
  final w = 2 * math.pi * hz;
  var s2 = 0.0, c2 = 0.0;
  for (final x in t) {
    s2 += math.sin(2 * w * x);
    c2 += math.cos(2 * w * x);
  }
  final tau = math.atan2(s2, c2) / (2 * w);
  var yc = 0.0, ys = 0.0, cc = 0.0, ss = 0.0;
  for (var i = 0; i < t.length; i++) {
    final a = w * (t[i] - tau);
    final c = math.cos(a), s = math.sin(a);
    yc += y[i] * c;
    ys += y[i] * s;
    cc += c * c;
    ss += s * s;
  }
  return 0.5 * ((cc > 0 ? yc * yc / cc : 0) + (ss > 0 ? ys * ys / ss : 0));
}

/// The breathing rate (breaths/min) of one window of beats: [times] in
/// seconds, [nn] in ms. Null when the window has too few beats, beats too
/// slow to resolve the breathing band ([kBreathBandTopHz]), no clear peak,
/// or a peak at the highest rate the beats can resolve.
double? windowBreathRate(List<double> times, List<double> nn) {
  if (nn.length < 0.6 * kBreathWindowSeconds * 1000 / _median(nn)) return null;
  final m = nn.reduce((a, b) => a + b) / nn.length;
  final y = [for (final v in nn) v - m];
  final nyquist = 0.5 / (_median(nn) / 1000);
  final hi = math.min(kBreathHiHz, nyquist);
  if (nyquist < kBreathBandTopHz) return null;
  final power = <double>[];
  var bi = 0;
  var total = 0.0;
  for (var hz = kBreathLoHz; hz <= hi + 1e-9; hz += _breathStepHz) {
    final p = lombScargle(times, y, hz);
    total += p;
    if (p > (power.isEmpty ? 0 : power[bi])) bi = power.length;
    power.add(p);
  }
  if (power.isEmpty) return null;
  final best = power[bi], bestHz = kBreathLoHz + bi * _breathStepHz;
  if (total <= 0 || best / total < kBreathPeakShare) return null;
  if (bestHz >= hi - 0.01) return null;
  // The peak between grid points: the spectrum again around it at a tenth of
  // the step, so the rate is not held to the grid's 0.3 /min steps. A 5-min
  // window resolves about 0.2 /min (1/300 Hz), finer than the grid (breath-v3).
  var peakHz = bestHz, peak = best;
  for (var k = -9; k <= 9; k++) {
    final hz = bestHz + k * _breathStepHz / 10;
    if (k == 0 || hz < kBreathLoHz || hz > hi) continue;
    final p = lombScargle(times, y, hz);
    if (p > peak) {
      peak = p;
      peakHz = hz;
    }
  }
  return peakHz * 60;
}

/// Spectrum grid: 0.005 Hz, 0.3 breaths/min.
const double _breathStepHz = 0.005;

/// Night breathing rate and confidence (0–1) from kept beats: [times] (s,
/// increasing) and [nn] (ms). The rate is the median over 5-min windows;
/// confidence is the share of windows within [kBreathAgreement] of it.
(double?, double) nightBreathRate(List<double> times, List<double> nn) {
  if (times.isEmpty) return (null, 0);
  final rates = <double>[];
  var i = 0;
  for (var from = times.first; from < times.last; from += kBreathWindowSeconds) {
    final wt = <double>[], wn = <double>[];
    while (i < times.length && times[i] < from + kBreathWindowSeconds) {
      wt.add(times[i]);
      wn.add(nn[i]);
      i++;
    }
    if (wn.isEmpty) continue;
    final r = windowBreathRate(wt, wn);
    if (r != null) rates.add(r);
  }
  if (rates.length < kBreathMinWindows) return (null, 0);
  final med = _median(rates);
  final agree = rates.where((r) => (r - med).abs() <= kBreathAgreement).length / rates.length;
  return (med, agree);
}

/// Night–day heart-rate dip, %: (day mean − night mean) / day mean × 100.
/// Bands borrow the blood-pressure convention (O'Brien et al. 1988): ≥ 10 %
/// dipper, 0–10 % non-dipper, < 0 riser. Each side needs 300 readings.
({double pct, String band})? heartRateDip(List<double> day, List<double> night) {
  final d = [for (final v in day) if (v > 0) v], n = [for (final v in night) if (v > 0) v];
  if (d.length < 300 || n.length < 300) return null;
  final dm = d.reduce((a, b) => a + b) / d.length, nm = n.reduce((a, b) => a + b) / n.length;
  final pct = (dm - nm) / dm * 100;
  return (pct: pct, band: pct >= 10 ? 'dipper' : pct >= 0 ? 'non_dipper' : 'riser');
}

double _median(List<double> v) => median(v);
