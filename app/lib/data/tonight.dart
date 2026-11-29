import 'dart:math' as math;

import 'package:metrics/metrics.dart'
    show Forecast, SleepNeed, debtWeek, kMaxNeedSeconds, kMaxRepaySeconds, kMinFreeNights, kSleepPointsPerHour;

import 'clock.dart';
import 'nightly.dart';
import 'tank.dart';

/// Your usual wake time: median of recent nights.
DateTime? usualWake(List<StoredNight> nights) {
  if (nights.isEmpty) return null;
  final mins = [for (final n in nights) () {
    final w = DateTime.fromMillisecondsSinceEpoch(n.wake * 1000);
    return w.hour * 60 + w.minute;
  }()]..sort();
  // A true median: the mean of the middle two for an even count.
  final m = mins.length.isOdd
      ? mins[mins.length ~/ 2]
      : ((mins[mins.length ~/ 2 - 1] + mins[mins.length ~/ 2]) / 2).round();
  // The next time your usual wake comes round: tomorrow in the evening,
  // later today if it is already past midnight, unless you already woke
  // today (an early morning is not still last night).
  final now = appNow();
  final today = DateTime(now.year, now.month, now.day, m ~/ 60, m % 60);
  final last = DateTime.fromMillisecondsSinceEpoch(nights.last.wake * 1000);
  final wokeToday = last.year == now.year && last.month == now.month && last.day == now.day && !last.isAfter(now);
  return today.isAfter(now) && !wokeToday ? today : today.add(const Duration(days: 1));
}

/// The need used until yours is learned: 8 h, the middle of the 7–9 h the
/// AASM and Sleep Research Society recommend for adults (Watson et al. 2015).
const double kDefaultNeedSeconds = 8 * 3600;

/// Tonight, worked out once and used everywhere a bedtime appears (the
/// Sleep tab's Tonight card, Sleep need, and Today). Spec:
/// docs/metrics/21-sleep-details.md, "Tonight".
///
/// Need = your usual need (75th percentile of free nights)
///      + a seventh of the last 7 nights' debt (repaid over a week)
///      + extra for today's Load (the Reserve model's extra sleep, which
///        brings tomorrow back to your usual morning)
///      − today's naps, which can pay back the extras but never the usual
///        need itself;
///      at most 10 h in all, and at most 1 h of debt repaid in one night.
/// Asleep by = usual wake − need ÷ your usual efficiency (time awake in the
/// night); in bed by = asleep by − your usual time to fall asleep; wind down
/// 30 minutes before that. In bed by is never in the past or within the next
/// hour: when the plan's time is that close, [late] is true and the screens
/// say "Sleep as soon as you can" instead of a clock time.
class TonightPlan {
  TonightPlan({
    required this.usualNeed,
    required this.learned,
    required this.repay,
    required this.training,
    required this.napCredit,
    required this.wake,
    required this.efficiency,
    required this.fallAsleep,
    required this.debt,
    required this.tomorrow,
    required this.freeNights,
    this.earliest,
  });

  factory TonightPlan.of(SleepPicture pic, {TankToday? tank}) => TonightPlan.from(
        recent: pic.recent,
        need: pic.need,
        extraSleepHours: tank?.extraSleepHours ?? 0,
        naps: tank?.naps ?? const [],
        tomorrowForecast: tank?.tomorrow,
        usualMorning: tank?.usual,
      );

  /// The same plan from its inputs, for the Reserve projection, which runs
  /// before the sleep picture exists. [recent]: the last 30 nights.
  factory TonightPlan.from({
    required List<StoredNight> recent,
    required SleepNeed need,
    double extraSleepHours = 0,
    List<(int, int)> naps = const [],
    Forecast? tomorrowForecast,
    double? usualMorning,
    DateTime? now,
  }) {
    final base = need.baselineNeedSeconds;
    final tonight = need.tonightNeedSeconds;
    // Debt against your own need, or against the default until it is learned
    // (net shortfall over the last 7 calendar days, as in spec 21), repaid
    // over a week.
    final week = debtWeek([for (final n in recent) n.summary]);
    final debt = base != null
        ? (need.debtSeconds ?? 0)
        : math.max(0.0, week.fold<double>(0, (s, n) => s + kDefaultNeedSeconds - n.asleepSeconds));
    final repay = base != null
        ? (tonight == null ? 0.0 : math.max(0.0, tonight - base))
        : math.min(debt / 7, kMaxRepaySeconds);
    // Until your own need is learned (kMinFreeNights free nights), 8 h: the
    // middle of the 7–9 h adults need (AASM/SRS consensus, Watson et al. 2015).
    final training = extraSleepHours * 3600;
    final napped = naps.fold<int>(0, (s, n) => s + (n.$2 - n.$1));
    final credit = math.min(napped.toDouble(), repay + training);
    final eff = recent.isEmpty
        ? 0.9
        : (recent.map((n) => n.efficiency).reduce((a, b) => a + b) / recent.length).clamp(0.75, 1.0).toDouble();
    // Time to fall asleep: lying still before sleep, median of recent nights.
    final still = [for (final n in recent) if (n.stillBefore != null) n.stillBefore!]..sort();
    final fall = still.isEmpty ? 15 * 60 : still[still.length ~/ 2].clamp(5 * 60, 45 * 60);
    // Following the plan (sleeping the Load extra) brings tomorrow up by the
    // Reserve model's points per hour of sleep, as far as your usual.
    final t = tomorrowForecast;
    final tomorrow = t == null
        ? null
        : math.min(math.max(t.expected, usualMorning ?? t.expected), t.expected + training / 3600 * kSleepPointsPerHour);
    return TonightPlan(
      usualNeed: base ?? kDefaultNeedSeconds,
      learned: base != null,
      repay: repay,
      training: training,
      napCredit: credit,
      wake: usualWake(recent),
      efficiency: eff,
      fallAsleep: fall.toDouble(),
      debt: debt,
      tomorrow: tomorrow,
      freeNights: need.fromFreeNights,
      earliest: (now ?? appNow()).add(const Duration(hours: 1)),
    );
  }

  /// Seconds: your own usual need, or [kDefaultNeedSeconds] until it is
  /// learned.
  final double usualNeed;

  /// Whether [usualNeed] is your own ([kMinFreeNights] free nights) rather
  /// than the default.
  final bool learned;
  final double repay;
  final double training;
  final double napCredit;
  final DateTime? wake;
  final double efficiency;

  /// Seconds lying still before sleep, usually.
  final double fallAsleep;

  /// Net shortfall over the last 7 nights, seconds.
  final double debt;

  /// Tomorrow's expected morning level if you follow the plan.
  final double? tomorrow;
  final int freeNights;

  /// The earliest in-bed time worth showing: an hour after the plan was made.
  /// Null for a plan built by hand (tests), which is never moved.
  final DateTime? earliest;

  /// Free nights still needed before your own need replaces the default.
  int get freeNightsToGo => math.max(0, kMinFreeNights - freeNights);

  /// Sleep to get tonight, seconds, never over [kMaxNeedSeconds].
  double get need => math.min(usualNeed + repay + training - napCredit, kMaxNeedSeconds);

  /// In bed by as planned, before it is kept out of the past.
  DateTime? get _planned => wake
      ?.subtract(Duration(seconds: (need / efficiency).round()))
      .subtract(Duration(seconds: fallAsleep.round()));

  /// The planned in-bed time is past or within the hour: show "Sleep as soon
  /// as you can" with [need], not a clock time.
  bool get late {
    final p = _planned, e = earliest;
    return p != null && e != null && p.isBefore(e);
  }

  DateTime? get inBedBy => late ? earliest : _planned;

  /// When to be asleep: usual wake less the need and the time you are
  /// usually awake in the night; when [late], your usual time to fall asleep
  /// after [inBedBy].
  DateTime? get asleepBy => inBedBy?.add(Duration(seconds: fallAsleep.round()));

  DateTime? get windDown => inBedBy?.subtract(const Duration(minutes: 30));

  /// From four hours before bedtime until about 4 am.
  bool eveningNow(DateTime now) {
    final b = inBedBy;
    if (b == null) return now.hour >= 19 || now.hour < 4;
    final start = b.subtract(const Duration(hours: 4));
    final today = DateTime(now.year, now.month, now.day, start.hour, start.minute);
    return now.isAfter(today) || now.hour < 4;
  }
}
