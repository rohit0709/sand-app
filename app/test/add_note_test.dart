import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart' show Sex;
import 'package:store/store.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/profile.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/add_note.dart';

void main() {
  late AppDatabase db;
  final t0 = DateTime(2026, 10, 19, 8, 30);

  setUpAll(() async {
    final font = FontLoader('Geist')..addFont(rootBundle.load('assets/fonts/Geist.ttf'));
    await font.load();
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    appNow = () => t0;
  });
  tearDown(() async {
    await db.close();
    appNow = DateTime.now;
    profile.value = const ProfileData();
  });

  Future<void> wait(WidgetTester t) async {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pump();
  }

  Future<void> page(WidgetTester t, {DateTime? day, void Function(String, Future<void> Function())? onDone}) async {
    await t.pumpWidget(MaterialApp(
      theme: signalTheme(SignalColors.dark),
      home: Scaffold(body: SingleChildScrollView(child: AddNotePage(db: db, day: day, onBack: () {}, onDone: onDone ?? (_, _) {}))),
    ));
    await wait(t);
  }

  testWidgets('Period shows only when Body says female', (t) async {
    profile.value = const ProfileData(sex: Sex.male);
    await page(t);
    expect(find.text('Alcohol'), findsOneWidget);
    expect(find.text('Period'), findsNothing);
    profile.value = const ProfileData(sex: Sex.female);
    await t.pump();
    expect(find.text('Period'), findsOneWidget);
    profile.value = const ProfileData();
    await t.pump();
    expect(find.text('Period'), findsNothing);
  });

  testWidgets('before 12:00 it opens on last night; a chip saves at once; Undo restores the previous note', (t) async {
    await t.runAsync(() => db.saveDayNote('2026-10-19', NoteFor.night, {'Sick'}, ''));
    String? words;
    Future<void> Function()? undo;
    await page(t, onDone: (w, u) {
      words = w;
      undo = u;
    });
    expect(find.byType(TextField), findsOneWidget);
    await t.tap(find.text('Alcohol'));
    await wait(t);
    final saved = await t.runAsync(() => db.dayNote('2026-10-19', NoteFor.night));
    expect(saved!.tags, {'Sick', 'Alcohol'});
    expect(await t.runAsync(() => db.dayNote('2026-10-19', NoteFor.day)), isNull);
    await t.tap(find.text('Done'));
    await wait(t);
    expect(words, 'Noted for last night');
    await t.runAsync(() => undo!());
    expect((await t.runAsync(() => db.dayNote('2026-10-19', NoteFor.night)))!.tags, {'Sick'});
  });

  testWidgets('Undo with no earlier note removes it; a past day has no For and its own title', (t) async {
    Future<void> Function()? undo;
    await page(t, day: DateTime(2026, 10, 15), onDone: (_, u) => undo = u);
    expect(find.text('Note for Thu 15 Oct'), findsOneWidget);
    expect(find.text('Last night'), findsNothing);
    await t.tap(find.text('Travel'));
    await wait(t);
    expect((await t.runAsync(() => db.dayNote('2026-10-15', NoteFor.day)))!.tags, {'Travel'});
    await t.tap(find.text('Done'));
    await wait(t);
    await t.runAsync(() => undo!());
    expect(await t.runAsync(() => db.dayNote('2026-10-15', NoteFor.day)), isNull);
  });
}
