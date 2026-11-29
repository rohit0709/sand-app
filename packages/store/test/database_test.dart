import 'package:drift/native.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

LocalTime at(int y, int m, int d, int h, [int min = 0]) =>
    LocalTime(DateTime.utc(y, m, d, h, min), const Duration(hours: 5, minutes: 30));

DailyCycle cycle(int day, {double? recovery}) => DailyCycle(
  source: DataSource.whoopExport,
  day: DateTime.utc(2026, 1, day),
  start: at(2026, 1, day - 1, 18),
  recoveryPct: recovery,
  hrvMs: 70,
);

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('saves and reads back cycles newest first', () async {
    await db.saveAll(cycles: [cycle(2, recovery: 50), cycle(3, recovery: 80)]);
    final rows = await db.watchCycles().first;
    expect(rows.map((r) => r.day), ['2026-01-03', '2026-01-02']);
    expect(rows.first.recoveryPct, 80);
    expect(rows.first.offsetMin, 330);
    expect(rows.first.source, 'whoopExport');
  });

  test('importing the same records twice does not duplicate them', () async {
    await db.saveAll(cycles: [cycle(2, recovery: 50)]);
    await db.saveAll(cycles: [cycle(2, recovery: 55)]);
    final rows = await db.watchCycles().first;
    expect(rows, hasLength(1));
    expect(rows.single.recoveryPct, 55);
  });

  test('stores workouts, sleeps and journal, and counts them', () async {
    await db.saveAll(
      workouts: [
        WorkoutRecord(
          source: DataSource.whoopExport,
          start: at(2026, 1, 3, 14),
          end: at(2026, 1, 3, 15, 5),
          activityName: 'Jiu Jitsu',
          strain: 11.8,
          hrZonePct: const [20, 30, 30, 15, 5],
        ),
      ],
      sleeps: [
        SleepRecord(
          source: DataSource.whoopExport,
          onset: at(2026, 1, 2, 18),
          wake: at(2026, 1, 3, 1, 45),
          isNap: false,
          asleepMin: 420,
        ),
      ],
      journal: [
        JournalAnswer(
          source: DataSource.whoopExport,
          day: DateTime.utc(2026, 1, 3),
          question: 'Took creatine?',
          answeredYes: true,
        ),
      ],
    );
    final w = (await db.watchWorkouts().first).single;
    expect(w.activityName, 'Jiu Jitsu');
    expect(w.hrZonePct, '20.0,30.0,30.0,15.0,5.0');
    expect((await db.watchMainSleeps().first).single.asleepMin, 420);

    final counts = await db.watchCounts().first;
    expect(counts.workouts, 1);
    expect(counts.sleeps, 1);
    expect(counts.journal, 1);
    expect(counts.cycles, 0);
  });

  test('dayKey pads months and days', () {
    expect(dayKey(DateTime.utc(2026, 3, 7)), '2026-03-07');
  });

  test('strap batches save once, even when the strap re-sends them', () async {
    StrapSample sample(int ts, int? hr) => StrapSample(
      deviceId: 'strap-1',
      tsEpoch: ts,
      hr: hr,
      rrMs: const [812, 798],
      accelX: 0.1,
      accelY: -0.2,
      accelZ: 0.97,
      layoutVersion: 24,
    );
    final raw = RawStrapRecord(
      deviceId: 'strap-1',
      key: 'abcd1234-96',
      packetType: 0x2F,
      receivedAt: DateTime.utc(2026, 10, 17),
      bytes: const [1, 2, 3],
      decoded: true,
      tsEpoch: 1000,
    );
    await db.saveStrapBatch([sample(1000, 60), sample(1001, null)], [raw]);
    await db.saveStrapBatch([sample(1000, 61)], [raw]); // re-sent batch

    final rows = await db.strapSamplesBetween(0, 5000);
    expect(rows.map((r) => r.tsEpoch), [1000, 1001]);
    expect(rows.first.hr, 61);
    expect(rows.first.rrMs, '812,798');
    expect(rows.last.hr, isNull);

    final cov = await db.watchStrapCoverage().first;
    expect(cov.count, 2);
    expect(cov.first, 1000);
    expect(cov.last, 1001);
  });
}
