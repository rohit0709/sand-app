import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';

import 'strap_gaps.dart';

/// Repairs of stored strap data that run once on each phone, in order. Each
/// one is idempotent, so one cut short simply runs again at the next start;
/// only a finished one is counted in [repairsDoneKey].
///  1. WHOOP 4.0 seconds lost to layout 25 (docs/devices/whoop-protocol.md §8).
///  2. Raw packets stamped ahead of their arrival by a strap clock that was
///     wrong after the battery ran flat (2026-10-31).
///  3. Minutes with data (schema 14) filled in from the stored seconds of the
///     last 60 days, and the gaps record worked out again from them.
const repairsDoneKey = 'store.repairsDone';
const kStoreRepairs = 3;

/// Runs the repairs this phone has not finished. [archive] is the folder of
/// day files waiting for the Mac (devices/day_archive.dart). Returns a line
/// for the strap log, or null when there was nothing to run.
Future<String?> runStoreRepairs(AppDatabase db, Directory archive) async {
  final prefs = await SharedPreferences.getInstance();
  final done = prefs.getInt(repairsDoneKey) ?? 0;
  if (done >= kStoreRepairs) return null;
  final lines = <String>[];
  if (done < 1) {
    final (:database, :files) = await repairLayout25(db, archive);
    await prefs.setInt(repairsDoneKey, 1);
    lines.add('repair layout 25: database $database; day files $files');
  }
  if (done < 2) {
    final unstamped = await repairFutureRaw(db);
    await prefs.setInt(repairsDoneKey, 2);
    lines.add('repair future stamps: $unstamped raw packets refiled under their arrival');
  }
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final hours = await db.updateStrapMinutes(now - 60 * 86400, now + 3600);
  await prefs.remove(gapsDoneKey);
  await prefs.setInt(repairsDoneKey, 3);
  lines.add('minutes with data: $hours hours filled in');
  return lines.join('; ');
}

/// Repair 2. Drops a raw packet's stamp when it is more than two minutes
/// after the packet arrived, so it is filed under its arrival hour. The
/// packet's bytes keep the strap's own stamp.
Future<int> repairFutureRaw(AppDatabase db) =>
    db.customUpdate('UPDATE raw_strap_records SET ts_epoch = NULL WHERE ts_epoch > received_at_utc + 120',
        updates: {db.rawStrapRecords});

/// Repair 1. The day files still on the phone are repaired from their own raw
/// packets (they go to the Mac later), then the database's seconds from the
/// raw packets in the database or in those files. Days whose raw packets
/// already left the phone are repaired on the Mac (tools/archive.dart repair).
Future<({Layout25Count database, Layout25Count files})> repairLayout25(AppDatabase db, Directory archive) async {
  final inFiles = Layout25Count();
  final where = <(String, int), File>{};
  final files = archive.existsSync()
      ? archive.listSync().whereType<File>().where((f) => f.path.endsWith('.sandday')).toList()
      : <File>[];
  for (final f in files) {
    final DayFile d;
    try {
      d = DayFile.parse(await f.readAsBytes());
    } on FormatException {
      continue; // a damaged file is the Mac's check to report, not ours to touch
    }
    for (final p in d.parts) {
      if (p.kind == 'raw') where[(d.device, p.hour)] = f;
    }
    final fixed = repairLayout25DayFile(d, inFiles);
    if (fixed == null) continue;
    // Same way the archive writes: a checked copy, then a rename.
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsBytes(fixed.toBytes(), flush: true);
    DayFile.parse(await tmp.readAsBytes());
    await tmp.rename(f.path);
  }

  // Raw packets from the files, one file in memory at a time.
  File? open;
  var raw = <int, List<RawStrapRow>>{};
  List<RawStrapRow>? fromFiles(String device, int hour) {
    final f = where[(device, hour)];
    if (f == null) return null;
    if (f != open) {
      raw = rawHoursOf(DayFile.parse(f.readAsBytesSync()));
      open = f;
    }
    return raw[hour];
  }

  return (database: await db.repairLayout25Seconds(extraRaw: fromFiles), files: inFiles);
}
