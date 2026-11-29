import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

/// A straight run north at [speed] m/s for [seconds], one fix a second.
List<TrackPoint> _run(double speed, int seconds, {int t0 = 0, double lat0 = 12.97, double alt = 900}) => [
      for (var s = 0; s <= seconds; s++)
        TrackPoint(t: t0 + s * 1000, lat: lat0 + speed * s / 111195, lon: 77.59, alt: alt, accuracy: 5),
    ];

void main() {
  test('distance, moving time and pace of a steady 5 km', () {
    final t = cleanTrack(_run(3.333, 1500)); // 5:00 /km for 25 min
    expect(t.distance, closeTo(5000, 25));
    expect(t.pace, closeTo(300, 3));
    final s = splits(t);
    expect(s.length, 5);
    expect(s.first.pace, closeTo(300, 3));
  });

  test('auto-pause: standing at a light does not count', () {
    final a = _run(3.333, 300);
    final stop = [for (var s = 1; s <= 60; s++) TrackPoint(t: a.last.t + s * 1000, lat: a.last.lat, lon: a.last.lon, accuracy: 5)];
    final b = _run(3.333, 300, t0: stop.last.t + 1000, lat0: a.last.lat);
    final t = cleanTrack([...a, ...stop, ...b]);
    expect(t.movingSeconds, closeTo(600, 15));
    expect(t.elapsedSeconds, closeTo(661, 2));
  });

  test('GPS jumps and poor fixes are dropped', () {
    final pts = _run(3, 100);
    pts.insert(50, TrackPoint(t: pts[49].t + 500, lat: pts[49].lat + 0.01, lon: 77.59, accuracy: 5)); // 1 km jump
    pts.insert(20, TrackPoint(t: pts[19].t + 500, lat: pts[19].lat, lon: 77.6, accuracy: 80));
    final t = cleanTrack(pts);
    expect(t.distance, closeTo(300, 10));
  });

  test('best efforts find the fastest stretch', () {
    final slow = _run(2.5, 800); // 2 km slow
    final fast = _run(4.0, 300, t0: slow.last.t + 1000, lat0: slow.last.lat); // 1.2 km fast
    final t = cleanTrack([...slow, ...fast]);
    final b = bestEfforts(t);
    expect(b[1000], closeTo(250, 5)); // 4:10 /km
    expect(b.containsKey(5000), isFalse);
  });

  test('elevation gain ignores GPS noise, counts a real climb', () {
    final rnd = math.Random(2);
    final flat = [for (final p in _run(3, 600)) TrackPoint(t: p.t, lat: p.lat, lon: p.lon, alt: 900 + rnd.nextDouble() * 2, accuracy: 5)];
    expect(elevationGain(flat), lessThan(3));
    final hill = [for (final (i, p) in _run(3, 600).indexed) TrackPoint(t: p.t, lat: p.lat, lon: p.lon, alt: 900 + i * 0.05, accuracy: 5)];
    expect(elevationGain(hill), closeTo(30, 2));
  });

  test('decoupling: steady effort, rising heart rate', () {
    final t = cleanTrack(_run(3, 2400));
    final t0 = t.points.first.t;
    final d = decoupling(t, (ms) => 140 + (ms - t0) / 1000 / 2400 * 14); // HR drifts 140 → 154
    expect(d, greaterThan(3));
    expect(decoupling(t, (_) => 145), closeTo(0, 0.5));
  });

  test('GPX has every point', () {
    final g = toGpx(_run(3, 10), name: 'Morning run');
    expect('<trkpt'.allMatches(g).length, 11);
    expect(g, contains('<name>Morning run</name>'));
  });
}
