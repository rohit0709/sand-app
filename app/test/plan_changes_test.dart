import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:training_os/data/training.dart';

void main() {
  // A program from Monday 19 October with one session every day.
  Future<AppDatabase> seeded() async {
    final db = AppDatabase(NativeDatabase.memory());
    final p = await db.addProgram(name: 'Base', startDay: '2026-10-19');
    await db.addPlannedSession(PlannedSessionsCompanion.insert(
      programId: p,
      name: 'Mobility',
      sport: 'mobility',
      schedule: '{"kind":"weekdays","days":[1,2,3,4,5,6,7],"at":"07:00"}',
    ));
    return db;
  }

  final mon = DateTime(2026, 10, 19), thu = DateTime(2026, 10, 22);

  test('skip removes a session from its day, and undo brings it back', () async {
    final db = await seeded();
    addTearDown(db.close);
    final d = (await dueSessions(db, mon)).single;
    await changePlan(db, d, mon, PlanAction.skip);
    expect(await dueSessions(db, mon), isEmpty);
    await undoPlanChange(db, d, mon);
    expect(await dueSessions(db, mon), hasLength(1));
  });

  test('later keeps it that day without its time', () async {
    final db = await seeded();
    addTearDown(db.close);
    final d = (await dueSessions(db, mon)).single;
    await changePlan(db, d, mon, PlanAction.later);
    expect((await dueSessions(db, mon)).single.later, isTrue);
  });

  test('a move leaves its day and arrives on the new one', () async {
    final db = await seeded();
    addTearDown(db.close);
    final d = (await dueSessions(db, mon)).single;
    await changePlan(db, d, mon, PlanAction.move, to: thu);
    expect(await dueSessions(db, mon), isEmpty);
    final there = await dueSessions(db, thu);
    // On Thursday the moved session stands in for that day's own.
    expect(there.where((x) => x.movedFrom == '2026-10-19'), hasLength(1));
  });
}
