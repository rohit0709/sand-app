import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:metrics/metrics.dart' show PlaceAt;
import 'package:store/store.dart';

import '../devices/phone_places.dart';

/// Copies new visits from the phone into the database.
Future<void> syncVisits(AppDatabase db) async {
  final last = await db.lastVisitArrival();
  final since = last == null
      ? DateTime.now().subtract(const Duration(days: 30))
      : DateTime.fromMillisecondsSinceEpoch(last * 1000).subtract(const Duration(days: 1));
  final visits = await PhonePlaces.visits(since);
  if (visits.isEmpty) return;
  await db.saveVisits([
    for (final v in visits)
      VisitsCompanion.insert(
        arriveUtc: Value(v.arrive == null ? null : v.arrive!.millisecondsSinceEpoch ~/ 1000),
        departUtc: Value(v.depart == null ? null : v.depart!.millisecondsSinceEpoch ~/ 1000),
        lat: v.lat,
        lon: v.lon,
        accuracyM: v.accuracyM,
      ),
  ]);
}

/// Metres between two coordinates (haversine).
double distanceM(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  final a = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// The saved place at a coordinate, if any.
PlaceRow? savedPlaceAt(double lat, double lon, List<PlaceRow> places, {double accuracyM = 0}) {
  PlaceRow? best;
  var bestD = double.infinity;
  for (final p in places) {
    final d = distanceM(lat, lon, p.lat, p.lon);
    if (d <= p.radiusM + math.min(accuracyM, 200) && d < bestD) {
      best = p;
      bestD = d;
    }
  }
  return best;
}

/// A ~100 m grid cell, so places can be learned before they are named.
String gridKey(double lat, double lon) => 'g:${(lat * 1000).round()},${(lon * 1000).round()}';

/// Where you were at [ts] (unix seconds): the visit covering it, matched to a
/// saved place when one is near.
({PlaceAt place, VisitRow visit})? placeAt(int ts, List<VisitRow> visits, List<PlaceRow> places) {
  VisitRow? hit;
  for (final v in visits) {
    final a = v.arriveUtc, d = v.departUtc;
    if ((a == null || a <= ts) && (d == null || ts < d)) hit = v;
  }
  if (hit == null) return null;
  final saved = savedPlaceAt(hit.lat, hit.lon, places, accuracyM: hit.accuracyM);
  return (
    place: saved == null
        ? PlaceAt(gridKey(hit.lat, hit.lon))
        : PlaceAt('p:${saved.id}', kind: saved.kind, name: saved.name),
    visit: hit,
  );
}

/// Places you keep returning to that have no name yet: at least 3 visits or
/// 3 hours in all, most time first.
List<({double lat, double lon, int visits, int hours})> unnamedPlaces(List<VisitRow> visits, List<PlaceRow> places) {
  final groups = <String, List<VisitRow>>{};
  for (final v in visits) {
    if (savedPlaceAt(v.lat, v.lon, places, accuracyM: v.accuracyM) != null) continue;
    groups.putIfAbsent(gridKey(v.lat, v.lon), () => []).add(v);
  }
  final out = <({double lat, double lon, int visits, int hours})>[];
  for (final g in groups.values) {
    var secs = 0;
    for (final v in g) {
      if (v.arriveUtc != null && v.departUtc != null) secs += v.departUtc! - v.arriveUtc!;
    }
    if (g.length < 3 && secs < 3 * 3600) continue;
    final lat = g.map((v) => v.lat).reduce((a, b) => a + b) / g.length;
    final lon = g.map((v) => v.lon).reduce((a, b) => a + b) / g.length;
    out.add((lat: lat, lon: lon, visits: g.length, hours: secs ~/ 3600));
  }
  out.sort((a, b) => b.hours.compareTo(a.hours));
  return out;
}

const kPlaceKindTitles = {
  'home': 'Home',
  'office': 'Office',
  'gym': 'Gym',
  'academy': 'Academy',
  'pool': 'Pool',
  'pitch': 'Pitch',
  'other': 'Other',
};
