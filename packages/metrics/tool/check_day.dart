// Runs the detectors on a CSV of strap seconds (ts,hr,ax,ay,az) exported from
// the app database. Usage: dart run tool/check_day.dart seconds.csv
import 'dart:io';

import 'package:metrics/metrics.dart';

void main(List<String> args) {
  final secs = <Second>[];
  for (final line in File(args.first).readAsLinesSync()) {
    final p = line.split(',');
    double? d(String v) => v.isEmpty ? null : double.parse(v);
    secs.add(Second(ts: int.parse(p[0]), hr: p[1].isEmpty ? null : int.parse(p[1]), ax: d(p[2]), ay: d(p[3]), az: d(p[4])));
  }
  String t(int ts) => DateTime.fromMillisecondsSinceEpoch(ts * 1000).toString().substring(5, 16);
  print('${secs.length} seconds, ${t(secs.first.ts)} → ${t(secs.last.ts)}');
  final withHr = secs.where((s) => s.hr != null).map((s) => s.hr!).toList()..sort();
  print('HR: min ${withHr.first}, median ${withHr[withHr.length ~/ 2]}, max ${withHr.last}');
  const rest = 58.0, max = 202.0;
  for (final a in detectActivities(secs, restingHr: rest, hrMax: max)) {
    print('activity ${t(a.start)}–${t(a.end)} ${a.kind.name} ${a.minutes} min, mean ${a.meanHr.round()} peak ${a.peakHr}, '
        'movement ${a.movement.toStringAsFixed(1)}°/s, load ${loadPoints(a.impulse).toStringAsFixed(1)}');
  }
  print('total load ${loadPoints(impulse(secs, restingHr: rest, hrMax: max)).toStringAsFixed(1)} points');
  final z = zoneSeconds(secs, restingHr: rest, hrMax: max);
  print('zones (min): ${[for (final v in z) (v / 60).round()]}');
}
