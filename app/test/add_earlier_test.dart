import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart' show ActivityKind, DetectedActivity;
import 'package:store/store.dart';
import 'package:training_os/data/add_suggestion.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/tank.dart' show LoadBout;
import 'package:training_os/data/training.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/add_earlier.dart';

int _utc(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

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
  });

  Future<void> wait(WidgetTester t) async {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
  }

  Future<void> flow(WidgetTester t, {required bool hasStrap, List<LoadBout> bouts = const [], required void Function(EarlierAdded) onAdded}) async {
    t.view.physicalSize = const Size(393 * 3, 1000 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: signalTheme(SignalColors.light),
      home: Scaffold(
        body: SingleChildScrollView(child: AddEarlierFlow(db: db, bouts: bouts, hasStrap: hasStrap, onBack: () {}, onAdded: onAdded)),
      ),
    ));
    await wait(t);
  }

  test('effort is asked with no strap, or when the time falls in a gap', () {
    final gap = StrapGap(start: DateTime(2026, 10, 19, 10), end: DateTime(2026, 10, 19, 12), cause: GapCause.flat);
    DateTime at(int h) => DateTime(2026, 10, 19, h);
    expect(needsEffort(hasStrap: false, start: at(7), end: at(8), gaps: const []), isTrue);
    expect(needsEffort(hasStrap: true, start: at(11), end: at(13), gaps: [gap]), isTrue);
    expect(needsEffort(hasStrap: true, start: at(7), end: at(8), gaps: [gap]), isFalse);
  });

  testWidgets('a session added in a gap is saved with its effort and has no cost, so no Load', (t) async {
    EarlierAdded? added;
    await flow(t, hasStrap: false, onAdded: (a) => added = a);
    expect(find.text('Done earlier'), findsOneWidget);
    await t.tap(find.text('BJJ'));
    await wait(t);
    expect(find.text('The strap found'), findsNothing, reason: 'no strap, no activity list');
    await t.tap(find.text('Next'));
    await wait(t);
    expect(find.text('How hard was it?'), findsOneWidget);
    await t.tap(find.text('7'));
    await wait(t);
    await t.tap(find.text('Add'));
    await wait(t);
    expect(added!.words, 'Added BJJ · 07:30–08:30');
    final s = (await t.runAsync(() => db.allTrainingSessions()))!.single;
    expect(s.sport, 'bjj');
    expect(s.rpe, 7);
    expect(s.endUtc, _utc(t0));
    expect(await t.runAsync(() => sessionCost(db, s)), isNull, reason: 'no heart data: "not measured", never an estimate');
    await t.runAsync(added!.undo);
    expect(await t.runAsync(() => db.allTrainingSessions()), isEmpty);
  });

  testWidgets('a picked strap activity keeps its points and is confirmed; effort is not asked', (t) async {
    final s = _utc(DateTime(2026, 10, 18, 17, 10));
    final bout = LoadBout(DetectedActivity(
      start: s, end: s + 52 * 60, kind: ActivityKind.continuous, impulse: 30,
      meanHr: 140, peakHr: 165, activeMinutes: 52, movement: 9, labelledByPhone: false,
    ));
    EarlierAdded? added;
    await flow(t, hasStrap: true, bouts: [bout], onAdded: (a) => added = a);
    await t.tap(find.text('Run'));
    await wait(t);
    final line = boutLine(bout, t0);
    expect(line, 'Yesterday 17:10–18:02 · 52 min · ${ptsWord(bout.points.round())}');
    await t.tap(find.text(line));
    await wait(t);
    expect(added!.words, 'Added Run · 17:10–18:02 · ${ptsWord(bout.points.round())}');
    final session = (await t.runAsync(() => db.allTrainingSessions()))!.single;
    expect(session.startUtc, s);
    expect(session.rpe, isNull);
    final labels = (await t.runAsync(() => db.allActivityLabels()))!;
    expect(labels.single.startUtc, s);
    expect(labels.single.label, 'run');
  });

  test('one point reads "1 pt"', () {
    expect(ptsWord(1), '1 pt');
    expect(ptsWord(3), '3 pts');
  });
}
