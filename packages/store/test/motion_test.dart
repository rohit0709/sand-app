import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

MotionSecondsCompanion second(String dev, int ts, [int fill = 0]) => MotionSecondsCompanion.insert(
      deviceId: dev,
      tsEpoch: ts,
      count: 100,
      countsPerG: 4096,
      samples: Uint8List(600)..fillRange(0, 600, fill),
    );

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('a second sent twice is stored once, the first copy kept', () async {
    await db.insertMotionSeconds([second('a', 100, 1), second('a', 101, 1)]);
    await db.insertMotionSeconds([second('a', 101, 2)]);
    final rows = await db.motionBetween('a', 0, 200);
    expect(rows.map((r) => r.tsEpoch), [100, 101]);
    expect(rows.last.samples.first, 1);
  });

  test('an open capture is closed at its last stored second', () async {
    final id = await db.startMotionCapture('a', 1000);
    await db.insertMotionSeconds([for (var t = 1000; t < 1060; t++) second('a', t)]);
    await db.closeOpenMotionCaptures();
    final c = (await db.watchMotionCaptures().first).single;
    expect(c.id, id);
    expect(c.endUtc, 1059);
    expect(c.seconds, 60);
    expect(c.stopReason, 'interrupted');
  });

  test('prune removes raw motion older than the cut-off only', () async {
    await db.insertMotionSeconds([second('a', 10), second('a', 20), second('a', 30)]);
    expect(await db.pruneMotion(25), 2);
    expect((await db.motionBetween('a', 0, 100)).map((r) => r.tsEpoch), [30]);
  });
}
