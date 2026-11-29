import 'dart:convert';

/// How long the strap's battery will last, from how fast it has actually
/// been dropping (not a spec sheet: the drain depends on how SAND uses the
/// strap, e.g. live heart rate streaming).
///
/// Readings while charging, and for 30 minutes after coming off the charger
/// (a freshly charged cell drops quickly at first), are left out. The rate is
/// a least-squares line through the last 8 hours of readings, and an estimate
/// is only given once they span at least 2 hours and 2 %. Until then, the
/// rate measured before the last charge is used, so the estimate does not go
/// back to learning after every charge.
class BatteryLife {
  BatteryLife([List<(int, double)>? points, this._rate]) : _points = points ?? [];

  final List<(int, double)> _points;

  /// The last measured drain, % per hour, kept across charges.
  double? _rate;
  int? _offChargerAt;

  static const _window = 8 * 3600;
  static const _settle = 30 * 60;
  static const _minSpan = 2 * 3600;
  static const _minDrop = 2.0;

  List<(int, double)> get points => List.unmodifiable(_points);

  /// A reading at unix time [t] (seconds).
  void add(int t, double pct, {required bool charging}) {
    if (charging) {
      _points.clear();
      _offChargerAt = null;
      return;
    }
    if (_points.isEmpty && _offChargerAt == null) _offChargerAt = t;
    if (_offChargerAt != null && t - _offChargerAt! < _settle) return;
    if (_points.isNotEmpty) {
      final (lt, lp) = _points.last;
      if (t <= lt) return;
      if (pct > lp + 1.5) {
        // A higher reading off the charger is noise or a missed charge: start over.
        _points.clear();
      } else if (t - lt < 120 && pct == lp) {
        // At most one reading every two minutes unless the value changed.
        return;
      }
    }
    _points.add((t, pct));
    _points.removeWhere((p) => t - p.$1 > _window);
  }

  /// Hours until empty at the recent rate (or the last measured one), from
  /// [pct] or the newest reading; null when no rate is known yet.
  double? hoursLeft({double? pct}) {
    final rate = drainPerHour();
    final now = pct ?? (_points.isEmpty ? null : _points.last.$2);
    if (rate == null || now == null) return null;
    return now / rate;
  }

  /// Drain in % per hour (positive): the recent one, else the last measured
  /// one; null when neither is known.
  double? drainPerHour() => _measured() ?? _rate;

  double? _measured() {
    if (_points.length < 3) return null;
    final first = _points.first, last = _points.last;
    if (last.$1 - first.$1 < _minSpan || first.$2 - last.$2 < _minDrop) return null;
    final perHour = -_slopePerHour();
    if (perHour <= 0.05) return null;
    return _rate = perHour;
  }

  double _slopePerHour() {
    final n = _points.length;
    final t0 = _points.first.$1;
    var sx = 0.0, sy = 0.0, sxx = 0.0, sxy = 0.0;
    for (final (t, p) in _points) {
      final x = (t - t0) / 3600;
      sx += x;
      sy += p;
      sxx += x * x;
      sxy += x * p;
    }
    final d = n * sxx - sx * sx;
    return d == 0 ? 0 : (n * sxy - sx * sy) / d;
  }

  String toJson() {
    _measured();
    return jsonEncode({'points': [for (final (t, p) in _points) [t, p]], 'rate': _rate});
  }

  static BatteryLife fromJson(String? s) {
    if (s == null) return BatteryLife();
    try {
      final j = jsonDecode(s);
      // Before 2026-10-31 only the points were kept, as a bare list.
      final list = (j is List ? j : j['points']) as List;
      final rate = j is Map ? (j['rate'] as num?)?.toDouble() : null;
      return BatteryLife([for (final e in list) ((e as List)[0] as int, (e[1] as num).toDouble())], rate);
    } catch (_) {
      return BatteryLife();
    }
  }
}

/// "2 days 4 h", "9 h", "40 min".
String batteryLeftText(double hours) {
  if (hours >= 36) {
    final d = hours ~/ 24, h = (hours - d * 24).round();
    return h == 0 ? '$d days' : '$d days $h h';
  }
  if (hours >= 1) return '${hours.round()} h';
  return '${(hours * 60).round()} min';
}
