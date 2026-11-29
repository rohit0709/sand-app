import 'dart:math' as math;

import 'beats.dart';
import 'breathing.dart';
import 'second.dart';
import 'sleep.dart';

// Sleep details, multi-night measures, breathing rate, need and debt.
// Spec: docs/metrics/21-sleep-details.md.

/// A wake bout inside the sleep window counts as an awakening from 2 min:
/// shorter breaks in stillness are repositioning, not waking (our threshold,
/// stated in the spec).
const int kAwakeningSeconds = 120;

class SleepDetails {
  const SleepDetails({
    required this.awakenings,
    required this.longestAwakeningSeconds,
    required this.stillBeforeSleepSeconds,
    required this.midpoint,
    required this.hrDipPct,
    required this.hrDipBand,
    required this.breathingRate,
    required this.breathingConfidence,
  });

  final int awakenings;
  final int longestAwakeningSeconds;

  /// Lying still before heart rate showed sleep (motion onset → sleep onset).
  /// An estimate of time to fall asleep; null without heart rate.
  final int? stillBeforeSleepSeconds;

  /// Midpoint of the sleep window (unix seconds).
  final int midpoint;

  /// Night vs day heart rate, % ([heartRateDip]; ≥ 10 % "dipper").
  final double? hrDipPct;
  final String? hrDipBand;

  /// Breaths per minute during sleep from respiratory sinus arrhythmia
  /// ([nightBreathRate], Lomb–Scargle on beat times).
  final double? breathingRate;
  final double breathingConfidence;
}

/// Details for one night. [daySeconds] = the whole analysis day (noon–noon).
SleepDetails sleepDetails(SleepNight n, List<Second> daySeconds) {
  final awakeBouts = [for (final b in n.wakeBouts) if (b.$2 - b.$1 >= kAwakeningSeconds) b];
  final night = [for (final s in daySeconds) if (s.ts >= n.onset && s.ts < n.wake) s];
  final day = [
    for (final s in daySeconds)
      if ((s.ts < n.onset || s.ts >= n.wake) && !n.naps.any((p) => s.ts >= p.$1 && s.ts < p.$2)) s,
  ];

  final dip = heartRateDip(
    [for (final s in day) if (s.hr != null) s.hr!.toDouble()],
    [for (final s in night) if (s.hr != null) s.hr!.toDouble()],
  );

  final resp = breathingRate(night);

  return SleepDetails(
    awakenings: awakeBouts.length,
    longestAwakeningSeconds: awakeBouts.fold(0, (a, b) => math.max(a, b.$2 - b.$1)),
    stillBeforeSleepSeconds:
        (n.usedHeartRate && n.motionOnset != null && n.onset > n.motionOnset!) ? n.onset - n.motionOnset! : null,
    midpoint: (n.onset + n.wake) ~/ 2,
    hrDipPct: dip?.pct,
    hrDipBand: dip?.band,
    breathingRate: resp.$1,
    breathingConfidence: resp.$2,
  );
}

/// Breathing rate (breaths/min) and confidence from the night's beats
/// ([nightBreathRate]: Lomb–Scargle per 5-min window, median of windows).
(double?, double) breathingRate(List<Second> night) {
  final (t, nn) = beatSeries(night);
  return nightBreathRate(t, nn);
}

/// Kept beats of [night] as (time s, interval ms). Within a contiguous run,
/// each beat is the previous beat plus its interval (the only sub-second
/// timing that exists); at every gap the clock re-anchors to the record's
/// second.
(List<double>, List<double>) beatSeries(List<Second> night) {
  final nn = <double>[], times = <double>[];
  double? t;
  for (final b in cleanBeats(night).beats) {
    if (!b.kept) {
      t = null;
      continue;
    }
    t = (b.continuesPrevious && t != null) ? t + b.rrMs / 1000 : b.ts.toDouble();
    nn.add(b.rrMs);
    times.add(t);
  }
  return (times, nn);
}

// ---------------------------------------------------------------------------
// Multi-night measures.
// ---------------------------------------------------------------------------

/// One stored night, as multi-night measures need it.
class NightSummary {
  const NightSummary({
    required this.dayStart,
    required this.onset,
    required this.wake,
    required this.asleepSeconds,
    this.wakeBouts = const [],
    this.free = false,
    this.partial = false,
  });

  /// Noon (local) that starts the analysis day, unix seconds.
  final int dayStart;
  final int onset;
  final int wake;
  final int asleepSeconds;
  final List<(int, int)> wakeBouts;

  /// A night without an alarm or obligation (weekend by default).
  final bool free;

  /// Cut short by a gap (strap flat or off): its time asleep is not all the
  /// sleep there was, so it sets neither need nor debt.
  final bool partial;
}

/// The nights that woke within the 7 calendar days up to the last one: a
/// missing night is neither shortfall nor surplus (S3), and a partial night
/// is left out the same way.
List<NightSummary> debtWeek(List<NightSummary> nights) {
  if (nights.isEmpty) return const [];
  final from = nights.last.wake - 7 * 86400 + 3600;
  return [for (final n in nights) if (n.wake >= from && !n.partial) n];
}

class Regularity {
  const Regularity({required this.sri, required this.onsetSdMin, required this.wakeSdMin, required this.nights});

  /// Sleep Regularity Index, −100…100 ([sleepRegularityIndex], Phillips et
  /// al. 2017). Needs ≥ 7 consecutive days to be meaningful.
  final double? sri;

  /// Night-to-night spread of bedtime and wake time (minutes, SD).
  final double? onsetSdMin;
  final double? wakeSdMin;
  final int nights;
}

/// Regularity over the given nights (oldest first, consecutive days).
Regularity regularity(List<NightSummary> nights) {
  if (nights.length < 2) return Regularity(sri: null, onsetSdMin: null, wakeSdMin: null, nights: nights.length);
  double minutesIntoDay(int t, int dayStart) => (t - dayStart) / 60.0;
  final on = [for (final n in nights) minutesIntoDay(n.onset, n.dayStart)];
  final wk = [for (final n in nights) minutesIntoDay(n.wake, n.dayStart)];

  // Per-minute sleep/wake for each noon–noon day, for the SRI.
  final vec = <bool>[];
  for (final n in nights) {
    for (var m = 0; m < 1440; m++) {
      final t = n.dayStart + m * 60;
      final inWindow = t >= n.onset && t < n.wake;
      final inWake = n.wakeBouts.any((b) => t >= b.$1 && t < b.$2);
      vec.add(inWindow && !inWake);
    }
  }
  final sri = nights.length >= 7 ? sleepRegularityIndex(vec, 1440) : null;
  return Regularity(sri: sri, onsetSdMin: sampleSd(on), wakeSdMin: sampleSd(wk), nights: nights.length);
}

/// Sleep Regularity Index (Phillips et al. 2017, Sci Rep 7:3216; our
/// implementation): the chance of being in the same state (asleep or awake)
/// at the same clock time on consecutive days, scaled to −100…100:
/// SRI = −100 + 200 / (M · (N − 1)) · Σ same-state epochs, for N days of M
/// epochs. [asleep] is N × [perDay] epochs, day after day. 100 = identical
/// days, 0 = chance, −100 = exactly reversed. Null under 2 days.
double? sleepRegularityIndex(List<bool> asleep, int perDay) {
  final days = asleep.length ~/ perDay;
  if (days < 2) return null;
  var same = 0;
  for (var d = 1; d < days; d++) {
    for (var i = 0; i < perDay; i++) {
      if (asleep[d * perDay + i] == asleep[(d - 1) * perDay + i]) same++;
    }
  }
  return -100 + 200 * same / (perDay * (days - 1));
}

class SleepNeed {
  const SleepNeed({
    required this.baselineNeedSeconds,
    required this.debtSeconds,
    required this.tonightNeedSeconds,
    required this.lastNightPerformance,
    required this.fromFreeNights,
  });

  /// Your usual need: 75th percentile of time asleep on free nights.
  final double? baselineNeedSeconds;

  /// Net shortfall over the nights of the last 7 calendar days (surplus
  /// nights repay it; missing and partial nights count as neither), ≥ 0.
  final double? debtSeconds;

  /// Baseline + one seventh of the debt (repay over about a week), at most
  /// [kMaxRepaySeconds] above it and never over [kMaxNeedSeconds].
  final double? tonightNeedSeconds;

  /// Last night's time asleep ÷ its need, capped at 100 %.
  final double? lastNightPerformance;

  /// How many free nights the baseline rests on.
  final int fromFreeNights;
}

/// Free nights needed before your own need replaces the 8 h default. Below
/// this the 75th percentile is the highest or second-highest night, which on
/// 31 Oct 2026 was a 10.35 h recovery night (spec 21, "Plausible need").
const int kMinFreeNights = 7;

/// A learned need is kept inside 6–10 h, the range the National Sleep
/// Foundation calls "may be appropriate" for adults (Hirshkowitz et al. 2015,
/// Sleep Health 1:40); outside it a need is more likely a data artefact.
const double kMinNeedSeconds = 6 * 3600;
const double kMaxNeedSeconds = 10 * 3600;

/// At most 1 h of debt is repaid in one night: recovery sleep after a week
/// of restriction runs about 1–2 h over baseline on the first night and less
/// after (Banks et al. 2010, Sleep 33:1013), and more than an hour early
/// would only put the bedtime out of reach.
const double kMaxRepaySeconds = 3600;

/// Sleep need and debt. Our model (spec §3): baseline need from free nights
/// (the p75 rule OpenStrap uses for its "free night" sleep), debt as the net
/// 7-night shortfall (chronic restriction accumulates, Van Dongen et al. 2003),
/// repaid over a week. No strain bonus until there is evidence for its size.
SleepNeed sleepNeed(List<NightSummary> nights) {
  final free = [for (final n in nights.reversed.take(60)) if (n.free && !n.partial) n.asleepSeconds.toDouble()];
  if (free.length < kMinFreeNights) {
    return SleepNeed(
      baselineNeedSeconds: null,
      debtSeconds: null,
      tonightNeedSeconds: null,
      lastNightPerformance: null,
      fromFreeNights: free.length,
    );
  }
  free.sort();
  final baseline = free[(0.75 * (free.length - 1)).round()].clamp(kMinNeedSeconds, kMaxNeedSeconds).toDouble();
  final net = debtWeek(nights).fold(0.0, (a, n) => a + (baseline - n.asleepSeconds));
  final debt = math.max(0.0, net);
  final last = nights.isEmpty ? null : nights.last.asleepSeconds / baseline;
  return SleepNeed(
    baselineNeedSeconds: baseline,
    debtSeconds: debt,
    tonightNeedSeconds: math.min(baseline + math.min(debt / 7, kMaxRepaySeconds), kMaxNeedSeconds),
    lastNightPerformance: last == null ? null : math.min(1.0, last),
    fromFreeNights: free.length,
  );
}
