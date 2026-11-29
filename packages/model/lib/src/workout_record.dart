import 'local_time.dart';
import 'source.dart';

/// One workout or detected activity.
class WorkoutRecord {
  const WorkoutRecord({
    required this.source,
    required this.start,
    required this.end,
    required this.activityName,
    this.strain,
    this.energyKcal,
    this.maxHr,
    this.avgHr,
    this.hrZonePct = const [],
    this.gpsEnabled = false,
  });

  final DataSource source;
  final LocalTime start;
  final LocalTime end;

  /// The label as given by the source, e.g. "Jiu Jitsu" or "Activity".
  final String activityName;

  /// Strain on WHOOP's 0–21 scale.
  final double? strain;
  final double? energyKcal;
  final double? maxHr;
  final double? avgHr;

  /// Percent of time in heart-rate zones 1 to 5, in order.
  final List<double> hrZonePct;
  final bool gpsEnabled;

  Duration get duration => end.utc.difference(start.utc);
}
