/// Sleep-aware quiet hours (spec §4.1, principle 4): from tonight's in-bed
/// time to the usual wake; 22:30 to 07:00 until they are learned.
class QuietHours {
  QuietHours({DateTime? inBedBy, DateTime? usualWake, required DateTime now})
      : _bed = inBedBy,
        _wake = usualWake,
        _now = now;

  final DateTime? _bed;
  final DateTime? _wake;
  final DateTime _now;

  static const _defaultBed = (22, 30), _defaultWake = (7, 0);

  /// The quiet stretch that contains [t], or null when [t] is outside quiet
  /// hours. Uses tonight's plan for the night it belongs to, the defaults
  /// otherwise.
  (DateTime, DateTime)? around(DateTime t) {
    for (final w in _windows()) {
      if (!t.isBefore(w.$1) && t.isBefore(w.$2)) return w;
    }
    return null;
  }

  bool contains(DateTime t) => around(t) != null;

  /// [t] itself when outside quiet hours, else the end of them (the wake).
  DateTime release(DateTime t) => around(t)?.$2 ?? t;

  /// Last night's, tonight's and tomorrow night's windows. Tonight's plan
  /// (its in-bed time and wake) applies to the night it names.
  List<(DateTime, DateTime)> _windows() {
    final out = <(DateTime, DateTime)>[];
    final bed = _bed, wake = _wake;
    final planned = bed != null && wake != null && wake.isAfter(bed) && wake.difference(bed).inHours < 16 ? (bed, wake) : null;
    for (final d in [-1, 0, 1]) {
      final day = DateTime(_now.year, _now.month, _now.day + d);
      final b = DateTime(day.year, day.month, day.day, _defaultBed.$1, _defaultBed.$2);
      var w = DateTime(day.year, day.month, day.day + 1, _defaultWake.$1, _defaultWake.$2);
      if (wake != null) w = DateTime(day.year, day.month, day.day + 1, wake.hour, wake.minute);
      final def = (bed == null ? b : DateTime(day.year, day.month, day.day, bed.hour, bed.minute), w);
      // The night tonight's plan is about replaces its default.
      if (planned != null && (planned.$1.isBefore(def.$2) && planned.$2.isAfter(def.$1))) {
        out.add(planned);
      } else {
        out.add(def);
      }
    }
    return out;
  }
}
