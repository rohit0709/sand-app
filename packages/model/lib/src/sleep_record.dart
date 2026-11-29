import 'local_time.dart';
import 'source.dart';

/// One sleep period (main sleep or nap). Durations are in minutes.
class SleepRecord {
  const SleepRecord({
    required this.source,
    required this.onset,
    required this.wake,
    required this.isNap,
    this.performancePct,
    this.respiratoryRate,
    this.asleepMin,
    this.inBedMin,
    this.lightMin,
    this.deepMin,
    this.remMin,
    this.awakeMin,
    this.needMin,
    this.debtMin,
    this.efficiencyPct,
    this.consistencyPct,
  });

  final DataSource source;
  final LocalTime onset;
  final LocalTime wake;
  final bool isNap;

  final double? performancePct;

  /// Breaths per minute.
  final double? respiratoryRate;
  final double? asleepMin;
  final double? inBedMin;
  final double? lightMin;
  final double? deepMin;
  final double? remMin;
  final double? awakeMin;
  final double? needMin;
  final double? debtMin;
  final double? efficiencyPct;
  final double? consistencyPct;
}
