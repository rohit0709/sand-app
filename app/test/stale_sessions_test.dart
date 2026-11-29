import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:training_os/data/training.dart';

void main() {
  // 2026-10-19: a BJJ session tapped open at 08:17 and never finished named
  // every activity after it "BJJ".
  final now = DateTime(2026, 10, 19, 15);
  int at(int h, [int m = 0]) => DateTime(2026, 10, 19, h, m).millisecondsSinceEpoch ~/ 1000;

  test('an abandoned empty session is removed; a used one is closed at its last set', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final empty = await db.startTrainingSession(
        TrainingSessionsCompanion.insert(sport: 'bjj', title: 'BJJ', startUtc: at(8, 17)));
    final used = await db.startTrainingSession(
        TrainingSessionsCompanion.insert(sport: 'lift', title: 'Lifting', startUtc: at(9)));
    await db.addSet(SetLogsCompanion.insert(
        sessionId: used, title: 'Squat', position: 0, setIndex: 0, done: const Value(true), loggedAtUtc: Value(at(9, 40))));
    final recent = await db.startTrainingSession(
        TrainingSessionsCompanion.insert(sport: 'run', title: 'Run', startUtc: at(13)));

    await closeStaleSessions(db, now);
    final left = {for (final s in await db.watchTrainingSessions().first) s.id: s};
    expect(left.containsKey(empty), isFalse);
    expect(left[used]!.endUtc, at(9, 40));
    expect(left[recent]!.endUtc, isNull, reason: 'started 2 h ago: may still be going');
    await db.close();
  });

  test('starting a session tidies any other left open', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final old = await db.startTrainingSession(
        TrainingSessionsCompanion.insert(sport: 'bjj', title: 'BJJ', startUtc: at(14, 50)));
    await startSession(db, sport: 'lift', start: now);
    final ids = [for (final s in await db.watchTrainingSessions().first) s.id];
    expect(ids, isNot(contains(old)));
    expect(ids, hasLength(1));
    await db.close();
  });
}
