import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';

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

  group('NOOP export', () {
    // NOOP's "Export CSV": WHOOP's headers, UTC, and a trailing Source column.
    const cycles = 'Cycle start time,Cycle end time,Cycle timezone,Recovery score %,Resting heart rate (bpm),'
        'Heart rate variability (ms),Skin temp (celsius),Blood oxygen %,Day Strain,Energy burned (cal),'
        'Max HR (bpm),Average HR (bpm),Sleep onset,Wake onset,Source\n'
        '2026-11-01 22:00:00,2026-11-02 22:30:00,UTC+00:00,70,52,81,,,9.1,2300,160,70,2026-11-01 22:00:00,2026-11-02 06:00:00,whoop\n'
        '2026-11-02 22:30:00,2026-11-03 22:00:00,UTC+00:00,,53,77,,,,,,,2026-11-02 22:30:00,2026-11-03 06:10:00,noop (APPROXIMATE)\n';

    List<int> zipOf(Map<String, String> files) {
      final a = Archive();
      for (final MapEntry(:key, :value) in files.entries) {
        a.add(ArchiveFile.bytes(key, utf8.encode(value)));
      }
      return ZipEncoder().encode(a);
    }

    test('tags NOOP-computed rows by the Source column', () {
      final e = const WhoopExportImporter().parse(cyclesCsv: cycles);
      expect(e.cycles.map((c) => c.source), [DataSource.whoopExport, DataSource.noopExport]);
      expect(e.cycles.last.hrvMs, 77);
      expect(e.cycles.last.day, DateTime.utc(2026, 11, 3));
    });

    test('reads the CSVs inside a zip and ignores the rest', () {
      final zip = zipOf({
        'physiological_cycles.csv': cycles,
        'noop_metric_series.json': '{}',
        '__MACOSX/._physiological_cycles.csv': 'junk',
      });
      final f = readExportFiles({'noop-export-2026-11-30.zip': zip});
      expect(f.texts.keys, [WhoopFile.cycles]);
      expect(f.unknown, isEmpty);
      expect(f.parse().cycles, hasLength(2));
    });

    test('plain CSVs still work, and a stranger is reported', () {
      final f = readExportFiles({
        'physiological_cycles.csv': utf8.encode(cycles),
        'notes.csv': utf8.encode('a,b\n1,2\n'),
        'broken.zip': [1, 2, 3],
      });
      expect(f.texts.keys, [WhoopFile.cycles]);
      expect(f.unknown, ['notes.csv', 'broken.zip']);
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
