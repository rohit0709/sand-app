// Reads the day files the phones write (docs/devices/sync-and-storage.md).
//
//   dart run tools/archive.dart verify <files…>
//   dart run tools/archive.dart repair <files or folders…>
//   dart run tools/archive.dart info <files or folders…>
//   dart run tools/archive.dart export --out <db.sqlite> [--from YYYY-MM-DD] [--to YYYY-MM-DD] <files or folders…>
//
// export writes a normal SAND database with every second in strap_samples and
// every raw packet in raw_strap_records, motion capture in motion_seconds,
// nothing packed: ready for analysis,
// or for the design preview (copy it in as training_os.sqlite).
//
// verify also counts the WHOOP 4.0 seconds the old decoder emptied with
// layout 25 (docs/devices/whoop-protocol.md §8); repair puts the real ones
// back from the file's own raw packets, writing a checked copy and then
// renaming it over the file. Run it on a copy first.

import 'dart:io';

import 'package:drift/native.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) return _usage();
  final cmd = args.first;
  final rest = args.skip(1).toList();
  switch (cmd) {
    case 'verify':
      exit(_verify(rest) ? 0 : 1);
    case 'repair':
      exit(_repair(rest) ? 0 : 1);
    case 'info':
      _info(rest);
    case 'export':
      await _export(rest);
    default:
      _usage();
  }
}

void _usage() {
  stderr.writeln('usage: dart run tools/archive.dart verify|repair|info|export … (see the top of tools/archive.dart)');
  exit(64);
}

/// Day files in [paths]; folders are searched one level deep, oldest first.
List<File> _files(List<String> paths) => [
      for (final p in paths)
        if (FileSystemEntity.typeSync(p) == FileSystemEntityType.notFound)
          throw ArgumentError('$p: no such file or folder')
        else
        if (FileSystemEntity.isDirectorySync(p))
          ...Directory(p).listSync().whereType<File>().where((f) => f.path.endsWith('.sandday'))
        else
          File(p),
    ]..sort((a, b) => a.uri.pathSegments.last.compareTo(b.uri.pathSegments.last));

String _name(File f) => f.uri.pathSegments.last;

bool _verify(List<String> paths) {
  var ok = true;
  for (final f in _files(paths)) {
    try {
      final d = DayFile.parse(f.readAsBytesSync());
      // Unpack everything too: a checksum only proves the bytes arrived as sent.
      for (final p in d.parts) {
        final n = switch (p.kind) {
          'seconds' => unpackHour(p.format, p.bytes, deviceId: d.device, hourStart: p.hour).length,
          'raw' => unpackRaw(p.bytes, deviceId: d.device, hourStart: p.hour).length,
          'motion' => unpackMotion(p.bytes, deviceId: d.device, hourStart: p.hour).length,
          _ => throw FormatException('unknown part ${p.kind}'),
        };
        if (n != p.count) throw FormatException('${p.kind} hour ${p.hour} holds $n, header says ${p.count}');
      }
      final empty = d.parts
          .where((p) => p.kind == 'seconds')
          .expand((p) => unpackHour(p.format, p.bytes, deviceId: d.device, hourStart: p.hour))
          .where(isLayout25Second)
          .length;
      stdout.writeln('ok ${_name(f)}${empty == 0 ? '' : '  ($empty layout-25 seconds: run repair)'}');
    } catch (e) {
      ok = false;
      stdout.writeln('BAD ${_name(f)}: $e');
    }
  }
  return ok;
}

bool _repair(List<String> paths) {
  var ok = true;
  final total = Layout25Count();
  for (final f in _files(paths)) {
    try {
      final c = Layout25Count();
      final fixed = repairLayout25DayFile(DayFile.parse(f.readAsBytesSync()), c);
      total.add(c);
      if (fixed == null) {
        stdout.writeln('ok ${_name(f)}${c.noRaw == 0 ? '' : '  (${c.noRaw} layout-25 seconds without raw packets)'}');
        continue;
      }
      final tmp = File('${f.path}.tmp')..writeAsBytesSync(fixed.toBytes(), flush: true);
      DayFile.parse(tmp.readAsBytesSync()); // throws if the copy on disk is bad
      tmp.renameSync(f.path);
      stdout.writeln('repaired ${_name(f)}: $c');
    } catch (e) {
      ok = false;
      stdout.writeln('BAD ${_name(f)}: $e');
    }
  }
  stdout.writeln('total: $total');
  return ok;
}

void _info(List<String> paths) {
  for (final f in _files(paths)) {
    final d = DayFile.parse(f.readAsBytesSync());
    int sum(String kind) => d.parts.where((p) => p.kind == kind).fold(0, (a, p) => a + p.count);
    final hours = d.parts.where((p) => p.kind == 'seconds').length;
    stdout.writeln('${_name(f)}  ${(f.lengthSync() / 1e6).toStringAsFixed(2)} MB  '
        '$hours h  ${sum('seconds')} seconds  ${sum('raw')} raw packets  ${sum('motion')} motion seconds  written ${d.writtenAt.toIso8601String()}');
  }
}

Future<void> _export(List<String> args) async {
  String? out, from, to;
  final paths = <String>[];
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--out':
        out = args[++i];
      case '--from':
        from = args[++i];
      case '--to':
        to = args[++i];
      default:
        paths.add(args[i]);
    }
  }
  if (out == null || paths.isEmpty) return _usage();
  if (File(out).existsSync()) {
    stderr.writeln('$out exists; choose a new file');
    exit(1);
  }
  final db = AppDatabase(NativeDatabase(File(out)));
  var seconds = 0, raws = 0, motion = 0;
  for (final f in _files(paths)) {
    final d = DayFile.parse(f.readAsBytesSync());
    if ((from != null && d.day.compareTo(from) < 0) || (to != null && d.day.compareTo(to) > 0)) continue;
    for (final p in d.parts) {
      switch (p.kind) {
        case 'seconds':
          final rows = unpackHour(p.format, p.bytes, deviceId: d.device, hourStart: p.hour);
          await db.saveStrapBatch([for (final r in rows) _sample(r)], const []);
          seconds += rows.length;
        case 'raw':
          final rows = unpackRaw(p.bytes, deviceId: d.device, hourStart: p.hour);
          await db.saveStrapBatch(const [], [for (final r in rows) _raw(r)]);
          raws += rows.length;
        case 'motion':
          final rows = unpackMotion(p.bytes, deviceId: d.device, hourStart: p.hour);
          await db.insertMotionSeconds([for (final r in rows) r.toCompanion(false)]);
          motion += rows.length;
      }
    }
    stdout.writeln('${_name(f)} added');
  }
  await db.close();
  stdout.writeln('$out: $seconds seconds, $raws raw packets, $motion motion seconds');
}

StrapSample _sample(StrapSampleRow r) => StrapSample(
      deviceId: r.deviceId,
      tsEpoch: r.tsEpoch,
      hr: r.hr,
      rrMs: r.rrMs.isEmpty ? const [] : r.rrMs.split(',').map(int.parse).toList(),
      accelX: r.accelX,
      accelY: r.accelY,
      accelZ: r.accelZ,
      ppgGreen: r.ppgGreen,
      opticalRaw: r.opticalRaw,
      ambientRaw: r.ambientRaw,
      skinTempC: r.skinTempC,
      layoutVersion: r.layoutVersion,
    );

RawStrapRecord _raw(RawStrapRow r) => RawStrapRecord(
      deviceId: r.deviceId,
      key: r.key,
      packetType: r.packetType,
      receivedAt: DateTime.fromMillisecondsSinceEpoch(r.receivedAtUtc * 1000, isUtc: true),
      bytes: r.bytes,
      decoded: r.decoded,
      tsEpoch: r.tsEpoch,
    );
