import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:model/model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';
import 'package:strap/strap.dart';
import 'package:training_os/devices/day_archive.dart';
import 'package:training_os/devices/store_repair.dart';

const dev = '00000000-0000-4000-8000-000000000001';
int at(int d, int h) => DateTime(2026, 10, d, h).millisecondsSinceEpoch ~/ 1000;

Uint8List record(int layout, int ts) {
  final b = Uint8List(layout == 24 ? 96 : 76);
  final v = ByteData.sublistView(b)
    ..setUint8(0, Packet.history)
    ..setUint8(1, layout)
    ..setUint32(7, ts, Endian.little);
  if (layout == 24) {
    v
      ..setUint8(17, 61)
      ..setFloat32(36, 0.1, Endian.little)
      ..setFloat32(40, -0.2, Endian.little)
      ..setFloat32(44, 0.97, Endian.little);
  }
  return b;
}

RawStrapRecord raw(Uint8List p) => RawStrapRecord(
    deviceId: dev,
    key: '${crc32(p).toRadixString(16)}-${p.length}',
    packetType: p[0],
    receivedAt: DateTime.fromMillisecondsSinceEpoch(ByteData.sublistView(p).getUint32(7, Endian.little) * 1000),
    bytes: p,
    decoded: true,
    tsEpoch: ByteData.sublistView(p).getUint32(7, Endian.little));

/// Seconds every 10 s as the old link stored them: each with its layout-24
/// packet, and at every 100th second a layout-25 packet whose empty second
/// replaced the real one.
Future<void> oldDownload(AppDatabase db, int from, int to) async {
  final s = <StrapSample>[], r = <RawStrapRecord>[];
  for (var t = from; t < to; t += 10) {
    s.add(StrapSample(deviceId: dev, tsEpoch: t, hr: 61, accelX: 0.1, accelY: -0.2, accelZ: 0.97, ppgGreen: 0, opticalRaw: 0, ambientRaw: 0, layoutVersion: 24));
    r.add(raw(record(24, t)));
    if (t % 100 == 0) {
      s.add(StrapSample(deviceId: dev, tsEpoch: t, ppgGreen: 0, opticalRaw: 0, ambientRaw: 0, layoutVersion: 25));
      r.add(raw(record(25, t)));
    }
  }
  await db.saveStrapBatch(s, r);
}

void main() {
  late AppDatabase db;
  late Directory dir;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    dir = await Directory.systemTemp.createTemp('sand_repair');
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  test('runs once, from the database and from day files still on the phone', () async {
    await oldDownload(db, at(18, 2), at(18, 4)); // archived below: raw only in the day file
    await oldDownload(db, at(19, 2), at(19, 3)); // raw still in the database
    await db.packStrapHours(before: at(19, 5));
    await DayArchive(db, dir, now: () => DateTime(2026, 10, 19, 6)).run();
    final file = dir.listSync().whereType<File>().single;
    await oldDownload(db, at(19, 5), at(19, 5) + 600); // not packed yet

    Future<int> empty() async => (await db.strapSamplesBetween(at(18, 0), at(20, 0))).where((r) => r.layoutVersion == 25).length;
    final before = await empty();
    expect(before, 72 + 36 + 6);

    final line = await runStoreRepairs(db, dir);
    expect(line, contains('database $before restored, 0 removed, 0 without raw packets'));
    expect(await empty(), 0);
    final d = DayFile.parse(file.readAsBytesSync());
    final secs = [for (final p in d.parts.where((p) => p.kind == 'seconds')) ...unpackSeconds(p.bytes, deviceId: dev, hourStart: p.hour)];
    expect(secs.where((r) => r.layoutVersion == 25), isEmpty);
    expect(secs.where((r) => r.tsEpoch % 100 == 0).every((r) => r.hr == 61), isTrue);

    // Never twice.
    expect(await runStoreRepairs(db, dir), isNull);
    expect((await SharedPreferences.getInstance()).getInt(repairsDoneKey), kStoreRepairs);
  });

  test('raw packets stamped ahead of their arrival are refiled', () async {
    final arrived = DateTime(2026, 10, 31, 19, 43);
    final arrivedS = arrived.millisecondsSinceEpoch ~/ 1000;
    RawStrapRecord rec(String key, int ts) => RawStrapRecord(
        deviceId: dev, key: key, packetType: 48, receivedAt: arrived, bytes: const [1, 2, 3], decoded: true, tsEpoch: ts);
    await db.saveStrapBatch(const [], [rec('ahead', arrivedS + 36 * 3600), rec('fine', arrivedS - 60)]);
    expect(await repairFutureRaw(db), 1);
    final rows = await db.select(db.rawStrapRecords).get();
    expect({for (final r in rows) r.key: r.tsEpoch}, {'ahead': null, 'fine': arrivedS - 60});
    expect(await repairFutureRaw(db), 0);
  });
}
