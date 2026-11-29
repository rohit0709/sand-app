import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/history.dart';
import 'package:training_os/design/sand_parts.dart' show VerdictBlock;
import 'package:training_os/design/sand_ui.dart' show PeriodHeader;

import 'support.dart';

void main() {
  testWidgets('a past day is rebuilt as it ended', (tester) async {
    final db = await seededDb(tester, 4);
    final dates = await tester.runAsync(() => daysWithNights(db));
    expect(dates, hasLength(4));
    final past = await tester.runAsync(() => loadDay(db, dates![1]));
    expect(past, isNotNull);
    expect(past!.isToday, isFalse);
    expect(dateOnly(past.tank.wake), dates![1]);
    // It ended at the next night's onset (or within 20 h of waking), never in the future.
    expect(past.end.isAfter(past.tank.wake), isTrue);
    expect(past.end.isAfter(appNow()), isFalse);
    expect(past.picture!.last.wake, past.tank.night.wake);
    await unmount(tester, db);
  });

  testWidgets('Today steps back a day, and back to today', (tester) async {
    final db = await seededDb(tester, 4);
    await pumpApp(tester, db, const Size(390, 2400), ThemeMode.dark);
    expect(find.text('Your day'), findsOneWidget);
    // Swipe the hero right for the day before.
    await tester.fling(find.byType(VerdictBlock).first, const Offset(300, 0), 1000);
    await settleWithDb(tester);
    expect(find.text('Latest'), findsWidgets);
    expect(
      find.textContaining('Reserve ended the day').evaluate().isNotEmpty || find.textContaining('Slept').evaluate().isNotEmpty,
      isTrue,
    );
    expectClean(tester, 'past day');
    await tester.tap(find.text('Latest'));
    await settleWithDb(tester);
    expect(find.text('Your day'), findsOneWidget);

    // The date opens the week; a day in it opens that day.
    await tester.tap(find.descendant(of: find.byType(PeriodHeader), matching: find.byType(Text)).first);
    await settleWithDb(tester);
    final yesterday = dateOnly(appNow()).subtract(const Duration(days: 1));
    await tester.tap(find.text('${yesterday.day}').first);
    await settleWithDb(tester);
    expect(find.text('Latest'), findsWidgets);
    await tester.tap(find.text('Latest'));
    await settleWithDb(tester);

    // Data › Calendar › a day.
    await tester.tap(find.text('Data').last);
    await settleWithDb(tester);
    await tester.tap(find.text('Any day or night'));
    await settleWithDb(tester);
    expectClean(tester, 'calendar');
    final dates = await tester.runAsync(() => daysWithNights(db));
    // The calendar opens on this month: early in a month, the nights are
    // all in the last one, so there is no day to tap.
    final today = dateOnly(appNow());
    final inMonth = [
      for (final x in dates!)
        if (x.month == today.month && x.isBefore(today)) x,
    ];
    if (inMonth.isNotEmpty) {
      await tester.tap(find.text('${inMonth.first.day}').first);
      await settleWithDb(tester);
      expect(find.text('Latest'), findsWidgets);
      expectClean(tester, 'day from calendar');
    }
    await unmount(tester, db);
  });
}
