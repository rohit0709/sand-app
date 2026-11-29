import 'dart:math';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

const dev = 'strap';
const hour = 1792400400;

StrapSample sample(int ts, Random r) => StrapSample(
      deviceId: dev,
      tsEpoch: ts,
      hr: 50 + r.nextInt(80),
      rrMs: [for (var i = r.nextInt(3); i > 0; i--) 400 + r.nextInt(900)],
      accelX: (r.nextInt(2000) - 1000) / 10000,
      accelY: (r.nextInt(2000) - 1000) / 10000,
      accelZ: (9000 + r.nextInt(2000)) / 10000,
      ppgGreen: r.nextInt(60000),
      skinTempC: (3300 + r.nextInt(300)) / 100,
      layoutVersion: 24,
    );

MotionSecondsCompanion motion(int ts) => MotionSecondsCompanion.insert(
    deviceId: dev, tsEpoch: ts, count: 100, countsPerG: 4096, samples: Uint8List.fromList(List.generate(600, (i) => (i * ts) % 256)));

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('thinning keeps heart rate and beat gaps every second, motion and skin per minute', () async {
    final r = Random(1);
    await db.saveStrapBatch([for (var t = hour; t < hour + 3600; t++) sample(t, r)], const []);
    await db.packStrapHours(before: hour + 7200);
    final full = await db.strapSamplesBetween(hour, hour + 3600);
    final sizeFull = (await db.select(db.strapHours).getSingle()).seconds.length;

    expect(await db.thinStrapHours(before: hour + 1), 1);
    expect(await db.thinStrapHours(before: hour + 1), 0); // once
    final chunk = await db.select(db.strapHours).getSingle();
    expect(chunk.format, kThinFormat);
    expect(chunk.seconds.length, lessThan(sizeFull ~/ 3));

    final thin = await db.strapSamplesBetween(hour, hour + 3600);
    expect(thin.map((x) => (x.tsEpoch, x.hr, x.rrMs)), full.map((x) => (x.tsEpoch, x.hr, x.rrMs)));
    expect(thin.every((x) => x.ppgGreen == null), isTrue);
    // Every second of a minute reads that minute's mean.
    final minute = full.sublist(60, 120);
    final meanX = minute.map((x) => x.accelX!).reduce((a, b) => a + b) / 60;
    expect(thin.sublist(60, 120).map((x) => x.accelX).toSet().single, closeTo(meanX, 0.0001));
    final meanSkin = minute.map((x) => x.skinTempC!).reduce((a, b) => a + b) / 60;
    expect(thin[90].skinTempC, closeTo(meanSkin, 0.01));
  });

  test('hours newer than the cut are left at full detail', () async {
    final r = Random(2);
    await db.saveStrapBatch([for (var t = hour; t < hour + 7200; t += 5) sample(t, r)], const []);
    await db.packStrapHours(before: hour + 3 * 3600);
    expect(await db.thinStrapHours(before: hour + 3600), 1);
    final formats = (await db.select(db.strapHours).get()).map((h) => h.format).toList();
    expect(formats, [kThinFormat, kSecondsFormat]);
  });

  test('motion seconds pack without loss and ride along in a day', () async {
    await db.insertMotionSeconds([for (var t = hour + 10; t < hour + 40; t++) motion(t)]);
    final parts = await db.dayParts(dev, hour, hour + 86400);
    final m = parts.singleWhere((p) => p.kind == 'motion');
    expect(m.count, 30);
    final back = unpackMotion(m.bytes, deviceId: dev, hourStart: m.hour);
    final orig = await db.motionAnyBetween(hour, hour + 3600);
    expect(back.map((x) => x.toJson().toString()), orig.map((x) => x.toJson().toString()));
  });

  test('motion keeps 14 days and at most the byte budget, oldest going first', () async {
    final now = hour + 30 * 86400;
    await db.insertMotionSeconds([
      for (var d = 0; d < 30; d++) for (var t = 0; t < 10; t++) motion(hour + d * 86400 + t),
    ]);
    await db.trimMotion(now: now);
    var left = await db.motionAnyBetween(0, now);
    expect(left.first.tsEpoch, greaterThanOrEqualTo(now - 14 * 86400));
    await db.trimMotion(now: now, maxBytes: 600 * 25); // room for 2.5 days of 10 s
    left = await db.motionAnyBetween(0, now);
    expect(left.length, 20);
    expect(left.first.tsEpoch, hour + 28 * 86400);
  });
}
