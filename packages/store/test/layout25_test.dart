import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:strap/strap.dart';
import 'package:test/test.dart';

const dev = '00000000-0000-4000-8000-000000000001';
const hour = 1792400400; // a whole hour, unix seconds

/// A WHOOP 4.0 layout-24 record (docs/devices/whoop-protocol.md §6).
Uint8List p24(int ts) {
  final b = Uint8List(96);
  ByteData.sublistView(b)
    ..setUint8(0, Packet.history)
    ..setUint8(1, 24)
    ..setUint32(7, ts, Endian.little)
    ..setUint8(17, 50 + ts % 30)
    ..setUint8(18, 1)
    ..setInt16(19, 900 + ts % 200, Endian.little)
    ..setUint16(29, 700 + ts % 50, Endian.little)
    ..setFloat32(36, 0.1, Endian.little)
    ..setFloat32(40, -0.2, Endian.little)
    ..setFloat32(44, 0.97, Endian.little)
    ..setUint16(64, 4000, Endian.little)
    ..setUint16(70, 12, Endian.little);
  return b;
}

/// A WHOOP 4.0 layout-25 record: an optical burst, no sample.
Uint8List p25(int ts) {
  final b = Uint8List(76);
  ByteData.sublistView(b)
    ..setUint8(0, Packet.history)
    ..setUint8(1, 25)
    ..setUint32(7, ts, Endian.little)
    ..setUint8(17, 0xEE) // optical bytes where layout 24 has heart rate
    ..setUint16(29, 31000, Endian.little);
  return b;
}

RawStrapRecord rawOf(Uint8List inner) => RawStrapRecord(
      deviceId: dev,
      key: '${crc32(inner).toRadixString(16)}-${inner.length}',
      packetType: inner[0],
      receivedAt: DateTime.utc(2026, 10, 18),
      bytes: inner,
      decoded: true,
      tsEpoch: ByteData.sublistView(inner).getUint32(7, Endian.little),
    );

/// The second SAND makes from a layout-24 record.
StrapSample real(int ts) {
  final s = readHistory(StrapGen.whoop4, p24(ts))!.second!;
  return StrapSample(
    deviceId: dev,
    tsEpoch: ts,
    hr: s.hr,
    rrMs: s.rrMs,
    accelX: s.gravity![0],
    accelY: s.gravity![1],
    accelZ: s.gravity![2],
    ppgGreen: s.ppgGreen,
    opticalRaw: s.opticalRaw,
    ambientRaw: s.ambientRaw,
    layoutVersion: 24,
  );
}

/// The empty second the old decoder made from layout 25 (the layout-24 map
/// read over a burst record: optical numbers, no heart rate, beats or
/// gravity).
StrapSample hollow(int ts) =>
    StrapSample(deviceId: dev, tsEpoch: ts, ppgGreen: 31000, opticalRaw: 0, ambientRaw: 0, layoutVersion: 25);

/// One hour as the old link stored it: every second from layout 24, and at
/// [burst] a layout-25 record in the same batch that replaced it. [orphan]
/// seconds have a layout-25 record only.
Future<void> oldDownload(AppDatabase db, int start, {required List<int> burst, List<int> orphan = const []}) async {
  final secs = [for (var t = start; t < start + 3600; t += 10) t];
  await db.saveStrapBatch(
    [for (final t in secs) real(t), for (final t in [...burst, ...orphan]) hollow(t)],
    [for (final t in secs) rawOf(p24(t)), for (final t in [...burst, ...orphan]) rawOf(p25(t))],
  );
}

Map<String, Object?> plain(StrapSampleRow r) => r.toJson()..remove('deviceId');

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  final burst = [hour + 100, hour + 110, hour + 120, hour + 1800];
  final orphan = [hour + 2005];

  test('the old download leaves empty seconds (reproduces the bug)', () async {
    await oldDownload(db, hour, burst: burst, orphan: orphan);
    final rows = await db.strapSamplesBetween(hour, hour + 3600);
    final empty = rows.where((r) => r.layoutVersion == 25).toList();
    expect(empty.map((r) => r.tsEpoch), [...burst, ...orphan]);
    expect(empty.every((r) => r.hr == null && r.rrMs.isEmpty && r.accelX == null), isTrue);
  });

  test('repairs packed hours from their raw packets', () async {
    await oldDownload(db, hour, burst: burst, orphan: orphan);
    await db.packStrapHours(before: hour + 7200);
    expect(await db.select(db.strapSamples).get(), isEmpty);

    final c = await db.repairLayout25Seconds();
    expect([c.restored, c.dropped, c.noRaw, c.hours], [4, 1, 0, 1]);
    expect([c.first, c.last], [hour + 100, hour + 2005]);

    final rows = await db.strapSamplesBetween(hour, hour + 3600);
    final want = [for (var t = hour; t < hour + 3600; t += 10) real(t)];
    expect(rows.length, want.length);
    for (var i = 0; i < rows.length; i++) {
      expect(plain(rows[i]), plain(StrapSampleRow(
        deviceId: dev, tsEpoch: want[i].tsEpoch, hr: want[i].hr, rrMs: want[i].rrMs.join(','),
        accelX: want[i].accelX, accelY: want[i].accelY, accelZ: want[i].accelZ, ppgGreen: want[i].ppgGreen,
        opticalRaw: want[i].opticalRaw, ambientRaw: want[i].ambientRaw, layoutVersion: 24,
      )));
    }
    final h = await db.select(db.strapHours).getSingle();
    expect([h.count, h.firstTs, h.lastTs], [360, hour, hour + 3590]);

    // Nothing left to do the second time.
    final again = await db.repairLayout25Seconds();
    expect([again.restored, again.dropped, again.hours], [0, 0, 0]);
  });

  test('repairs seconds not packed yet', () async {
    await oldDownload(db, hour, burst: burst, orphan: orphan);
    final c = await db.repairLayout25Seconds();
    expect([c.restored, c.dropped, c.hours], [4, 1, 1]);
    final rows = await db.strapSamplesBetween(hour, hour + 3600);
    expect(rows.where((r) => r.layoutVersion == 25), isEmpty);
    expect(rows.firstWhere((r) => r.tsEpoch == hour + 110).hr, real(hour + 110).hr);
    expect(rows.any((r) => r.tsEpoch == hour + 2005), isFalse);
  });

  test('takes raw packets from day files when the database has none, else leaves the hour', () async {
    await oldDownload(db, hour, burst: burst);
    await oldDownload(db, hour + 3600, burst: [hour + 3700]);
    await db.packStrapHours(before: hour + 3 * 3600);
    // The day file took the raw packets; only the first hour's is still at hand.
    final parts = await db.dayParts(dev, hour, hour + 7200);
    final file = DayFile(device: dev, day: '2026-10-18', dayStart: hour, dayEnd: hour + 86400, utcOffsetMin: 330,
        writtenAt: DateTime.utc(2026, 10, 19), parts: parts);
    final raw = rawHoursOf(DayFile.parse(file.toBytes()));
    await db.dropRawHours(dev, hour, hour + 7200);

    final c = await db.repairLayout25Seconds(extraRaw: (d, h) => h == hour ? raw[h] : null);
    expect([c.restored, c.noRaw, c.hours], [4, 1, 1]);
    final rows = await db.strapSamplesBetween(hour, hour + 7200);
    expect(rows.where((r) => r.layoutVersion == 25).map((r) => r.tsEpoch), [hour + 3700]);
  });

  test('an interrupted run leaves each hour whole, and the next run finishes', () async {
    await oldDownload(db, hour, burst: burst);
    await oldDownload(db, hour + 3600, burst: [hour + 3700]);
    await db.packStrapHours(before: hour + 3 * 3600);
    await db.dropRawHours(dev, hour + 3600, hour + 7200);

    await expectLater(
        db.repairLayout25Seconds(extraRaw: (d, h) => h == hour ? null : throw StateError('killed')), throwsStateError);
    var rows = await db.strapSamplesBetween(hour, hour + 7200);
    // First hour done (its raw is in the database), second untouched.
    expect(rows.where((r) => r.layoutVersion == 25).map((r) => r.tsEpoch), [hour + 3700]);
    expect(rows.length, 720);

    // Its raw packets were dropped; this time a day file supplies them.
    final c = await db.repairLayout25Seconds(extraRaw: (d, h) => [
          for (final p in [p24(hour + 3700), p25(hour + 3700)])
            RawStrapRow(deviceId: dev, key: 'k${p[1]}', packetType: p[0], receivedAtUtc: hour, tsEpoch: hour + 3700, decoded: true, bytes: p),
        ]);
    expect([c.restored, c.hours], [1, 1]);
    rows = await db.strapSamplesBetween(hour, hour + 7200);
    expect(rows.where((r) => r.layoutVersion == 25), isEmpty);
  });

  test('marks the nights and days around a changed second for recomputing', () async {
    await oldDownload(db, hour, burst: burst);
    Future<void> night(int start) => db.saveNight(SleepNightsCompanion.insert(
        dayStart: Value(start), onset: start + 36000, wake: start + 64800, asleepSeconds: 25000, payload: '{}',
        algorithmVersion: 'v', computedAtUtc: 0));
    Future<void> dayRow(String d) => db.saveDay(DailySummariesCompanion.insert(
        day: d, wakeUtc: 0, payload: '{}', algorithmVersion: 'v', isFinal: true, computedAtUtc: 0));
    await night(hour - 3 * 86400);
    await night(hour - 12 * 3600);
    await night(hour + 3 * 86400);
    final d0 = DateTime.fromMillisecondsSinceEpoch(hour * 1000);
    String key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    await dayRow(key(d0));
    await dayRow(key(DateTime(d0.year, d0.month, d0.day - 5)));

    await db.repairLayout25Seconds();
    final nights = {for (final n in await db.nightsSince(0)) n.dayStart: n.algorithmVersion};
    expect(nights, {hour - 3 * 86400: 'v', hour - 12 * 3600: '', hour + 3 * 86400: 'v'});
    expect((await db.dayFor(key(d0)))!.algorithmVersion, '');
    expect((await db.dayFor(key(DateTime(d0.year, d0.month, d0.day - 5))))!.algorithmVersion, 'v');
  });

  test('repairs a day file from its own raw hours', () async {
    await oldDownload(db, hour, burst: burst, orphan: orphan);
    await db.packStrapHours(before: hour + 7200);
    final file = DayFile(device: dev, day: '2026-10-18', dayStart: hour, dayEnd: hour + 86400, utcOffsetMin: 330,
        writtenAt: DateTime.utc(2026, 10, 19), parts: await db.dayParts(dev, hour, hour + 86400));
    final c = Layout25Count();
    final fixed = DayFile.parse(repairLayout25DayFile(file, c)!.toBytes());
    expect([c.restored, c.dropped], [4, 1]);
    final secs = fixed.parts.firstWhere((p) => p.kind == 'seconds');
    final rows = unpackSeconds(secs.bytes, deviceId: dev, hourStart: hour);
    expect(secs.count, rows.length);
    expect(rows.where((r) => r.layoutVersion == 25), isEmpty);
    expect(fixed.parts.firstWhere((p) => p.kind == 'raw').bytes, file.parts.firstWhere((p) => p.kind == 'raw').bytes);
    expect(repairLayout25DayFile(fixed, Layout25Count()), isNull);
  });
}
