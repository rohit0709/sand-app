import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:training_os/design/components.dart' show BackLink;
import 'package:training_os/design/sand_add.dart' show AddButton;
import 'package:training_os/screens/training/session_screen.dart';
import 'package:training_os/screens/training/start_flow.dart' show StartingSession;

import 'support.dart';

Future<void> _openLifting(WidgetTester tester) async {
  await tester.tap(find.byType(AddButton));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Session'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Lifting'));
}

/// The session screen ticks and animates, so pump instead of settling.
Future<void> _run(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('Lifting in the + sheet closes the sheet and opens a live session', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await pumpApp(tester, db, const Size(393, 2400), ThemeMode.dark);
    await _openLifting(tester);
    await _run(tester);
    expect(find.byType(SessionScreen), findsOneWidget);
    expect(find.byType(AddButton), findsNothing, reason: 'no + during a session');
    final open = await tester.runAsync(() => db.watchTrainingSessions().first);
    expect(open!.where((s) => s.endUtc == null).map((s) => s.title), ['Lifting']);
    await unmount(tester, db);
  });

  // First start on a big database: repairs held it for 2 min, the sheet shut
  // and nothing seemed to happen (docs/design/widgets.md).
  testWidgets('a busy database does not hold the session page back', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await pumpApp(tester, db, const Size(393, 2400), ThemeMode.dark);
    final busy = Completer<void>();
    unawaited(db.transaction(() => busy.future));
    await _openLifting(tester);
    await _run(tester);
    expect(find.byType(StartingSession), findsOneWidget);
    expect(find.text('Starting'), findsOneWidget);
    expect(find.byType(SessionScreen), findsNothing);
    busy.complete();
    await _run(tester);
    expect(find.byType(SessionScreen), findsOneWidget);
    await unmount(tester, db);
  });

  testWidgets('leaving before the database is free leaves no session open', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await pumpApp(tester, db, const Size(393, 2400), ThemeMode.dark);
    final busy = Completer<void>();
    unawaited(db.transaction(() => busy.future));
    await _openLifting(tester);
    await _run(tester);
    await tester.tap(find.byType(BackLink).last);
    await _run(tester);
    busy.complete();
    await _run(tester);
    expect(await tester.runAsync(() => db.watchTrainingSessions().first), isEmpty);
    await unmount(tester, db);
  });
}
