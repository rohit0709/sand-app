/// A moment in time plus the UTC offset that was in effect where it happened.
///
/// Training data spans moves between time zones, so "what time of day was it
/// for me" (local) and "when exactly" (UTC) are both needed.
class LocalTime {
  const LocalTime(this.utc, this.offset);

  /// The exact instant, in UTC.
  final DateTime utc;

  /// Offset from UTC in effect at that moment, e.g. +05:30.
  final Duration offset;

  /// Wall-clock time where the user was. Returned as a UTC-flagged DateTime
  /// whose fields read as local wall-clock values.
  DateTime get wallClock => utc.add(offset);

  /// The local calendar day, as a date at midnight (UTC-flagged).
  DateTime get localDay {
    final w = wallClock;
    return DateTime.utc(w.year, w.month, w.day);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalTime && other.utc == utc && other.offset == offset;

  @override
  int get hashCode => Object.hash(utc, offset);

  @override
  String toString() => 'LocalTime($wallClock, offset: $offset)';
}
