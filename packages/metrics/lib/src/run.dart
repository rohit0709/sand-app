import 'dart:math' as math;

// Runs, walks and rides from phone GPS. Spec: docs/metrics/71-running.md.

class TrackPoint {
  const TrackPoint({required this.t, required this.lat, required this.lon, this.alt, this.accuracy = 10});

  /// Unix milliseconds.
  final int t;
  final double lat;
  final double lon;
  final double? alt;

  /// Horizontal accuracy (m).
  final double accuracy;

  List<num> toList() => [t, lat, lon, alt ?? double.nan, accuracy];
  static TrackPoint fromList(List<dynamic> v) => TrackPoint(
        t: (v[0] as num).toInt(),
        lat: (v[1] as num).toDouble(),
        lon: (v[2] as num).toDouble(),
        alt: (v[3] as num).isNaN ? null : (v[3] as num).toDouble(),
        accuracy: (v[4] as num).toDouble(),
      );
}

double haversine(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  final a = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// Fixes worse than this (m) are dropped; moves shorter than half the fix's
/// accuracy are treated as GPS jitter, not distance.
const double kMaxAccuracy = 25;

/// Below this speed (m/s) for [kPauseSeconds], the clock pauses (auto-pause).
const double kPauseSpeed = 0.5;
const int kPauseSeconds = 10;

/// A cleaned track: per kept point, cumulative distance (m) and moving time (s).
class Track {
  Track(this.points, this.dist, this.moving);
  final List<TrackPoint> points;
  final List<double> dist;
  final List<double> moving;

  double get distance => dist.isEmpty ? 0 : dist.last;
  double get movingSeconds => moving.isEmpty ? 0 : moving.last;
  double get elapsedSeconds => points.length < 2 ? 0 : (points.last.t - points.first.t) / 1000;

  /// Seconds per km over moving time, or null.
  double? get pace => distance < 50 ? null : movingSeconds / (distance / 1000);
}

Track cleanTrack(List<TrackPoint> raw) {
  final pts = <TrackPoint>[];
  final dist = <double>[];
  final mov = <double>[];
  var slowSince = -1;
  for (final p in raw) {
    if (p.accuracy > kMaxAccuracy) continue;
    if (pts.isEmpty) {
      pts.add(p);
      dist.add(0);
      mov.add(0);
      continue;
    }
    final last = pts.last;
    final d = haversine(last.lat, last.lon, p.lat, p.lon);
    final dt = (p.t - last.t) / 1000;
    if (dt <= 0) continue;
    if (d < math.max(2.0, p.accuracy / 2) && dt < 30) {
      // Jitter: keep time moving forward only if not paused.
      continue;
    }
    final speed = d / dt;
    if (speed > 12) continue; // faster than a sprinter or a bike downhill: a GPS jump
    var moving = true;
    if (speed < kPauseSpeed) {
      if (slowSince < 0) slowSince = last.t;
      if (p.t - slowSince >= kPauseSeconds * 1000) moving = false;
    } else {
      slowSince = -1;
    }
    pts.add(p);
    dist.add(dist.last + (moving ? d : 0));
    mov.add(mov.last + (moving ? math.min(dt, 30) : 0));
  }
  return Track(pts, dist, mov);
}

class Split {
  const Split(this.km, this.seconds, this.meters);
  final int km;

  /// Moving seconds for this split; [meters] is 1000 except the last.
  final double seconds;
  final double meters;
  double get pace => seconds / (meters / 1000);
}

/// Per-kilometre splits by moving time (the last may be partial).
List<Split> splits(Track t) {
  final out = <Split>[];
  if (t.points.length < 2) return out;
  var km = 1;
  var startTime = 0.0;
  for (var i = 1; i < t.points.length; i++) {
    while (t.dist[i] >= km * 1000) {
      // Interpolate the moment the km mark was passed.
      final d0 = t.dist[i - 1], d1 = t.dist[i];
      final f = d1 == d0 ? 1.0 : (km * 1000 - d0) / (d1 - d0);
      final at = t.moving[i - 1] + f * (t.moving[i] - t.moving[i - 1]);
      out.add(Split(km, at - startTime, 1000));
      startTime = at;
      km++;
    }
  }
  final rest = t.distance - (km - 1) * 1000;
  if (rest >= 100) out.add(Split(km, t.movingSeconds - startTime, rest));
  return out;
}

/// Standard best-effort distances (m).
final kBestEffortDistances = <double, String>{
  400.0: '400 m',
  1000.0: '1 km',
  1609.344: '1 mile',
  5000.0: '5 km',
  10000.0: '10 km',
  21097.5: 'Half marathon',
};

/// The fastest moving time over each standard distance within the track
/// (two pointers over cumulative distance; Strava's "best efforts").
Map<double, double> bestEfforts(Track t) {
  final out = <double, double>{};
  for (final target in kBestEffortDistances.keys) {
    if (t.distance < target) continue;
    var best = double.infinity;
    var j = 0;
    for (var i = 0; i < t.points.length; i++) {
      while (j < t.points.length && t.dist[j] - t.dist[i] < target) {
        j++;
      }
      if (j >= t.points.length) break;
      // Scale the overshoot back to exactly the target distance.
      final span = t.dist[j] - t.dist[i];
      final time = (t.moving[j] - t.moving[i]) * target / span;
      if (time < best) best = time;
    }
    if (best.isFinite) out[target] = best;
  }
  return out;
}

/// Climb (m) from GPS altitude: a 5-point median, then counted only once it
/// has risen 3 m from the last low (hysteresis), as GPS altitude is noisy.
/// An approximation; the iPhone's barometer would be better.
double elevationGain(List<TrackPoint> pts) {
  final alts = [for (final p in pts) if (p.alt != null) p.alt!];
  if (alts.length < 5) return 0;
  final med = <double>[];
  for (var i = 0; i < alts.length; i++) {
    final w = alts.sublist(math.max(0, i - 2), math.min(alts.length, i + 3))..sort();
    med.add(w[w.length ~/ 2]);
  }
  var gain = 0.0, low = med.first, high = med.first;
  var climbing = false;
  for (final a in med) {
    if (!climbing) {
      if (a < low) low = a;
      if (a - low >= 3) {
        climbing = true;
        high = a;
      }
    } else {
      if (a > high) high = a;
      if (high - a >= 3) {
        gain += high - low;
        climbing = false;
        low = a;
      }
    }
  }
  if (climbing) gain += high - low;
  return gain;
}

/// Aerobic decoupling (Friel's Pa:HR): how much the speed-to-heart-rate ratio
/// fell from the first half to the second, %. Under 5 % on a steady run is
/// a sign of aerobic endurance. [hrAt] gives heart rate at a unix ms time.
double? decoupling(Track t, double? Function(int tMs) hrAt) {
  if (t.points.length < 20 || t.movingSeconds < 1200) return null;
  final half = t.distance / 2;
  double? ef(bool first) {
    var d = 0.0, s = 0.0, hrSum = 0.0, n = 0;
    for (var i = 1; i < t.points.length; i++) {
      final inFirst = t.dist[i] <= half;
      if (inFirst != first) continue;
      d += t.dist[i] - t.dist[i - 1];
      s += t.moving[i] - t.moving[i - 1];
      final h = hrAt(t.points[i].t);
      if (h != null) {
        hrSum += h;
        n++;
      }
    }
    if (s <= 0 || n < 10) return null;
    return (d / s) / (hrSum / n);
  }

  final a = ef(true), b = ef(false);
  if (a == null || b == null) return null;
  return (a - b) / a * 100;
}

String formatPace(double? secPerKm) {
  if (secPerKm == null || !secPerKm.isFinite) return '–';
  final s = secPerKm.round();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

String formatDuration(double seconds) {
  final s = seconds.round();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, x = s % 60;
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:${x.toString().padLeft(2, '0')}' : '$m:${x.toString().padLeft(2, '0')}';
}

/// GPX 1.1 for the track (for Strava or any app that imports GPX).
String toGpx(List<TrackPoint> pts, {required String name, String type = 'running'}) {
  final b = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<gpx version="1.1" creator="SAND" xmlns="http://www.topografix.com/GPX/1/1">')
    ..writeln('<trk><name>${name.replaceAll('&', '&amp;').replaceAll('<', '&lt;')}</name><type>$type</type><trkseg>');
  for (final p in pts) {
    final time = DateTime.fromMillisecondsSinceEpoch(p.t, isUtc: true).toIso8601String();
    b.write('<trkpt lat="${p.lat.toStringAsFixed(7)}" lon="${p.lon.toStringAsFixed(7)}">');
    if (p.alt != null) b.write('<ele>${p.alt!.toStringAsFixed(1)}</ele>');
    b.writeln('<time>$time</time></trkpt>');
  }
  b.writeln('</trkseg></trk></gpx>');
  return b.toString();
}
