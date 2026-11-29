import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

void main() {
  SpeedSamplesCompanion s(int t, double? mps, [double acc = 10]) =>
      SpeedSamplesCompanion.insert(t: Value(t), speedMps: Value(mps), accuracyM: acc);

  test('a version 12 database gains speed samples and keeps its programs', () async {
    final dir = await Directory.systemTemp.createTemp('sand_store');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    final fresh = AppDatabase(NativeDatabase(file));
    await fresh.addProgram(name: 'Base', startDay: '2026-10-01');
    await fresh.customStatement('DROP TABLE speed_samples');
    await fresh.customStatement('PRAGMA user_version = 12');
    await fresh.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.allPrograms()).single.name, 'Base');
    expect(await db.speedBetween(0, 1 << 40), isEmpty);
    await db.insertSpeedSamples([s(100, 5)]);
    expect((await db.speedBetween(0, 200)).single.speedMps, 5);
    final v = await db.customSelect('PRAGMA user_version').getSingle();
    expect(v.data.values.first, db.schemaVersion);
  });

  test('reads a range oldest first, keeps unknown speed as null, ignores repeats, prunes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await db.lastSpeedAt(), isNull);
    await db.insertSpeedSamples([s(300, 8.5), s(100, null, 65), s(200, 4.2)]);
    await db.insertSpeedSamples([s(200, 99)]); // same second again: first one kept

    final rows = await db.speedBetween(100, 250);
    expect(rows.map((r) => r.t), [100, 200]);
    expect(rows.first.speedMps, isNull);
    expect(rows.first.accuracyM, 65);
    expect(rows.last.speedMps, 4.2);
    expect(await db.lastSpeedAt(), 300);

    expect(await db.pruneSpeed(200), 1);
    expect((await db.speedBetween(0, 1000)).map((r) => r.t), [200, 300]);
  });
}
