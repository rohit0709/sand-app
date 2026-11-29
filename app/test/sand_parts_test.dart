import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_parts.dart';
import 'package:training_os/design/signal.dart';

Widget _frame(Widget child, SignalColors c, double scale) => MaterialApp(
  theme: signalTheme(c),
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
    child: Scaffold(
      body: SingleChildScrollView(
        child: Padding(padding: const EdgeInsets.all(20), child: child),
      ),
    ),
  ),
);

void main() {
  final taps = <String>[];
  void tap(String s) => taps.add(s);

  final parts = <String, Widget Function()>{
    'verdict': () => VerdictBlock(
      sentence: 'Slept short and your HRV is down. A lighter day suits: about 9 pts of room.',
      value: '6',
      unit: 'h 40 m',
      label: 'Reserve now',
      word: 'A little low',
      below: const LevelTrack(now: 53, woke: 54, bed: 30, usual: (58, 74), leftLabel: '~30 by bed', rightLabel: 'woke 54'),
    ),
    'track, no usual': () => const LevelTrack(now: 40, rangeLow: 50, rangeHigh: 70, leftLabel: 'a', rightLabel: 'woke 54', woke: 54, bed: 30),
    'why': () => WhyRow(
      items: [
        WhyItem(label: 'Asleep', value: '6 h 40 m', note: '↓ need 7 h 50', onTap: () => tap('a')),
        WhyItem(label: 'HRV', value: '41 ms', note: '↓ usual 48–60', onTap: () => tap('b')),
        WhyItem(label: 'Resting HR', value: '54 bpm', note: 'usual 51–55', onTap: () => tap('c')),
      ],
    ),
    'compact': () => CompactRow(
      icon: Icons.bed,
      tint: Colors.indigo,
      title: 'Tonight: in bed by 22:30',
      detail: '7 h 50 m of sleep, 20 min more than usual',
      rim: true,
      onTap: () => tap('row'),
    ),
    'week': () => const WeekChart(
      done: [8.7, 0, null, null, null, null, null],
      planned: [6, 3, 12, 11, 9, 12, null],
      todayIndex: 0,
      usualDay: (5, 8),
      semanticLabel: 'Load per day',
    ),
    'sport': () => const SportCard(icon: Icons.fitness_center, sport: 'Lifting', value: '0', unit: 'of 2 sessions', progress: 0.5, segments: 2, line: 'deadlift record last week'),
    'sport bar': () => const SportCard(icon: Icons.pool, sport: 'BJJ', value: '1 h 30', unit: 'of ~4 h', progress: 0.38, line: 'class on Wednesday'),
  };

  for (final dark in [false, true]) {
    for (final scale in [1.0, 1.5]) {
      for (final e in parts.entries) {
        testWidgets('${e.key} ${dark ? 'dark' : 'light'} x$scale at 350', (t) async {
          t.view.physicalSize = const Size(350, 900);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(_frame(e.value(), dark ? SignalColors.dark : SignalColors.light, scale));
          await t.pump(const Duration(milliseconds: 400));
          expect(t.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('why row items and compact row call onTap', (t) async {
    taps.clear();
    await t.pumpWidget(_frame(Column(children: [parts['why']!(), parts['compact']!()]), SignalColors.light, 1));
    await t.tap(find.text('Asleep'));
    await t.tap(find.text('HRV'));
    await t.tap(find.text('Resting HR'));
    await t.tap(find.text('Tonight: in bed by 22:30'));
    await t.pump(const Duration(milliseconds: 400));
    expect(taps, ['a', 'b', 'c', 'row']);
    expect(t.getSize(find.text('HRV')).height, lessThan(44));
    expect(t.getSize(find.ancestor(of: find.text('HRV'), matching: find.byType(ConstrainedBox)).first).height, greaterThanOrEqualTo(44));
  });
}
