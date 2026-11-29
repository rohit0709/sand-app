import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

const dev = '00000000-0000-4000-8000-000000000001';
const hour = 1792400400; // a whole hour, unix seconds

/// A second with every kind of gap the decoders produce.
StrapSample sample(int ts, Random r, {String device = dev, int? hr}) => StrapSample(
      deviceId: device,
      tsEpoch: ts,
      hr: hr ?? (r.nextInt(10) == 0 ? null : 45 + r.nextInt(120)),
      rrMs: [for (var i = r.nextInt(3); i > 0; i--) 300 + r.nextInt(1200)],
      accelX: r.nextInt(20) == 0 ? null : (r.nextInt(40000) - 20000) / 10000,
      accelY: (r.nextInt(40000) - 20000) / 10000,
      accelZ: (r.nextInt(40000) - 20000) / 10000,
      ppgGreen: r.nextInt(60000),
      opticalRaw: r.nextBool() ? null : r.nextInt(600),
      ambientRaw: r.nextInt(700),
      skinTempC: r.nextBool() ? null : (3000 + r.nextInt(900)) / 100,
      layoutVersion: 12,
    );

RawStrapRecord raw(int i, int? ts) => RawStrapRecord(
      deviceId: dev,
      key: 'k$i',
      packetType: 47,
      receivedAt: DateTime.fromMillisecondsSinceEpoch((hour + 4000 + i) * 1000, isUtc: true),
      bytes: Uint8List.fromList([for (var j = 0; j < 95; j++) (i * 7 + j) % 256]),
      decoded: true,
      tsEpoch: ts,
    );

Map<String, Object?> plain(StrapSampleRow r) => r.toJson()..remove('deviceId');

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('an hour packs and unpacks to exactly the same seconds', () async {
    final r = Random(1);
    await db.saveStrapBatch([for (var t = hour; t < hour + 3600; t++) sample(t, r)], const []);
    final before = await db.strapSamplesBetween(hour, hour + 3600);
    expect(await db.packStrapHours(before: hour + 7200), 1);
    final after = await db.strapSamplesBetween(hour, hour + 3600);
    expect(after.map(plain).toList(), before.map(plain).toList());
    expect(after.first.deviceId, dev);
  });

  test('a packed hour is far smaller than its seconds', () async {
    final r = Random(2);
    final s = [for (var t = hour; t < hour + 3600; t++) sample(t, r, hr: 60 + (t ~/ 30) % 5)];
    final rows = [
      for (final x in s)
        StrapSampleRow(
            deviceId: dev,
            tsEpoch: x.tsEpoch,
            hr: x.hr,
            rrMs: x.rrMs.join(','),
            accelX: 0.2147,
            accelY: 0.0162,
            accelZ: 0.9912,
            ppgGreen: x.ppgGreen,
            opticalRaw: 490,
            ambientRaw: 580,
            layoutVersion: 12),
    ];
    expect(packSeconds(rows, hourStart: hour).length, lessThan(3600 * 20));
  });

  test('only finished hours are packed; reads span packed and fresh seconds', () async {
    final r = Random(3);
    await db.saveStrapBatch([for (var t = hour; t < hour + 7200; t++) sample(t, r)], const []);
    expect(await db.packStrapHours(before: hour + 3600 + 1200), 1); // the second hour is still going
    final rows = await db.strapSamplesBetween(hour + 3000, hour + 4000);
    expect(rows.map((x) => x.tsEpoch), [for (var t = hour + 3000; t < hour + 4000; t++) t]);
    final cov = await db.watchStrapCoverage().first;
    expect(cov, (count: 7200, first: hour, last: hour + 7199));
  });

  test('a second that arrives late for a packed hour is merged, the newer copy winning', () async {
    final r = Random(4);
    await db.saveStrapBatch([for (var t = hour; t < hour + 3600; t += 2) sample(t, r)], const []);
    await db.packStrapHours(before: hour + 7200);
    await db.saveStrapBatch([sample(hour + 1, r, hr: 77), sample(hour + 2, r, hr: 88)], const []);
    await db.packStrapHours(before: hour + 7200);
    final rows = await db.strapSamplesBetween(hour, hour + 4);
    expect(rows.map((x) => x.tsEpoch), [hour, hour + 1, hour + 2]);
    expect(rows[1].hr, 77);
    expect(rows[2].hr, 88);
    expect((await db.watchStrapCoverage().first).count, 1801);
  });

  test('devices are kept apart and can be read alone', () async {
    final r = Random(5);
    await db.saveStrapBatch([sample(hour, r), sample(hour, r, device: 'other')], const []);
    await db.packStrapHours(before: hour + 7200);
    expect((await db.strapSamplesBetween(hour, hour + 3600)).length, 2);
    expect((await db.strapSamplesBetween(hour, hour + 3600, deviceId: 'other')).single.deviceId, 'other');
    expect(await db.strapSamplesBetween(hour, hour + 3600, deviceId: 'none'), isEmpty);
  });

  test('raw packets pack by the hour without loss, first copy kept', () async {
    await db.saveStrapBatch(const [], [raw(1, hour + 5), raw(2, null), raw(3, hour + 3599)]);
    await db.packStrapHours(before: hour + 3 * 3600);
    final chunks = await db.select(db.rawHours).get();
    expect(chunks.map((c) => (c.hour, c.count)), [(hour, 2), (hour + 3600, 1)]);
    final back = unpackRaw(chunks.first.packets, deviceId: dev, hourStart: hour);
    expect(back.map((x) => (x.key, x.tsEpoch, x.receivedAtUtc, x.bytes.length)),
        [('k1', hour + 5, hour + 4001, 95), ('k3', hour + 3599, hour + 4003, 95)]);
    expect(back.first.bytes, raw(1, 0).bytes);
    expect(await db.select(db.rawStrapRecords).get(), isEmpty);
  });

  test('a version 10 database keeps its seconds through the move to hour chunks', () async {
    final dir = await Directory.systemTemp.createTemp('sand_store');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    final r = Random(7);
    final old = AppDatabase(NativeDatabase(file));
    await old.saveStrapBatch([for (var t = hour; t < hour + 3 * 3600; t += 3) sample(t, r)], [raw(1, hour)]);
    final before = await old.strapSamplesBetween(hour, hour + 3 * 3600);
    for (final t in ['strap_devices', 'strap_hours', 'raw_hours']) {
      await old.customStatement('DROP TABLE $t');
    }
    await old.customStatement('PRAGMA user_version = 10');
    await old.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await db.packStrapHours(before: hour + 5 * 3600), 3);
    await db.reclaimSpace();
    final after = await db.strapSamplesBetween(hour, hour + 3 * 3600);
    expect(after.map(plain).toList(), before.map(plain).toList());
    expect(await db.select(db.strapSamples).get(), isEmpty);
  });

  test('space is given back after packing', () async {
    final r = Random(6);
    await db.saveStrapBatch([for (var t = hour; t < hour + 3600; t++) sample(t, r)], const []);
    await db.packStrapHours(before: hour + 7200);
    await db.reclaimSpace();
    await db.reclaimSpace(); // second time: incremental
    expect((await db.customSelect('PRAGMA auto_vacuum').getSingle()).data.values.first, 2);
  });
}
