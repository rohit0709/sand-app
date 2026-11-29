import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_lift.dart';
import 'package:training_os/design/signal.dart';

import 'support.dart';

Widget _frame(Widget child, {bool dark = false, double scale = 1}) => MaterialApp(
  theme: signalTheme(dark ? SignalColors.dark : SignalColors.light),
  home: MediaQuery(
    data: MediaQueryData(size: const Size(393, 852), textScaler: TextScaler.linear(scale)),
    child: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: Align(alignment: Alignment.topLeft, child: child))),
  ),
);

Widget _rest({VoidCallback? onUndo, RestTone tone = RestTone.best}) => RestPanel(
  secondsLeft: 72,
  secondsTotal: 120,
  title: 'Better than last time',
  tone: tone,
  sub: 'Set 2 · 80 kg × 8',
  onUndo: onUndo,
  heartRate: const [150, 146, 141, 137, 133, 130, 128],
  bpm: 128,
  onAdd30: () {},
  onSkip: () {},
  next: 'Next · set 3 · 80 kg × 8',
);

void main() {
  testWidgets('rep row logs the tapped number and marks PRs', (t) async {
    final logged = <int>[];
    await t.pumpWidget(_frame(RepRow(target: 8, lastTime: 7, prs: const {9, 10}, onLog: logged.add), scale: 1));
    await t.pump(const Duration(milliseconds: 1200));
    expect(find.text('PR'), findsNWidgets(2));
    await t.tap(find.text('6'));
    expect(logged, [6]);
    await t.tap(find.text('8'));
    expect(logged, [6, 8]);
  });

  testWidgets('rep row opens centred on the target and recentres', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Widget row(int target) => _frame(RepRow(target: target, prs: const {}, onLog: (_) {}));
    await t.pumpWidget(row(20));
    await t.pump(const Duration(milliseconds: 1200));
    expect(find.text('20'), findsOneWidget);
    await t.pumpWidget(row(3));
    await t.pump(const Duration(milliseconds: 1500));
    expect(find.text('3'), findsOneWidget);
    expect(t.getCenter(find.text('3')).dx, closeTo(196.5, 3));
  });

  testWidgets('set dots: a done dot fixes, others do nothing', (t) async {
    final fixed = <int>[];
    await t.pumpWidget(_frame(SetDots(planned: 4, done: 2, onFix: fixed.add)));
    await t.tap(find.byKey(const ValueKey('set-dot-0')));
    expect(fixed, [0]);
    await t.tap(find.byKey(const ValueKey('set-dot-2')));
    await t.tap(find.byKey(const ValueKey('set-dot-3')));
    expect(fixed, [0]);
  });

  testWidgets('rest panel shows feedback and Undo works', (t) async {
    var undone = 0;
    await t.pumpWidget(_frame(_rest(onUndo: () => undone++)));
    await t.pump(const Duration(milliseconds: 700));
    expect(find.text('Better than last time'), findsOneWidget);
    expect(find.text('Set 2 · 80 kg × 8'), findsOneWidget);
    expect(find.text('1:12'), findsOneWidget);
    expect(find.text('128 bpm · settling'), findsOneWidget);
    await t.tap(find.text('Undo'));
    expect(undone, 1);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('hold ring shows the countdown number', (t) async {
    await t.pumpWidget(_frame(const HoldRing(seconds: 0, target: 45, countdown: 3)));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('hold ring shows the clock, then the target', (t) async {
    await t.pumpWidget(_frame(const HoldRing(seconds: 32, target: 45, lastText: 'Last time 40 s · best 45 s')));
    expect(find.text('0:32'), findsOneWidget);
    expect(find.text('of 0:45'), findsOneWidget);
    await t.pumpWidget(_frame(const HoldRing(seconds: 45, target: 45, lastText: 'Last time 40 s · best 45 s')));
    await t.pump(const Duration(milliseconds: 900));
    expect(find.textContaining('Target hit'), findsOneWidget);
  });

  final parts = <String, Widget Function()>{
    'rep row': () => RepRow(target: 8, lastTime: 7, prs: const {9, 10}, onLog: (_) {}),
    'rep row, hold': () => RepRow(target: 45, min: 5, max: 150, step: 5, prs: const {}, onLog: (_) {}, label: 'Seconds held'),
    'set dots': () => SetDots(planned: 4, done: 2, fixing: 0, fresh: 1, onFix: (_) {}),
    'set dots, extra': () => SetDots(planned: 3, done: 4, onFix: (_) {}),
    'session line': () => const SessionLine(planned: [4, 3, 3], done: [4, 1, 0], currentExercise: 1, fresh: (1, 0)),
    'chips': () => Wrap(
      spacing: 8,
      children: [
        TargetChip(tone: LiftChipTone.good, text: '✓ On target', onTap: () {}),
        const TargetChip(tone: LiftChipTone.over, text: '+5 kg over target'),
        const TargetChip(tone: LiftChipTone.neutral, text: '2.5 kg under last time'),
        TargetChip(tone: LiftChipTone.outline, text: 'Load target 80 kg', onTap: () {}),
      ],
    ),
    'badge': () => const Row(children: [SetCheckBadge(best: false), SetCheckBadge(best: true)]),
    'glow': () => const SizedBox(
      width: 340,
      height: 300,
      child: CardGlow(flash: true, child: Center(child: Text('Back squat'))),
    ),
    'rest, best': () => _rest(onUndo: () {}),
    'rest, same': () => _rest(tone: RestTone.same),
    'hold ring': () => const HoldRing(seconds: 32, target: 45, lastText: 'Last time 40 s · best 45 s'),
    'hold ring, countdown': () => const HoldRing(seconds: 0, target: 45, countdown: 2),
    'hold ring, hit': () => const HoldRing(seconds: 47, target: 45),
  };

  for (final dark in [false, true]) {
    for (final scale in [1.0, 1.5]) {
      for (final e in parts.entries) {
        testWidgets('${e.key} ${dark ? 'dark' : 'light'} x$scale is clean', (t) async {
          t.view.physicalSize = const Size(393, 852);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(_frame(e.value(), dark: dark, scale: scale));
          await t.pump(const Duration(milliseconds: 1200));
          expectClean(t, e.key);
          await t.pump(const Duration(milliseconds: 600));
          expectClean(t, e.key);
        });
      }
    }
  }

  testWidgets('Reduce Motion: parts show their final state at once', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(_frame(_rest(onUndo: () {})));
    expect(find.text('Better than last time'), findsOneWidget);
    await t.pumpAndSettle();
  });
}
