import 'dart:io';
import 'dart:math';

import 'package:store/store.dart';

/// Moves each finished strap day off the phone at full detail
/// (docs/devices/sync-and-storage.md, step 3):
/// 1. writes it to `archive/<day>-<strap>.sandday` and drops that day's raw
///    packets from the database (the file holds them now);
/// 2. deletes a file once the Mac lists it in `archive/on-mac.txt`
///    (tools/pull.sh writes that after checking its copy);
/// 3. after [keepDays] days without the Mac, drops the file and notes it in
///    `archive/lost.txt`, so the phone never fills up and nothing goes
///    silently.
class DayArchive {
  DayArchive(this.db, this.dir, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final AppDatabase db;
  final Directory dir;
  final DateTime Function() _now;

  static const keepDays = 14;

  File get onMacFile => File('${dir.path}/on-mac.txt');
  File get lostFile => File('${dir.path}/lost.txt');

  Set<String> _names(File f) =>
      f.existsSync() ? f.readAsLinesSync().map((l) => l.trim()).where((l) => l.isNotEmpty).toSet() : <String>{};

  List<File> _dayFiles() => dir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.sandday'))
      .toList();

  static String _name(File f) => f.uri.pathSegments.last;

  Future<({int written, int confirmed, int lost})> run() async {
    await dir.create(recursive: true);
    final onMac = _names(onMacFile);
    final lost = _names(lostFile);

    // 1. The Mac has these.
    var confirmed = 0;
    for (final f in _dayFiles()) {
      if (onMac.contains(_name(f))) {
        f.deleteSync();
        confirmed++;
      }
    }

    // 2. Finished days: the strap has sent something from after the day ended.
    final hours = await db.packedHours();
    final newest = <String, int>{};
    final days = <(String, String), (int, int)>{};
    for (final h in hours) {
      newest[h.device] = max(newest[h.device] ?? h.hour, h.hour);
      final t = DateTime.fromMillisecondsSinceEpoch(h.hour * 1000);
      final start = DateTime(t.year, t.month, t.day);
      days.putIfAbsent((h.device, _day(start)), () => (_epoch(start), _epoch(DateTime(t.year, t.month, t.day + 1))));
    }
    var written = 0;
    for (final MapEntry(key: (device, day), value: (from, to)) in days.entries) {
      if ((newest[device] ?? 0) < to) continue; // still being downloaded
      final name = dayFileName(day, device);
      if (onMac.contains(name) || lost.contains(name)) continue;
      final file = File('${dir.path}/$name');
      if (!file.existsSync()) {
        final parts = await db.dayParts(device, from, to);
        if (parts.isEmpty) continue;
        final bytes = DayFile(
          device: device,
          day: day,
          dayStart: from,
          dayEnd: to,
          utcOffsetMin: DateTime.fromMillisecondsSinceEpoch(from * 1000).timeZoneOffset.inMinutes,
          writtenAt: _now(),
          parts: parts,
        ).toBytes();
        final tmp = File('${file.path}.tmp');
        await tmp.writeAsBytes(bytes, flush: true);
        DayFile.parse(await tmp.readAsBytes()); // throws if the copy on disk is bad
        await tmp.rename(file.path);
        written++;
      }
      // The file is safely on disk (now or from an earlier run): raw packets
      // for the day no longer need to be in the database.
      await db.dropRawHours(device, from, to);
    }

    // 3. The Mac hasn't taken these in [keepDays] days.
    final today = _now();
    final cutoff = _day(DateTime(today.year, today.month, today.day - keepDays));
    var dropped = 0;
    for (final f in _dayFiles()) {
      if (_name(f).substring(0, 10).compareTo(cutoff) < 0) {
        await lostFile.writeAsString('${_name(f)}\n', mode: FileMode.append, flush: true);
        f.deleteSync();
        dropped++;
      }
    }
    return (written: written, confirmed: confirmed, lost: dropped);
  }

  static int _epoch(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

  static String _day(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}
