import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:importers/importers.dart';
import 'package:store/store.dart';
import 'package:training_os/data/imported_days.dart';
import 'package:training_os/data/imported_nights.dart';

// docs/features/switching-from-whoop-noop.md
void main() {
  const header = 'Cycle start time,Cycle end time,Cycle timezone,Recovery score %,Resting heart rate (bpm),'
      'Heart rate variability (ms),Skin temp (celsius),Blood oxygen %,Day Strain,Energy burned (cal),'
      'Max HR (bpm),Average HR (bpm),Sleep onset,Wake onset,Source';
  const sleepHeader = 'Cycle start time,Cycle end time,Cycle timezone,Sleep onset,Wake onset,Respiratory rate (rpm),Nap,Source';

  test('a NOOP zip becomes seed nights, one per day, WHOOP rows first', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final cycles = [
      header,
      // 1 Nov: NOOP has both its copy of WHOOP's row and its own; WHOOP's wins.
      '2026-10-31 22:00:00,2026-11-01 22:00:00,UTC+00:00,70,52,80,,,,,,,2026-10-31 22:00:00,2026-11-01 06:00:00,whoop',
      '2026-10-31 22:05:00,2026-11-01 22:00:00,UTC+00:00,,55,60,,,,,,,2026-10-31 22:05:00,2026-11-01 06:00:00,noop (APPROXIMATE)',
      '2026-11-01 22:00:00,2026-11-02 22:00:00,UTC+00:00,,54,70,,,,,,,2026-11-01 22:00:00,2026-11-02 06:30:00,noop (APPROXIMATE)',
      // No HRV: skipped.
      '2026-11-02 22:00:00,2026-11-03 22:00:00,UTC+00:00,,54,,,,,,,,2026-11-02 22:00:00,2026-11-03 06:30:00,noop (APPROXIMATE)',
    ].join('\n');
    final sleeps = [
      sleepHeader,
      '2026-11-01 22:00:00,2026-11-02 22:00:00,UTC+00:00,2026-11-01 22:00:00,2026-11-02 06:30:00,14.5,false,noop (APPROXIMATE)',
    ].join('\n');
    final found = readExportFiles({'physiological_cycles.csv': utf8.encode(cycles), 'sleeps.csv': utf8.encode(sleeps)});
    final e = found.parse();
    await db.saveAll(cycles: e.cycles, sleeps: e.sleeps);

    final nights = await importedNights(db);
    expect(nights, hasLength(2));
    expect(nights.first.phys.lnRmssd, closeTo(math.log(80), 1e-9));
    expect(nights.first.phys.restingHr, 52);
    expect(nights.last.phys.breathing, 14.5);
    expect(nights.last.wake, DateTime.utc(2026, 11, 2, 6, 30).millisecondsSinceEpoch ~/ 1000);

    final first = DateTime.utc(2026, 11, 3, 7).millisecondsSinceEpoch ~/ 1000;
    expect(seedFor(nights, wake: first, firstWake: first, days: 60), hasLength(2));
    // SAND's first night is the 2 Nov night itself: it is not counted twice.
    final same = DateTime.utc(2026, 11, 2, 6, 40).millisecondsSinceEpoch ~/ 1000;
    expect(seedFor(nights, wake: same, firstWake: same, days: 60), hasLength(1));
    // Too old for the 60-day window.
    final later = first + 90 * 86400;
    expect(seedFor(nights, wake: later, firstWake: first, days: 60), isEmpty);
  });

  test('imported days for display: measured values, one per day, none from SAND\'s first day on', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final cycles = [
      header,
      '2026-10-31 22:00:00,2026-11-01 22:00:00,UTC+00:00,70,52,80,,,,,,,2026-10-31 22:00:00,2026-11-01 06:00:00,whoop',
      '2026-10-31 22:05:00,2026-11-01 22:00:00,UTC+00:00,,55,60,,,,,,,2026-10-31 22:05:00,2026-11-01 06:00:00,noop (APPROXIMATE)',
      '2026-11-02 22:00:00,2026-11-03 22:00:00,UTC+00:00,,54,,,,,,,,2026-11-02 22:00:00,2026-11-03 06:30:00,noop (APPROXIMATE)',
      '2026-11-04 22:00:00,2026-11-05 22:00:00,UTC+00:00,,50,90,,,,,,,2026-11-04 22:00:00,2026-11-05 06:30:00,noop (APPROXIMATE)',
    ].join('\n');
    final e = readExportFiles({'physiological_cycles.csv': utf8.encode(cycles)}).parse();
    await db.saveAll(cycles: e.cycles, sleeps: e.sleeps);

    final all = await importedDays(db);
    expect([for (final d in all) d.date.day], [1, 3, 5]);
    expect(all.first.fromWhoop, isTrue);
    expect(all.first.hrv, 80);
    // A day with resting HR but no HRV still shows what it has.
    expect(all[1].hrv, isNull);
    expect(all[1].restingHr, 54);

    expect(await importedDays(db, before: DateTime(2026, 11, 5)), hasLength(2));

    final s = importedSeries(all, (d) => d.hrv);
    expect(s.dates, hasLength(5));
    expect(s.values, [80, null, null, null, 90]);
  });
}
