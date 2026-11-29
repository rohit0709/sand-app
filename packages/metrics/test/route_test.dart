import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

/// [n] points due north from [lat0], [step] metres apart.
List<LatLon> _north(int n, {double lat0 = 12.97, double step = 100}) =>
    [for (var i = 0; i < n; i++) (lat: lat0 + i * step / 111195, lon: 77.59)];

void main() {
  test('route length', () {
    expect(routeLength(_north(11)), closeTo(1000, 2));
    expect(routeLength(const []), 0);
  });

  test('simplify drops points on a straight line and keeps corners', () {
    final line = _north(21, step: 50);
    expect(simplifyRoute(line).length, 2);
    final corner = [...line, (lat: line.last.lat, lon: 77.60)];
    expect(simplifyRoute(corner).length, 3);
  });

  test('following: progress, distance left and the off-route warning', () {
    final f = RouteFollower(_north(11)); // 1 km north
    var fix = f.update(12.97 + 300 / 111195, 77.59);
    expect(fix.along, closeTo(300, 2));
    expect(fix.remaining, closeTo(700, 3));
    expect(fix.offRoute, isFalse);

    // 60 m east of the route: warned on the third fix, once.
    final east = 77.59 + 60 / (111195 * 0.974);
    final events = [for (var i = 0; i < 4; i++) f.update(12.97 + 310 / 111195, east).event];
    expect(events, [RouteEvent.none, RouteEvent.none, RouteEvent.wentOff, RouteEvent.none]);
    expect(f.update(12.97 + 320 / 111195, east).offRoute, isTrue);

    // Back on the street.
    fix = f.update(12.97 + 330 / 111195, 77.59);
    expect(fix.event, RouteEvent.backOn);
    expect(fix.along, closeTo(330, 2));
  });

  test('an out-and-back is followed out, then back', () {
    final out = _north(6); // 500 m
    final f = RouteFollower([...out, ...out.reversed.skip(1)]); // 1 km
    for (var m = 0; m <= 500; m += 50) {
      f.update(12.97 + m / 111195, 77.59);
    }
    // Same spot as 200 m out, but on the way back: 800 m along.
    var fix = f.update(12.97 + 450 / 111195, 77.59);
    fix = f.update(12.97 + 300 / 111195, 77.59);
    fix = f.update(12.97 + 200 / 111195, 77.59);
    expect(fix.along, closeTo(800, 3));
    expect(fix.remaining, closeTo(200, 3));
  });

  test('GPX import reads tracks, routes and names, in either attribute order', () {
    const trk = '''<?xml version="1.0"?>
<gpx version="1.1" creator="x"><metadata><name>Lake &amp; hills</name></metadata>
<trk><trkseg>
<trkpt lat="12.97" lon="77.59"><ele>900</ele></trkpt>
<trkpt lon='77.60' lat='12.98'/>
<trkpt lat="bad" lon="77.6"/>
</trkseg></trk></gpx>''';
    final g = parseGpx(trk);
    expect(g.name, 'Lake & hills');
    expect(g.points, [(lat: 12.97, lon: 77.59), (lat: 12.98, lon: 77.60)]);

    const rte = '<gpx><rte><name><![CDATA[Sunday]]></name><rtept lat="1" lon="2"/><rtept lat="1.01" lon="2"/></rte></gpx>';
    final r = parseGpx(rte);
    expect(r.name, 'Sunday');
    expect(r.points.length, 2);
    expect(parseGpx('<gpx></gpx>').points, isEmpty);
  });

  test("SAND's own GPX export reads back", () {
    final pts = [for (var i = 0; i < 5; i++) TrackPoint(t: i * 1000, lat: 12.97 + i * 0.0001, lon: 77.59, alt: 900)];
    final g = parseGpx(toGpx(pts, name: 'Morning run'));
    expect(g.name, 'Morning run');
    expect(g.points.length, 5);
    expect(g.points.last.lat, closeTo(12.9704, 1e-7));
  });
}
