import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:training_os/app.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/design/sand_opening.dart';
import 'package:training_os/screens/opening.dart';

import 'support.dart';

/// Runs the opening from a cold start: database reads land in real time,
/// frames are pumped in fake time.
Future<void> _open(WidgetTester tester, db) async {
  tester.view.physicalSize = const Size(393, 852) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  appearance.value = ThemeMode.dark;
  await tester.pumpWidget(TrainingOsApp(db: db));
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _play(WidgetTester tester, Duration length) async {
  for (var t = Duration.zero; t < length; t += const Duration(milliseconds: 50)) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('the first open after waking pours the refill, once', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = await seededDb(tester, 8);

    await _open(tester, db);
    await _play(tester, const Duration(milliseconds: 600));
    expect(find.text('Reserve'), findsOneWidget, reason: 'the refill is pouring');
    await _play(tester, const Duration(seconds: 3));
    expect(find.text('Reserve'), findsNothing);
    expect(find.text('Reserve now'), findsWidgets);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('refillShownFor'), isNotNull);
    expectClean(tester, 'refill');

    // Opened again the same morning: First light, no refill.
    await tester.pumpWidget(const SizedBox());
    await _open(tester, db);
    await _play(tester, const Duration(milliseconds: 600));
    expect(find.text('Reserve'), findsNothing);
    expect(find.byType(OpeningStage), findsOneWidget);
    await _play(tester, const Duration(seconds: 2));
    expect(find.text('Reserve now'), findsWidgets);
    expectClean(tester, 'first light');
    await unmount(tester, db);
  });

  testWidgets('a long return plays First light; a quick switch plays nothing', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = await seededDb(tester, 8);
    await _open(tester, db);
    await _play(tester, const Duration(seconds: 4)); // this morning's refill
    final reveal = tester.widget<OpeningScope>(find.byType(OpeningScope)).opening.reveal;
    expect(reveal.value, 1);

    Future<void> away(Duration d) async {
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      final back = appNow().add(d);
      appNow = () => back;
      for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await tester.pump(); // the first frame starts the clock
      await tester.pump(const Duration(milliseconds: 100));
    }

    await away(const Duration(minutes: 5));
    expect(reveal.value, 1, reason: 'a quick switch leaves the page as it was');

    await away(const Duration(minutes: 45));
    expect(reveal.value, lessThan(1), reason: 'the page dips out, then arrives');
    await _play(tester, const Duration(seconds: 2));
    expect(reveal.value, 1);
    expect(find.text('Reserve'), findsNothing, reason: 'the refill plays once a morning');
    expectClean(tester, 'return');
    await unmount(tester, db);
  });

  testWidgets('a morning that becomes due on another tab pours when Today comes forward', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = await seededDb(tester, 8);
    await _open(tester, db);
    await _play(tester, const Duration(seconds: 4)); // this morning's refill

    await tester.tap(find.text('Sleep'));
    await _play(tester, const Duration(milliseconds: 500));
    // As if a new morning had been calculated meanwhile.
    await (await SharedPreferences.getInstance()).remove('refillShownFor');
    await _play(tester, const Duration(milliseconds: 500));
    expect(find.text('Reserve'), findsNothing, reason: 'not while on Sleep');

    await tester.tap(find.text('Today'));
    await tester.pump();
    await _play(tester, const Duration(milliseconds: 800));
    expect(find.text('Reserve'), findsOneWidget, reason: 'the refill is pouring');
    await _play(tester, const Duration(seconds: 3));
    expect(find.text('Reserve now'), findsWidgets);
    expectClean(tester, 'refill on Today');
    await unmount(tester, db);
  });
}
