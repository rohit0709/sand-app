import 'dart:math' as math;


import 'reserve.dart';
import 'second.dart';

// Daytime measures. Spec: docs/metrics/43-daytime.md.

// ---------------------------------------------------------------------------
// Naps, and what they put back.
// ---------------------------------------------------------------------------

/// Naps while awake: 20–180 minutes with the wrist asleep-still (under 1° of
/// forearm-angle change between seconds) and heart rate within 20 % of
/// heart-rate reserve above your resting rate, outside [exclude]
/// (activities) and not before [notBefore] (an hour after waking: sleep that
/// soon is the night continuing, handled by the night's analysis). The night detector's nap rule needs the whole day; this one
/// works on the day so far.
/// Asleep, the wrist moves under 1° a second in ~90 % of minutes (both strap
/// generations); sitting awake jitters 1–5°. Daytime sleep runs a few beats
/// above the overnight resting rate, hence the 20 % ceiling.
const kNapStillDegrees = 1.0;
const kNapHrrFraction = 0.20;

/// Non-qualifying minutes bridged inside a nap: posture shifts in sleep.
const kNapBridgeMinutes = 5;

/// Share of a nap's minutes that must be asleep-still. A real 69-minute nap
/// was 84 % still and nights are 87–91 %; ten still minutes scattered among
/// arm swings over 20 minutes in the evening were 45 % (2026-10-20). Set on
/// the replay (docs/metrics/43-daytime.md).
const kNapStillShare = 0.70;

/// A minute moving this much (mean forearm-angle change, °/s) is someone
/// awake and doing something: it ends a nap rather than being bridged. Posture
/// shifts in that real nap reached 6.6.
const kNapAwakeMovement = 10.0;

List<(int, int)> detectNaps(
  List<Second> seconds, {
  required double restingHr,
  required double hrMax,
  List<(int, int)> exclude = const [],
  int? notBefore,
}) {
  if (seconds.isEmpty) return const [];
  final ceiling = restingHr + kNapHrrFraction * (hrMax - restingHr);
  // Per minute: still and low, or moving like someone awake.
  final byMin = <int, List<Second>>{};
  for (final s in seconds) {
    byMin.putIfAbsent(s.ts ~/ 60, () => []).add(s);
  }
  // (still and low, awake-moving)
  (bool, bool) minute(int m) {
    final ss = byMin[m];
    if (ss == null || ss.length < 40) return (false, false);
    double? prev;
    var moved = 0.0, sum = 0.0;
    var n = 0;
    for (final s in ss) {
      final x = s.ax, y = s.ay, z = s.az;
      if (x == null || y == null || z == null) continue;
      final a = math.atan2(z, math.sqrt(x * x + y * y)) * 180 / math.pi;
      if (prev != null) {
        final d = (a - prev).abs();
        moved = math.max(moved, d);
        sum += d;
        n++;
      }
      prev = a;
    }
    final awake = n > 0 && sum / n >= kNapAwakeMovement;
    final t = m * 60;
    if (notBefore != null && t < notBefore) return (false, awake);
    if (exclude.any((e) => t >= e.$1 && t < e.$2)) return (false, awake);
    final hrs = [for (final s in ss) if (s.hr != null && s.hr! > 0) s.hr!];
    if (hrs.length < 30) return (false, awake);
    if (hrs.reduce((a, b) => a + b) / hrs.length > ceiling) return (false, awake);
    return (moved < kNapStillDegrees, awake);
  }

  final out = <(int, int)>[];
  // A run of still minutes with short bridges: keep its longest stretch that
  // is still enough and long enough.
  void close(List<int> still) {
    (int, int)? best;
    for (var i = 0; i < still.length; i++) {
      for (var j = still.length - 1; j >= i; j--) {
        final span = still[j] + 1 - still[i];
        if (span < 20 || span > 180) continue;
        if ((j - i + 1) / span < kNapStillShare) continue;
        if (best == null || span > best.$2 + 1 - best.$1) best = (still[i], still[j]);
        break;
      }
    }
    if (best != null) out.add((best.$1 * 60, (best.$2 + 1) * 60));
  }

  final mins = byMin.keys.toList()..sort();
  var run = <int>[];
  for (final m in mins) {
    final (still, awake) = minute(m);
    if (run.isNotEmpty && (awake || m - run.last > kNapBridgeMinutes + 1)) {
      close(run);
      run = [];
    }
    if (still) run.add(m);
  }
  if (run.isNotEmpty) close(run);
  return out;
}

/// Reserve at [at] (unix s) after waking at [wake], with naps: sleep pressure
/// rises while awake and falls during each nap (Process S, the same published
/// time constants as [reserveAt]), so a nap puts some of the morning back.
/// Never above the morning level.
double reserveAtWithNaps({
  required double morning,
  required int wake,
  required int at,
  required double lastSleepHours,
  required double loadSoFar,
  List<(int, int)> naps = const [],
}) {
  final s0 = sleepPressureAtWake(lastSleepHours);
  var s = s0;
  var t = wake;
  for (final (a, b) in [...naps]..sort((x, y) => x.$1.compareTo(y.$1))) {
    if (a >= at) break;
    final awakeH = (a - t) / 3600;
    if (awakeH > 0) s = 1 - (1 - s) * math.exp(-awakeH / kSleepPressureRiseHours);
    final napH = (math.min(b, at) - a) / 3600;
    if (napH > 0) s = s * math.exp(-napH / kSleepPressureFallHours);
    t = math.min(b, at);
  }
  final rest = (at - t) / 3600;
  if (rest > 0) s = 1 - (1 - s) * math.exp(-rest / kSleepPressureRiseHours);
  final share = math.min(1.0, (1 - s) / (1 - s0));
  return morning * share - loadSoFar;
}

// ---------------------------------------------------------------------------
// Today's Load target.
// ---------------------------------------------------------------------------

/// Load points still available today that keep tomorrow's expected level at
/// or above [target] (by default your usual), with a usual night's sleep: the
/// forecast (spec 30 §5) solved for impulse. 0 when already past it.
double loadRoom({
  required double usual,
  required double thisMorning,
  required double impulseSoFar,
  double? target,
}) {
  final goal = target ?? usual;
  final atZero = forecastTomorrow(usual: usual, thisMorning: thisMorning, impulse: 0).expected;
  final totalImpulse = (atZero - goal) / kLoadPointsPerImpulse;
  return math.max(0.0, loadPoints(totalImpulse - impulseSoFar));
}

// ---------------------------------------------------------------------------
// All-day heart rate.
// ---------------------------------------------------------------------------

class DayHeartRate {
  const DayHeartRate({required this.mean, required this.lowest30, required this.highest, required this.minutesRaised});

  /// Mean while awake (bpm).
  final double mean;

  /// Lowest 30-minute average while awake: your daytime resting rate.
  final double? lowest30;

  /// Highest heart rate held for 15 seconds.
  final int? highest;

  /// Minutes at or above 30 % of heart-rate reserve.
  final int minutesRaised;
}

DayHeartRate? dayHeartRate(List<Second> awake, {required double restingHr, required double hrMax}) {
  final hrs = [for (final s in awake) if (s.hr != null && s.hr! > 0) s];
  if (hrs.length < 600) return null;
  final mean = hrs.fold(0.0, (a, s) => a + s.hr!) / hrs.length;
  // Lowest 30-minute mean over windows with 80 % coverage.
  final byMin = <int, List<int>>{};
  for (final s in hrs) {
    byMin.putIfAbsent(s.ts ~/ 60, () => []).add(s.hr!);
  }
  final mins = byMin.keys.toList()..sort();
  double? low;
  for (var i = 0; i < mins.length; i++) {
    final end = mins[i] + 30;
    final vals = <int>[];
    for (var j = i; j < mins.length && mins[j] < end; j++) {
      vals.addAll(byMin[mins[j]]!);
    }
    if (vals.length < 30 * 60 * 0.8) continue;
    final m = vals.reduce((a, b) => a + b) / vals.length;
    if (low == null || m < low) low = m;
  }
  // Highest held 15 s: the max over windows of the window's minimum.
  int? high;
  for (var i = 0; i + 14 < hrs.length; i++) {
    if (hrs[i + 14].ts - hrs[i].ts > 16) continue;
    var m = 1000;
    for (var k = i; k <= i + 14; k++) {
      m = math.min(m, hrs[k].hr!);
    }
    if (high == null || m > high) high = m;
  }
  final raised = byMin.values.where((v) => v.reduce((a, b) => a + b) / v.length >= restingHr + 0.3 * (hrMax - restingHr)).length;
  return DayHeartRate(mean: mean, lowest30: low, highest: high, minutesRaised: raised);
}

// ---------------------------------------------------------------------------
// Highest heart rate seen, and recovery after an activity.
// ---------------------------------------------------------------------------

/// Seconds a heart rate must be held to count as a ceiling.
const int kCeilingHoldSeconds = 15;

/// Mean |‖gravity‖ − 1| over the hold (g) that counts as moving: above both
/// straps' resting floor (99th percentile asleep: WHOOP 4.0 0.038 g, WHOOP 5.0
/// 0.027 g, measured on our own nights; docs/metrics/prior-art/max-hr.md).
const double kCeilingMotionG = 0.05;

/// The highest heart rate held for [kCeilingHoldSeconds] in a row (gaps ≤ 2 s)
/// while the wrist was moving, in [seconds] (one activity). Held-but-still is
/// a stress response, fever or artefact, never a ceiling; a single spike never
/// counts. Null when nothing qualifies (the usual case). [deviceFamily] is
/// kept for callers; one gate fits both straps on our data.
int? activityHrCeiling(List<Second> seconds, {String deviceFamily = 'gen4'}) {
  final rows = [
    for (final s in seconds)
      if (s.hr != null && s.hr! > 0 && s.hr! < 240 && s.ax != null && s.ay != null && s.az != null)
        (ts: s.ts, hr: s.hr!, g: (math.sqrt(s.ax! * s.ax! + s.ay! * s.ay! + s.az! * s.az!) - 1).abs()),
  ];
  int? best;
  for (var i = 0; i + kCeilingHoldSeconds <= rows.length; i++) {
    var low = 1 << 30, g = 0.0;
    var ok = true;
    for (var k = i; k < i + kCeilingHoldSeconds; k++) {
      if (k > i && rows[k].ts - rows[k - 1].ts > 2) {
        ok = false;
        break;
      }
      low = math.min(low, rows[k].hr);
      g += rows[k].g;
    }
    if (!ok || g / kCeilingHoldSeconds < kCeilingMotionG) continue;
    if (best == null || low > best) best = low;
  }
  return best;
}

/// Cole et al. 1999's cut-off: a drop of 12 bpm or less in the first minute
/// after a symptom-limited test was abnormal (NEJM 341:1351).
const double kHrrAbnormalBpm = 12;

/// Recovery is shown only after bouts whose peak reached vigorous effort
/// (60 % of reserve, ACSM): Cole's setting was a maximal test, and the drop
/// after light activity is small by nature (audit §18).
const double kHrrMinPeakFraction = 0.60;

/// Heart-rate recovery (Cole et al. 1999, our implementation): the peak (the
/// highest 5-s mean in the 30 s before [end], unix s) minus the heart rate one
/// minute later (the median of readings 57–63 s after [end]). Null when either
/// window lacks readings, when heart rate did not come down (you kept moving),
/// or, given [restingHr] and [hrMax], when the peak was under vigorous effort.
({double peak, double drop})? heartRateRecovery(List<Second> seconds, int end, {double? restingHr, double? hrMax}) {
  final before = [for (final s in seconds) if (s.ts >= end - 30 && s.ts < end && s.hr != null && s.hr! > 0) s];
  final after = [for (final s in seconds) if (s.ts >= end + 57 && s.ts <= end + 63 && s.hr != null && s.hr! > 0) s.hr!.toDouble()];
  if (before.length < 15 || after.length < 4) return null;
  double? peak;
  for (var i = 0; i < before.length; i++) {
    final w = [for (final s in before) if (s.ts >= before[i].ts && s.ts < before[i].ts + 5) s.hr!];
    if (w.length < 3) continue;
    final m = w.reduce((a, b) => a + b) / w.length;
    if (peak == null || m > peak) peak = m;
  }
  if (peak == null) return null;
  if (restingHr != null && hrMax != null && peak < restingHr + kHrrMinPeakFraction * (hrMax - restingHr)) return null;
  final drop = peak - median(after);
  if (drop <= 0) return null;
  return (peak: peak, drop: drop);
}

// ---------------------------------------------------------------------------
// Illness early warning.
// ---------------------------------------------------------------------------

enum IllnessWatch { clear, watch, possible }

/// Nights in the trailing baseline of the resting-rate chart, and the fewest
/// it needs.
const int kCusumBaselineNights = 28, kCusumMinNights = 7;

/// CUSUM slack and decision limit in standard units: k = 0.5, h = 4, the
/// textbook pair for catching a sustained one-SD shift (Page 1954;
/// Montgomery, Introduction to Statistical Quality Control).
const double kCusumSlack = 0.5, kCusumLimit = 4;

/// Smallest spread (bpm) a night is standardised against: below it the
/// baseline's spread is measurement resolution, not physiology.
const double kCusumMinScaleBpm = 1.0;

/// One-sided upper CUSUM of nightly resting heart rate (Page 1954, our
/// implementation): each night is standardised against the median and
/// 1.4826 × MAD of up to [kCusumBaselineNights] earlier nights (from
/// [kCusumMinNights]); S = max(0, S + z − k), reset to 0 by a night at or
/// below the median; true while S > h ("up and staying up"). Missing nights
/// add nothing and keep S.
List<bool> restingRateRising(List<double?> rhr) {
  final out = <bool>[];
  var cusum = 0.0;
  for (var i = 0; i < rhr.length; i++) {
    final base = [for (var j = math.max(0, i - kCusumBaselineNights); j < i; j++) if (rhr[j] != null) rhr[j]!];
    final x = rhr[i];
    if (x == null || base.length < kCusumMinNights) {
      out.add(cusum > kCusumLimit);
      continue;
    }
    final med = median(base);
    final mad = median([for (final v in base) (v - med).abs()]);
    final scale = math.max(1.4826 * mad, kCusumMinScaleBpm);
    final z = (x - med) / scale;
    // A night at or below the baseline ends the episode: the rise did not
    // stay up (NightSignal's recovery rule, Alavi et al. 2022).
    cusum = z <= 0 ? 0 : math.max(0, cusum + z - kCusumSlack);
    out.add(cusum > kCusumLimit);
  }
  return out;
}

class IllnessNight {
  const IllnessNight(this.state, this.reasons);
  final IllnessWatch state;
  final List<String> reasons;
}

/// Per night (oldest first): resting heart rate tracked with a CUSUM chart
/// ([restingRateRising]: 28-night robust baseline, flags a sustained rise). A possible
/// illness needs that rise plus a second signal: HRV well below your normal
/// (z ≤ −1.5), breathing well above it (z ≥ 2) or skin temperature raised.
/// The rise alone, or two other signals together, is a watch. One other signal
/// alone is ordinary night-to-night noise. [dates] are 'YYYY-MM-DD'.
List<IllnessNight> illnessWatch(
  List<String> dates, {
  required List<double?> rhr,
  required List<double?> lnHrv,
  required List<double?> breathing,
  List<bool> skinTempRaised = const [],
}) {
  final rising = restingRateRising(rhr);
  double? z(List<double?> v, int i) {
    final w = [for (var j = math.max(0, i - 28); j < i; j++) if (v[j] != null) v[j]!];
    if (w.length < 7 || v[i] == null) return null;
    final m = w.reduce((a, b) => a + b) / w.length;
    final sd = math.sqrt(w.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / (w.length - 1));
    if (sd < 1e-9) return null;
    return (v[i]! - m) / sd;
  }

  return [
    for (var i = 0; i < dates.length; i++)
      () {
        final zh = z(lnHrv, i), zb = z(breathing, i);
        final others = [
          if (zh != null && zh <= -1.5) 'HRV well below your normal',
          if (zb != null && zb >= 2.0) 'breathing faster than your normal',
          if (i < skinTempRaised.length && skinTempRaised[i]) 'skin temperature raised',
        ];
        // The resting-rate trend leads; the others only confirm it. Without the
        // trend, two of them together are a watch; one alone is noise.
        if (rising[i] && others.isNotEmpty) {
          return IllnessNight(IllnessWatch.possible, ['resting heart rate up and staying up', ...others]);
        }
        if (rising[i]) return const IllnessNight(IllnessWatch.watch, ['resting heart rate up and staying up']);
        if (others.length >= 2) return IllnessNight(IllnessWatch.watch, others);
        return const IllnessNight(IllnessWatch.clear, []);
      }(),
  ];
}
