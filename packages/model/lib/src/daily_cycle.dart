import 'local_time.dart';
import 'source.dart';

/// One physiological day: from falling asleep to falling asleep again.
///
/// Recovery describes the morning that opens the cycle; strain accumulates
/// over the waking part of it.
class DailyCycle {
  const DailyCycle({
    required this.source,
    required this.day,
    required this.start,
    this.end,
    this.recoveryPct,
    this.restingHr,
    this.hrvMs,
    this.skinTempC,
    this.spo2Pct,
    this.dayStrain,
    this.energyKcal,
    this.maxHr,
    this.avgHr,
  });

  final DataSource source;

  /// The local calendar day this cycle's morning belongs to.
  final DateTime day;

  final LocalTime start;
  final LocalTime? end;

  /// Recovery score, 0–100.
  final double? recoveryPct;

  /// Resting heart rate, beats per minute.
  final double? restingHr;

  /// Heart rate variability (RMSSD), milliseconds.
  final double? hrvMs;

  final double? skinTempC;
  final double? spo2Pct;

  /// Day strain on WHOOP's 0–21 scale.
  final double? dayStrain;

  final double? energyKcal;
  final double? maxHr;
  final double? avgHr;
}
