import 'dart:math' as math;

import 'run.dart';

// Planned routes: their length, following one on the move, and GPX import.
// Spec: docs/metrics/71-running.md.

typedef LatLon = ({double lat, double lon});

/// Length (m) along [pts].
double routeLength(List<LatLon> pts) {
  var d = 0.0;
  for (var i = 1; i < pts.length; i++) {
    d += haversine(pts[i - 1].lat, pts[i - 1].lon, pts[i].lat, pts[i].lon);
  }
  return d;
}

/// Metres east and north of [o]: a flat projection, good to well under 1 %
/// across the few kilometres one segment spans.
(double, double) _xy(LatLon o, LatLon p) {
  const m = 111195.0; // metres per degree of latitude
  return ((p.lon - o.lon) * m * math.cos(o.lat * math.pi / 180), (p.lat - o.lat) * m);
}

/// [pts] with points closer than [tolerance] metres to the line through
/// their neighbours removed (Douglas–Peucker). Keeps the first and last.
List<LatLon> simplifyRoute(List<LatLon> pts, {double tolerance = 5}) {
  if (pts.length < 3) return List.of(pts);
  final keep = List<bool>.filled(pts.length, false)
    ..[0] = true
    ..[pts.length - 1] = true;
  final stack = <(int, int)>[(0, pts.length - 1)];
  while (stack.isNotEmpty) {
    final (a, b) = stack.removeLast();
    if (b - a < 2) continue;
    final (bx, by) = _xy(pts[a], pts[b]);
    final len2 = bx * bx + by * by;
    var worst = -1.0, at = -1;
    for (var i = a + 1; i < b; i++) {
      final (px, py) = _xy(pts[a], pts[i]);
      final t = len2 == 0 ? 0.0 : ((px * bx + py * by) / len2).clamp(0.0, 1.0);
      final dx = px - t * bx, dy = py - t * by;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d > worst) (worst, at) = (d, i);
    }
    if (worst > tolerance) {
      keep[at] = true;
      stack
        ..add((a, at))
        ..add((at, b));
    }
  }
  return [for (var i = 0; i < pts.length; i++) if (keep[i]) pts[i]];
}

/// Where a fix sits against the route.
class RouteFix {
  const RouteFix({required this.along, required this.remaining, required this.offBy, required this.offRoute, required this.event});

  /// Progress along the route (m).
  final double along;

  /// Left to the end of the route (m).
  final double remaining;

  /// Distance from the route now (m).
  final double offBy;

  /// Off the route, after the hysteresis below.
  final bool offRoute;

  /// Set on the fix that changed [offRoute].
  final RouteEvent event;
}

enum RouteEvent { none, wentOff, backOn }

/// Off the route when more than this far from it (m) for [kOffFixes] fixes in
/// a row; back on once within [kBackOnMeters].
const double kOffRouteMeters = 40;
const int kOffFixes = 3;
const double kBackOnMeters = 25;

/// Follows a planned route fix by fix: progress, distance left, and whether
/// you have left it. Progress only searches near where you were, so a loop or
/// an out-and-back that passes the same street twice is not confused.
class RouteFollower {
  RouteFollower(this.route) : _cum = _cumulative(route);

  final List<LatLon> route;
  final List<double> _cum;
  double _along = 0;
  bool _off = false;
  int _farFixes = 0;
  bool _started = false;

  double get length => _cum.isEmpty ? 0 : _cum.last;

  static List<double> _cumulative(List<LatLon> r) {
    final c = <double>[0];
    for (var i = 1; i < r.length; i++) {
      c.add(c.last + haversine(r[i - 1].lat, r[i - 1].lon, r[i].lat, r[i].lon));
    }
    return c;
  }

  /// The nearest point on the route to [p], favouring progress close to
  /// [near] metres along it: (distance off, metres along).
  (double, double) _nearest(LatLon p, double? near) {
    var best = double.infinity, bestOff = double.infinity, bestAlong = 0.0;
    for (var i = 1; i < route.length; i++) {
      final a = route[i - 1];
      final (bx, by) = _xy(a, route[i]);
      final (px, py) = _xy(a, p);
      final len2 = bx * bx + by * by;
      final t = len2 == 0 ? 0.0 : ((px * bx + py * by) / len2).clamp(0.0, 1.0);
      final dx = px - t * bx, dy = py - t * by;
      final off = math.sqrt(dx * dx + dy * dy);
      final along = _cum[i - 1] + t * (_cum[i] - _cum[i - 1]);
      // Going back more than 30 m, or jumping more than 300 m ahead, costs
      // half a metre per metre: the same street later in the route loses.
      var score = off;
      if (near != null) {
        if (along < near - 30) score += (near - 30 - along) * 0.5;
        if (along > near + 300) score += (along - near - 300) * 0.5;
      }
      if (score < best) (best, bestOff, bestAlong) = (score, off, along);
    }
    return (bestOff, bestAlong);
  }

  RouteFix update(double lat, double lon) {
    if (route.length < 2) {
      return const RouteFix(along: 0, remaining: 0, offBy: 0, offRoute: false, event: RouteEvent.none);
    }
    final (off, along) = _nearest((lat: lat, lon: lon), _started ? _along : null);
    _started = true;
    var event = RouteEvent.none;
    if (off <= kOffRouteMeters) {
      _farFixes = 0;
      // Progress follows you while on the route; backtracking a little is fine.
      _along = along;
    } else {
      _farFixes++;
    }
    if (!_off && _farFixes >= kOffFixes) {
      _off = true;
      event = RouteEvent.wentOff;
    } else if (_off && off <= kBackOnMeters) {
      _off = false;
      event = RouteEvent.backOn;
    }
    return RouteFix(along: _along, remaining: math.max(0, length - _along), offBy: off, offRoute: _off, event: event);
  }
}

/// A route read from GPX: its name, if any, and its points. Track points are
/// used first, then route points, then waypoints.
({String? name, List<LatLon> points}) parseGpx(String xml) {
  final attr = RegExp(r'''\b(lat|lon)\s*=\s*["']\s*([-+0-9.eE]+)\s*["']''');
  List<LatLon> pointsOf(String tag) {
    final out = <LatLon>[];
    for (final m in RegExp('<$tag\\b([^>]*)>').allMatches(xml)) {
      double? lat, lon;
      for (final a in attr.allMatches(m.group(1)!)) {
        final v = double.tryParse(a.group(2)!);
        if (a.group(1) == 'lat') {
          lat = v;
        } else {
          lon = v;
        }
      }
      if (lat != null && lon != null && lat.abs() <= 90 && lon.abs() <= 180) out.add((lat: lat, lon: lon));
    }
    return out;
  }

  var pts = pointsOf('trkpt');
  if (pts.isEmpty) pts = pointsOf('rtept');
  if (pts.isEmpty) pts = pointsOf('wpt');
  final n = RegExp(r'<name>\s*(?:<!\[CDATA\[)?(.*?)(?:\]\]>)?\s*</name>', dotAll: true).firstMatch(xml)?.group(1)?.trim();
  final name = n == null || n.isEmpty
      ? null
      : n
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&quot;', '"')
          .replaceAll('&apos;', "'")
          .replaceAll('&amp;', '&');
  return (name: name, points: pts);
}
