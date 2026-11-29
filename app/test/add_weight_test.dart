import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/profile.dart';
import 'package:training_os/design/sand_add.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/add_weight.dart';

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
    bodyWeightSettle = const Duration(milliseconds: 10);
  });
  tearDown(() async {
    await unfollowWeightLog();
    await db.close();
    appNow = DateTime.now;
    profile.value = const ProfileData();
  });

  Future<void> page(WidgetTester t, void Function(int, double) onSaved) async {
    await t.pumpWidget(MaterialApp(
      theme: signalTheme(SignalColors.dark),
      home: Scaffold(body: AddWeightPage(db: db, onBack: () {}, onSaved: onSaved)),
    ));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
  }

  testWidgets('opens on the last number, no keyboard; Save writes it, the same weight too', (t) async {
    await t.runAsync(() => db.saveWeight(t0.subtract(const Duration(days: 6)), 76.4));
    int? id;
    double? kg;
    await page(t, (i, k) {
      id = i;
      kg = k;
    });
    expect(find.text('76.4'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(WeightRuler), findsOneWidget);
    expect(find.text('Last 76.4 kg on Tue'), findsOneWidget);
    await t.tap(find.text('Save'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(kg, 76.4);
    expect((await t.runAsync(() => db.weightsSince(DateTime(2000))))!, hasLength(2));
    expect(id, isNotNull);
  });

  testWidgets('− and + move 0.1 kg; a long-press opens the keypad and refuses 20 kg', (t) async {
    await t.runAsync(() => db.saveWeight(t0.subtract(const Duration(days: 1)), 76.4));
    await page(t, (_, _) {});
    await t.tap(find.byTooltip('Up 0.1 kg').evaluate().isEmpty ? find.bySemanticsLabel('Up 0.1 kg') : find.byTooltip('Up 0.1 kg'));
    await t.pump();
    expect(find.text('76.5'), findsOneWidget);
    await t.longPress(find.text('76.5'));
    await t.pump();
    expect(find.byType(TextField), findsOneWidget);
    await t.enterText(find.byType(TextField), '20');
    await t.tap(find.text('Set'));
    await t.pump();
    expect(find.text('Enter a weight from 30 to 250 kg'), findsOneWidget);
    await t.enterText(find.byType(TextField), '81,2');
    await t.tap(find.text('Set'));
    await t.pump();
    expect(find.text('81.2'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  test('Undo removes the entry and the profile weight returns to the previous one', () async {
    SharedPreferences.setMockInitialValues({'profile.weightKg': 76.4});
    await loadProfile();
    await followWeightLog(db);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    final id = await db.saveWeight(t0, 76.2);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(profile.value.weightKg, 76.2);
    await db.deleteWeight(id);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(profile.value.weightKg, 76.4);
    expect(await db.weightsSince(DateTime(2000)), hasLength(1));
  });

  test('the month line compares with the entry nearest 30 days ago', () {
    WeightRow w(int daysAgo, double kg, {bool carried = false}) =>
        WeightRow(id: 1, atUtc: t0.subtract(Duration(days: daysAgo)).millisecondsSinceEpoch ~/ 1000, kg: kg, carried: carried);
    expect(monthLine(76.4, [w(31, 76.7), w(10, 77)], t0), '0.3 kg down on the month');
    expect(monthLine(77.0, [w(29, 76.7)], t0), '0.3 kg up on the month');
    expect(monthLine(76.4, [w(5, 77)], t0), isNull);
    expect(monthLine(76.4, [w(30, 76.7, carried: true)], t0), isNull);
  });
}
