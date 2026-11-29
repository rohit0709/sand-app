import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';
import 'package:drift/drift.dart' show Value;
import 'package:training_os/data/program_import.dart';
import 'package:training_os/data/training.dart';


/// A small week-by-week plan in the converter's format.
final _spec = ProgramSpec({
  'format': 'sand-program-1',
  'programs': [
    {
      'name': 'Test plan',
      'goal': 'Stronger',
      'weeks': 4,
      'startDay': '2026-10-12',
      'notes': 'Rest 2 to 3 min on heavy lifts.',
      'sessions': [
        {
          'name': 'Lower',
          'sport': 'lift',
          'schedule': {'kind': 'weekdays', 'days': [1]},
          'items': [
            {
              'title': 'Deadlift',
              'exerciseId': 'Barbell_Deadlift',
              'tip': 'Reset every rep.',
              'byWeek': [
                {'kind': 'sets', 'sets': 4, 'reps': 5, 'rpe': 7, 'cue': 'RPE 7'},
                {'kind': 'sets', 'sets': 4, 'reps': 4, 'rpe': 7.5, 'cue': 'RPE 7.5'},
                {'kind': 'sets', 'sets': 4, 'reps': 3, 'rpe': 8, 'cue': 'RPE 8'},
                {'kind': 'sets', 'sets': 2, 'reps': 3, 'rpe': 6, 'cue': 'RPE 6'},
              ],
            },
            {
              'title': 'Jump test',
              'exerciseId': null,
              'tip': '',
              'byWeek': [
                {'kind': 'done'},
                null,
                null,
                {'kind': 'done'},
              ],
            },
          ],
        },
      ],
    },
  ],
});

void main() {
  testWidgets('a week-by-week plan imports, starts each week at its own target, and stays editable', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final ids = await tester.runAsync(() => importProgram(db, _spec));
    final pid = ids!.single;
    final p = await tester.runAsync(() => db.programById(pid));
    expect(p!.notes, contains('Rest 2 to 3'));
    final session = (await tester.runAsync(() => db.sessionsOf(pid)))!.single;

    // Week 2 (Mon 19 Oct): 4 × 4 deadlifts, no jump test.
    final w2 = await tester.runAsync(() => startSession(db, planned: session, start: DateTime(2026, 10, 19, 18)));
    final sets2 = (await tester.runAsync(() => db.setsOf(w2!)))!;
    expect(sets2.where((s) => s.title == 'Deadlift').length, 4);
    expect(sets2.first.reps, 4);
    expect(sets2.any((s) => s.title == 'Jump test'), isFalse);

    // Week 4: deload 2 × 3 and the test is back.
    final w4 = await tester.runAsync(() => startSession(db, planned: session, start: DateTime(2026, 11, 2, 18)));
    final sets4 = (await tester.runAsync(() => db.setsOf(w4!)))!;
    expect(sets4.where((s) => s.title == 'Deadlift').length, 2);
    expect(sets4.any((s) => s.title == 'Jump test'), isTrue);

    // Edit week 2 to 5 sets: the next week-2 session follows the edit.
    final item = (await tester.runAsync(() => db.itemsOf(session.id)))!.first;
    final weeks = byWeekOf(item)!;
    weeks[1] = const Target(kind: TargetKind.sets, sets: 5, reps: 4, cue: 'RPE 7.5');
    await tester.runAsync(() => db.updatePlannedItem(
        PlannedItemsCompanion(id: Value(item.id), byWeek: Value(jsonEncode([for (final w in weeks) w?.toJson()])))));
    final again = await tester.runAsync(() => startSession(db, planned: session, start: DateTime(2026, 10, 19, 19)));
    expect((await tester.runAsync(() => db.setsOf(again!)))!.where((s) => s.title == 'Deadlift').length, 5);

    // Duplicating copies the weeks.
    final copy = await tester.runAsync(() => duplicateProgram(db, pid));
    final copyItems = (await tester.runAsync(() async => db.itemsOf((await db.sessionsOf(copy!)).single.id)))!;
    expect(byWeekOf(copyItems.first)![1]!.sets, 5);
    await tester.runAsync(db.close);
  });

  test('the converter output (if present) parses', () {
    final f = File('assets/programs/bjj_sc_v3.json');
    if (!f.existsSync()) return;
    final spec = ProgramSpec.parse(f.readAsStringSync());
    expect(spec, isNotNull);
    expect(spec!.programs.first['weeks'], 12);
  });
}
