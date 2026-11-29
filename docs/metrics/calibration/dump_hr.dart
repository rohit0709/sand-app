// Per-second heart rate and acceleration from a SAND database, as CSV, for
// day_strain.py. Works on packed (strap_hours) and plain databases.
//   dart run docs/metrics/calibration/dump_hr.dart <db.sqlite> <out.csv>
// Copy a phone's database before pointing this at it: opening it migrates it.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:store/store.dart';

Future<void> main(List<String> a) async {
  final db = AppDatabase(NativeDatabase(File(a[0])));
  final rows = await db.strapSamplesBetween(0, 1 << 40);
  final out = File(a[1]).openWrite()..writeln('ts,hr,ax,ay,az');
  for (final r in rows) {
    out.writeln('${r.tsEpoch},${r.hr ?? ''},${r.accelX ?? ''},${r.accelY ?? ''},${r.accelZ ?? ''}');
  }
  await out.close();
  await db.close();
}
