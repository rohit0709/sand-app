import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_lift_equipment.dart';
import 'package:training_os/design/signal.dart';

import 'support.dart';

Widget _frame(Widget child, SignalColors c, {double width = 361}) => MaterialApp(
  theme: signalTheme(c),
  home: Scaffold(
    body: SingleChildScrollView(
      child: Center(child: SizedBox(width: width, child: child)),
    ),
  ),
);

void main() {
  testWidgets('BarLoad shows the load line and label', (t) async {
    await t.pumpWidget(_frame(BarLoad(bar: 20, perSide: const [25, 5], onBarTap: () {}, onTakeOff: () {}), SignalColors.dark));
    await t.pumpAndSettle();
    expect(find.text('25 + 5 each side'), findsOneWidget);
    expect(find.bySemanticsLabel('Bar 20 kg with 25 + 5 each side'), findsOneWidget);
    await t.pumpWidget(_frame(BarLoad(bar: 20, perSide: const [], onBarTap: () {}, onTakeOff: () {}), SignalColors.dark));
    await t.pumpAndSettle();
    expect(find.text('Empty bar'), findsOneWidget);
  });

  testWidgets('BarLoad taps: plates take off, shaft cycles the bar', (t) async {
    var off = 0, bar = 0;
    await t.pumpWidget(_frame(BarLoad(bar: 20, perSide: const [25, 5], onBarTap: () => bar++, onTakeOff: () => off++), SignalColors.light));
    await t.pumpAndSettle();
    final o = t.getTopLeft(find.byType(BarLoad));
    await t.tapAt(o + const Offset(140, 100));
    expect([off, bar], [1, 0]);
    await t.tapAt(o + const Offset(40, 100));
    expect([off, bar], [1, 1]);
  });

  testWidgets('BarLoad animates a plate on and off, and not with Reduce Motion', (t) async {
    final list = ValueNotifier<List<double>>(const [25]);
    await t.pumpWidget(
      _frame(ValueListenableBuilder(valueListenable: list, builder: (_, v, _) => BarLoad(bar: 20, perSide: v, onBarTap: () {}, onTakeOff: () {})), SignalColors.dark),
    );
    list.value = const [25, 10];
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(t.hasRunningAnimations, isTrue);
    await t.pumpAndSettle();
    list.value = const [25];
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(t.hasRunningAnimations, isTrue);
    await t.pumpAndSettle();
    expectClean(t, 'animated');

    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    list.value = const [25, 20];
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('PlateRack adds the tapped plate', (t) async {
    double? got;
    await t.pumpWidget(_frame(PlateRack(onAdd: (v) => got = v), SignalColors.dark));
    await t.tap(find.text('20'));
    expect(got, 20);
  });

  testWidgets('WeightPicker picks the tapped value', (t) async {
    double? got;
    await t.pumpWidget(_frame(WeightPicker(values: kKettlebells, value: 16, onPick: (v) => got = v, shape: WeightShape.bell), SignalColors.light));
    await t.pumpAndSettle();
    await t.tap(find.text('16'));
    expect(got, 16);
    await t.tap(find.text('18'));
    expect(got, 18);
  });

  testWidgets('PinStack picks the tapped plate', (t) async {
    double? got;
    await t.pumpWidget(_frame(PinStack(step: 5, max: 150, value: 50, onPick: (v) => got = v), SignalColors.dark, width: 300));
    await t.pumpAndSettle();
    await t.tap(find.text('55'));
    expect(got, 55);
  });

  for (final dark in [false, true]) {
    testWidgets('every part renders cleanly (${dark ? 'dark' : 'light'})', (t) async {
      final c = dark ? SignalColors.dark : SignalColors.light;
      for (final load in const <List<double>>[
        [25, 20, 10, 2.5, 1.25],
        [25, 25, 5],
        [],
        [25, 25, 25, 25, 25],
      ]) {
        await t.pumpWidget(_frame(BarLoad(bar: 20, perSide: load, onBarTap: () {}, onTakeOff: () {}), c));
        await t.pumpAndSettle();
        expectClean(t, 'bar $load');
      }
      await t.pumpWidget(
        _frame(
          Column(
            children: [
              BarLoad(bar: 20, perSide: const [25, 5], onBarTap: () {}, onTakeOff: () {}),
              PlateRack(onAdd: (_) {}),
              const DumbbellPicture(kg: 50),
              const DumbbellPicture(kg: 2.5),
              const KettlebellPicture(kg: 48),
              const KettlebellPicture(kg: 4),
              WeightPicker(values: kDumbbells, value: 22.5, onPick: (_) {}, shape: WeightShape.hex),
              WeightPicker(values: kKettlebells, value: 16, onPick: (_) {}, shape: WeightShape.bell),
              PinStack(step: 5, max: 150, value: 45, onPick: (_) {}),
            ],
          ),
          c,
        ),
      );
      await t.pumpAndSettle();
      expectClean(t, 'all');
    });
  }
}
