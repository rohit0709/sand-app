import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:training_os/design/components.dart' show BackLink;
import 'package:training_os/design/sand_add.dart' show AddButton;
import 'package:training_os/design/sand_dashboard.dart' show DashCard;
import 'package:training_os/design/sand_day.dart' show TonightCard;
import 'package:training_os/design/sand_icons.dart';

import 'support.dart';

/// Phone widths to check for overflow: small (iPhone SE) and large. Tall so
/// lazily built lists build every row.
const sizes = {'small': Size(375, 2400), 'large': Size(430, 2400)};

Future<void> openAndBack(WidgetTester tester, Finder target, String expectOnPage) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await settleWithDb(tester);
  expect(find.text(expectOnPage), findsWidgets, reason: expectOnPage);
  expectClean(tester, expectOnPage);
  await tester.tap(find.byType(BackLink).last);
  await tester.pumpAndSettle();
}

void main() {
  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final mode in [ThemeMode.dark, ThemeMode.light]) {
      testWidgets('no data yet: every tab is honest and renders cleanly ($name, ${mode.name})', (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        await pumpApp(tester, db, size, mode);
        // No strap paired in tests: pairing comes first, with its button.
        expect(find.text('Pair your strap, then wear it tonight.'), findsOneWidget);
        expect(find.text('Pair your strap'), findsOneWidget);
        expectClean(tester, 'Today');
        for (final tab in ['Sleep', 'Activity', 'Nutrition', 'Data', 'Today']) {
          await tester.tap(find.text(tab).last);
          await settleWithDb(tester);
          expectClean(tester, '$tab tab');
          expect(find.byType(AddButton), findsOneWidget, reason: 'the + sits beside the tab bar on $tab');
        }
        // The + opens the add sheet above the tab bar, and × closes it.
        await tester.tap(find.byType(AddButton));
        await tester.pumpAndSettle();
        expect(find.text('Weight'), findsOneWidget);
        expect(find.text('Any sport'), findsOneWidget);
        expect(find.text('Set up'), findsOneWidget);
        expect(find.text('Nutrition'), findsWidgets, reason: 'the tab bar stays visible');
        expectClean(tester, 'Add sheet');
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        // You opens from Today's header.
        await tester.tap(find.byIcon(SandIcons.you));
        await settleWithDb(tester);
        await openAndBack(tester, find.text('Body'), 'Measurements');
        await unmount(tester, db);
      });
    }
  }

  testWidgets('one night: home shows the night and that Reserve is still learning', (tester) async {
    final db = await seededDb(tester, 1);
    await pumpApp(tester, db, sizes['small']!, ThemeMode.dark);
    expect(find.textContaining('learning your normal'), findsWidgets);
    expect(find.textContaining('Reserve starts in'), findsWidgets);
    expect(find.text('Your day'), findsOneWidget);
    expectClean(tester, 'Today, one night');
    // Waking is the first moment of the day.
    expect(find.text('Woke up'), findsOneWidget);
    await unmount(tester, db);
  });

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    testWidgets('eight nights: hero, timeline and every dashboard card open their Reading (${mode.name})', (tester) async {
      final db = await seededDb(tester, 8);
      await pumpApp(tester, db, sizes['small']!, mode);
      expect(find.text('Reserve now'), findsWidgets);
      expect(find.byWidgetPredicate((w) => w is Text && RegExp(r'^(Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day \d+ ').hasMatch(w.data ?? '')), findsOneWidget);
      expect(find.text('Your day'), findsOneWidget);
      expectClean(tester, 'Today, measured');

      await openAndBack(tester, find.text('Reserve now').first, 'Where it went');

      // The tiles open their Readings.
      await openAndBack(tester, find.widgetWithText(DashCard, 'Load'), 'Heart-rate zones');
      // Stress shows only once it has data.
      if (find.widgetWithText(DashCard, 'Stress').evaluate().isNotEmpty) {
        await openAndBack(tester, find.widgetWithText(DashCard, 'Stress'), 'Stress today');
      }

      await tester.tap(find.text('Activity').last);
      await settleWithDb(tester);
      expect(find.text('This week'), findsWidgets);
      expectClean(tester, 'Activity, measured');

      await tester.tap(find.text('Sleep').last);
      await settleWithDb(tester);
      expectClean(tester, 'Sleep, morning');
      // Every card opens its own Reading.
      for (final (card, onPage) in [
        ('The night', 'What stands out'),
        ('When you sleep', 'What stands out'),
        ('HRV', 'What stands out'),
        ('Resting heart rate', 'What stands out'),
        ('Breathing', 'What stands out'),
      ]) {
        await openAndBack(tester, find.text(card).last, onPage);
      }
      await tester.ensureVisible(find.byType(TonightCard));
      await openAndBack(tester, find.byType(TonightCard), 'Tonight');

      await tester.tap(find.text('Nutrition').last);
      await settleWithDb(tester);
      expect(find.text('Add your body'), findsOneWidget);
      expect(find.text('Eating today'), findsOneWidget);
      expectClean(tester, 'Nutrition, no body');

      await tester.tap(find.text('Data').last);
      await settleWithDb(tester);
      expectClean(tester, 'Data, measured');
      expect(find.text('Your sports history is building.'), findsOneWidget);
      await tester.ensureVisible(find.text('Weight'));
      await openAndBack(tester, find.text('Weight'), 'Body');
      await tester.ensureVisible(find.text('How accurate SAND is'));
      await openAndBack(tester, find.text('How accurate SAND is'), 'Recognising activities');
      // Explore opens from the header's Compare, its one entry.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compare'));
      await settleWithDb(tester);
      for (final m in ['Sleep', 'HRV', 'Resting HR', 'Breathing', 'Overnight refill', 'Efficiency']) {
        await tester.ensureVisible(find.text(m).first);
        await tester.tap(find.text(m).first);
        await tester.pumpAndSettle();
        expectClean(tester, 'Explore $m');
      }
      await unmount(tester, db);
    });
  }
}
