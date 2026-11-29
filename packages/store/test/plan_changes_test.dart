import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

void main() {
  test('a version 11 database gains plan changes and keeps its programs', () async {
    final dir = await Directory.systemTemp.createTemp('sand_store');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    final fresh = AppDatabase(NativeDatabase(file));
    await fresh.addProgram(name: 'Base', startDay: '2026-10-01');
    await fresh.customStatement('DROP TABLE plan_changes');
    await fresh.customStatement('PRAGMA user_version = 11');
    await fresh.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.allPrograms()).single.name, 'Base');
    expect(await db.planChangesBetween('2026-10-01', '2026-10-31'), isEmpty);
    final v = await db.customSelect('PRAGMA user_version').getSingle();
    expect(v.data.values.first, db.schemaVersion);
  });

  test('the latest change for a session and day wins, and undo removes it', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    PlanChangesCompanion c(String action, {String? to}) => PlanChangesCompanion.insert(
          plannedId: 7,
          day: '2026-10-19',
          action: action,
          toDay: Value(to),
          createdAtUtc: 0,
        );
    await db.upsertPlanChange(c('later'));
    await db.upsertPlanChange(c('move', to: '2026-10-22'));
    final rows = await db.planChangesBetween('2026-10-19', '2026-10-19');
    expect(rows.single.action, 'move');
    // A move shows when asking about the day it lands on, too.
    expect((await db.planChangesBetween('2026-10-22', '2026-10-22')).single.toDay, '2026-10-22');
    await db.deletePlanChange(7, '2026-10-19');
    expect(await db.planChangesBetween('2026-10-01', '2026-10-31'), isEmpty);
  });
}
