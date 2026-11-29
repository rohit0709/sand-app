import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

void main() {
  const h0 = 1793404800; // 2026-10-31 00:00 UTC
  final t0 = DateTime.fromMillisecondsSinceEpoch(h0 * 1000);

  /// Every row of every table, by table, bytes and all.
  Future<Map<String, List<Map<String, Object?>>>> dump(AppDatabase db) async {
    final tables = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name")
        .get();
    return {
      for (final t in tables)
        t.read<String>('name'): [
          for (final r in await db.customSelect('SELECT * FROM "${t.read<String>('name')}"').get()) r.data,
        ],
    };
  }

  test('a version 14 database gains the log and notes and keeps every row as it was', () async {
    final dir = await Directory.systemTemp.createTemp('sand_store');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    // A version 14 database with data in the tables a phone actually fills.
    final old = AppDatabase(NativeDatabase(file));
    final program = await old.addProgram(name: 'Base', startDay: '2026-10-01');
    final planned = await old.addPlannedSession(PlannedSessionsCompanion.insert(
      programId: program,
      name: 'Upper A',
      sport: 'lift',
      schedule: '{"kind":"weekdays","days":[1],"at":"18:00"}',
    ));
    await old.addPlannedItem(PlannedItemsCompanion.insert(sessionId: planned, position: 0, title: 'Press', target: '{"kind":"done"}'));
    await old.saveAll(journal: [
      JournalAnswer(source: DataSource.whoopExport, day: DateTime(2026, 10, 30), question: 'Alcohol?', answeredYes: true, notes: 'one'),
    ]);
    await old.saveStrapBatch([
      for (var t = h0; t < h0 + 120; t++) StrapSample(deviceId: 'strap', tsEpoch: t, hr: 60, rrMs: const [], layoutVersion: 1),
    ], const []);
    await old.updateGaps(h0, h0 + 7200);
    await old.customStatement('DROP TABLE weight_entries');
    await old.customStatement('DROP TABLE day_notes');
    await old.customStatement('PRAGMA user_version = 14');
    final before = await dump(old);
    expect(before.keys, isNot(contains('weight_entries')));
    expect(before['journal_answers'], hasLength(1));
    expect(before['strap_minutes'], isNotEmpty);
    await old.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await db.latestWeight(), isNull, reason: 'opening runs the upgrade');
    final after = await dump(db);
    expect(after.keys.toSet().difference(before.keys.toSet()), {'weight_entries', 'day_notes'});
    for (final name in before.keys) {
      expect(after[name], before[name], reason: name);
    }

    // Both new tables work on the upgraded file.
    await db.saveWeight(t0, 76.4);
    await db.saveDayNote('2026-10-31', NoteFor.night, {'Alcohol'}, '');
    final v = await db.customSelect('PRAGMA user_version').getSingle();
    expect(v.data.values.first, db.schemaVersion);
    expect(db.schemaVersion, 15);
  });

  group('weight log', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('the latest entry is the newest weigh-in, whatever order they were saved', () async {
      await db.saveWeight(t0, 76.4);
      await db.saveWeight(t0.subtract(const Duration(days: 3)), 77);
      expect((await db.latestWeight())!.kg, 76.4);
      final same = await db.saveWeight(t0, 76.2);
      expect((await db.latestWeight())!.id, same, reason: 'the same second: the later save');
    });

    test('deleting the latest goes back to the one before, and the stream follows', () async {
      final seen = <double?>[];
      final sub = db.watchLatestWeight().listen((r) => seen.add(r?.kg));
      addTearDown(sub.cancel);
      await pumpEventQueue();
      await db.saveWeight(t0, 76.4);
      await pumpEventQueue();
      final id = await db.saveWeight(t0.add(const Duration(days: 1)), 76.2);
      await pumpEventQueue();
      await db.deleteWeight(id);
      await pumpEventQueue();
      expect(seen, [null, 76.4, 76.2, 76.4]);
    });

    test('weightsSince is oldest first, from the given moment on; carried is kept', () async {
      await db.saveWeight(t0.subtract(const Duration(days: 40)), 79, carried: true);
      await db.saveWeight(t0.add(const Duration(days: 1)), 76);
      await db.saveWeight(t0, 77);
      expect((await db.weightsSince(t0)).map((r) => r.kg), [77, 76]);
      expect((await db.weightsSince(t0.subtract(const Duration(days: 41)))).first.carried, isTrue);
    });
  });

  group('day notes', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('a day and its night are separate notes; saving replaces', () async {
      await db.saveDayNote('2026-10-31', NoteFor.night, {'Alcohol'}, '');
      await db.saveDayNote('2026-10-31', NoteFor.day, {'Travel', 'Sick'}, '  long drive ');
      await db.saveDayNote('2026-10-31', NoteFor.night, {'Alcohol', 'Late coffee'}, '');
      final night = await db.dayNote('2026-10-31', NoteFor.night);
      expect(night!.tags, {'Alcohol', 'Late coffee'});
      final day = await db.dayNote('2026-10-31', NoteFor.day);
      expect(day!.tags, {'Sick', 'Travel'});
      expect(day.note, 'long drive');
      expect(await db.dayNote('2026-10-30', NoteFor.day), isNull);
    });

    test('nothing left in a note removes it', () async {
      await db.saveDayNote('2026-10-31', NoteFor.day, {'Sick'}, '');
      await db.saveDayNote('2026-10-31', NoteFor.day, const {}, '   ');
      expect(await db.dayNote('2026-10-31', NoteFor.day), isNull);
    });

    test('watchDayNotes takes both ends of the range, oldest first, and updates', () async {
      await db.saveDayNote('2026-10-29', NoteFor.day, {'Sick'}, '');
      await db.saveDayNote('2026-10-30', NoteFor.night, {'Sick'}, '');
      await db.saveDayNote('2026-10-30', NoteFor.day, {'Sick'}, '');
      await db.saveDayNote('2026-10-31', NoteFor.day, {'Sick'}, '');
      await db.saveDayNote('2026-11-01', NoteFor.day, {'Sick'}, '');
      final watch = db.watchDayNotes('2026-10-30', '2026-10-31');
      final first = await watch.first;
      expect(first.map((n) => (n.day, n.forWhat)), [
        ('2026-10-30', NoteFor.day),
        ('2026-10-30', NoteFor.night),
        ('2026-10-31', NoteFor.day),
      ]);
      expect(watch, emitsInOrder([hasLength(3), hasLength(2)]));
      await pumpEventQueue();
      await db.saveDayNote('2026-10-31', NoteFor.day, const {}, '');
    });

    test('tags are stored sorted, so the same tags read the same', () async {
      await db.saveDayNote('2026-10-31', NoteFor.day, {'Travel', 'Alcohol'}, '');
      final raw = await db.customSelect('SELECT tags FROM day_notes WHERE day = ?', variables: [Variable('2026-10-31')]).getSingle();
      expect(raw.read<String>('tags'), '["Alcohol","Travel"]');
    });
  });
}
