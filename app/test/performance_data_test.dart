import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';
import 'package:training_os/data/performance_data.dart';

void main() {
  test('a lift that stopped improving is stuck, and a new best is a record', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    clearPerformanceCache();
    final db = AppDatabase(NativeDatabase.memory());
    final to = DateTime(2026, 10, 19, 23, 59);
    final from = DateTime(2026, 7, 28);
    // Bench: 80, 82.5, 85 kg for 5, then three sessions at 85 kg for 5.
    const offsets = [-50, -44, -38, -20, -13, -6];
    const kgs = [80.0, 82.5, 85.0, 85.0, 85.0, 85.0];
    for (final (i, off) in offsets.indexed) {
      final at = DateTime(2026, 10, 19, 18).add(Duration(days: off));
      final s = at.millisecondsSinceEpoch ~/ 1000;
      final id = await db.startTrainingSession(
          TrainingSessionsCompanion.insert(sport: 'lift', title: 'Push', startUtc: s, endUtc: Value(s + 3600)));
      await db.addSet(SetLogsCompanion.insert(
        sessionId: id,
        title: 'Bench',
        position: 0,
        setIndex: 0,
        exerciseId: const Value('Bench_Press'),
        reps: const Value(5),
        kg: Value(kgs[i]),
        done: const Value(true),
        loggedAtUtc: Value(s + 600),
      ));
    }
    final p = await loadPerformance(db, from: from, to: to);
    expect(p.sessions, 6);
    expect(p.lifting!.lifts.single.trend.status, LiftStatus.stuck);
    expect(p.stuck.single.trend.stuckWeeks, greaterThanOrEqualTo(4));
    expect(p.records.length, 2, reason: 'the 82.5 and 85 kg sessions beat what came before');
    expect(p.bjj, isNull);
    expect(p.running, isNull);
    await db.close();
  });
}
