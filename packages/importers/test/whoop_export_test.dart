import 'dart:io';

import 'package:importers/importers.dart';
import 'package:model/model.dart';
import 'package:test/test.dart';

String fixture(String name) => File('test/fixtures/$name').readAsStringSync();

void main() {
  group('parseCsv', () {
    test('handles quotes, escaped quotes, commas and CRLF', () {
      final rows = parseCsv('a,"b,c","say ""hi"""\r\n1,2,3\r\n\r\n');
      expect(rows, [
        ['a', 'b,c', 'say "hi"'],
        ['1', '2', '3'],
      ]);
    });

    test('strips a byte-order mark', () {
      expect(parseCsv('﻿x,y\n'), [
        ['x', 'y'],
      ]);
    });
  });

  group('time helpers', () {
    test('parses UTC offsets', () {
      expect(parseUtcOffset('UTC+05:30'), const Duration(hours: 5, minutes: 30));
      expect(parseUtcOffset('UTC-04:00'), const Duration(hours: -4));
      expect(parseUtcOffset('UTC'), Duration.zero);
      expect(parseUtcOffset('nonsense'), isNull);
    });

    test('converts wall-clock time to an exact instant', () {
      final t = parseLocal('2026-01-03 07:15:00', const Duration(hours: 5, minutes: 30))!;
      expect(t.utc, DateTime.utc(2026, 1, 3, 1, 45));
      expect(t.wallClock, DateTime.utc(2026, 1, 3, 7, 15));
    });

    test('evening sleep onset belongs to the next morning', () {
      final evening = parseLocal('2026-01-02 23:30:00', Duration.zero)!;
      final afterMidnight = parseLocal('2026-01-03 00:45:00', Duration.zero)!;
      expect(cycleDay(evening), DateTime.utc(2026, 1, 3));
      expect(cycleDay(afterMidnight), DateTime.utc(2026, 1, 3));
    });
  });

  group('WhoopExportImporter', () {
    const importer = WhoopExportImporter();

    test('detects each file from its header', () {
      expect(WhoopExportImporter.detect(fixture('cycles.csv')), WhoopFile.cycles);
      expect(WhoopExportImporter.detect(fixture('sleeps.csv')), WhoopFile.sleeps);
      expect(WhoopExportImporter.detect(fixture('workouts.csv')), WhoopFile.workouts);
      expect(WhoopExportImporter.detect(fixture('journal.csv')), WhoopFile.journal);
      expect(WhoopExportImporter.detect('foo,bar\n1,2'), isNull);
    });

    test('reads cycles, using wake time for the day and keeping empty scores null', () {
      final export = importer.parse(cyclesCsv: fixture('cycles.csv'));
      expect(export.cycles, hasLength(2));
      final full = export.cycles.first;
      expect(full.source, DataSource.whoopExport);
      expect(full.day, DateTime.utc(2026, 1, 3));
      expect(full.recoveryPct, 66);
      expect(full.hrvMs, 80);
      expect(full.dayStrain, 12.4);

      final noRecovery = export.cycles.last;
      expect(noRecovery.recoveryPct, isNull);
      expect(noRecovery.day, DateTime.utc(2026, 1, 2));
      expect(noRecovery.start.offset, const Duration(hours: -4));
    });

    test('reads sleeps and naps', () {
      final export = importer.parse(sleepsCsv: fixture('sleeps.csv'));
      expect(export.sleeps, hasLength(2));
      expect(export.sleeps.first.isNap, isFalse);
      expect(export.sleeps.first.asleepMin, 420);
      expect(export.sleeps.last.isNap, isTrue);
      expect(export.sleeps.last.performancePct, isNull);
    });

    test('reads workouts with zones', () {
      final w = importer.parse(workoutsCsv: fixture('workouts.csv')).workouts.single;
      expect(w.activityName, 'Jiu Jitsu');
      expect(w.duration, const Duration(minutes: 65));
      expect(w.hrZonePct, [20, 30, 30, 15, 5]);
      expect(w.strain, 11.8);
    });

    test('reads journal answers including quoted commas', () {
      final j = importer.parse(journalCsv: fixture('journal.csv')).journal;
      expect(j, hasLength(2));
      expect(j.first.answeredYes, isTrue);
      expect(j.last.question, 'Feeling sick, or ill?');
      expect(j.last.notes, 'sore throat, mild');
      expect(j.last.day, DateTime.utc(2026, 1, 3));
    });
  });

  // Runs only on a machine that has the real export in reference/.
  final real = Directory('../../reference/my_whoop_data_2026_10_14');
  test(
    'parses the real export without losing rows',
    () {
      String read(String n) => File('${real.path}/$n').readAsStringSync();
      final e = const WhoopExportImporter().parse(
        cyclesCsv: read('physiological_cycles.csv'),
        sleepsCsv: read('sleeps.csv'),
        workoutsCsv: read('workouts.csv'),
        journalCsv: read('journal_entries.csv'),
      );
      expect(e.cycles, hasLength(889));
      expect(e.sleeps, hasLength(978));
      expect(e.workouts, hasLength(706));
      // 56 of the 6,361 journal answers in this export have no cycle and no
      // date at all, so they cannot be placed on a day and are skipped.
      expect(e.journal, hasLength(6305));
      expect(e.skippedRows, 56);
    },
    skip: real.existsSync() ? false : 'real WHOOP export not present',
  );
}
