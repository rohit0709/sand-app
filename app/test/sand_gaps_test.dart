import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_gaps.dart';
import 'package:training_os/design/sand_gaps_gallery.dart';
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
  final parts = <String, Widget Function()>{
    'band': () => const SizedBox(height: 40, child: GapBand(label: 'strap flat')),
    'band, label too wide': () => const SizedBox(height: 40, width: 30, child: GapBand(label: 'strap flat')),
    'slot': () => const GapSlot(label: 'strap flat'),
    'marks': () => const Row(children: [
          DayMark(kind: DayMarkKind.full, color: Colors.indigo),
          DayMark(kind: DayMarkKind.half, color: Colors.indigo),
          DayMark(kind: DayMarkKind.empty, color: Colors.indigo),
          DayMark(kind: DayMarkKind.none, color: Colors.indigo),
        ]),
    'back, downloading': () => const BackCard.downloading(),
    'back, downloading 40 %': () => const BackCard.downloading(progress: 0.4),
    'back, done': () => BackCard.done(
          body: 'It was flat from 08:24 Monday to 14:10 today, so those 5 days have no data. Your normals leave them out.',
          onSeeGap: () {},
        ),
    'last seen': () => const LastSeen(
          when: '08:24 Monday',
          state: 'At 3 %, on your wrist, not charging.',
          advice: 'Probably flat. Put the battery pack on; it reconnects by itself.',
          urgent: true,
        ),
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

  for (final dark in [false, true]) {
    testWidgets('every chart with gaps, ${dark ? 'dark' : 'light'}', (t) async {
      t.view.physicalSize = const Size(393, 5200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        theme: signalTheme(dark ? SignalColors.dark : SignalColors.light),
        home: const Scaffold(body: GapPartsGallery()),
      ));
      await t.pump(const Duration(milliseconds: 800));
      expect(t.takeException(), isNull);
      expect(find.text('Your strap is back'), findsNWidgets(3));
      expect(find.text('Last seen 08:24 Monday'), findsOneWidget);
    });
  }

  test('gapTime reads like the header', () {
    final now = DateTime(2026, 10, 31, 15, 0); // Saturday
    expect(gapTime(DateTime(2026, 10, 31, 14, 10), now: now), '14:10');
    expect(gapTime(DateTime(2026, 10, 30, 14, 10), now: now), '14:10 yesterday');
    expect(gapTime(DateTime(2026, 10, 26, 8, 24), now: now), '08:24 Monday');
    expect(gapTime(DateTime(2026, 10, 20, 8, 24), now: now), '20 Oct');
  });

  test('gapsWithin clips to the window and drops the rest', () {
    DateTime t(int h) => DateTime(2026, 10, 26, h);
    int s(int h) => t(h).millisecondsSinceEpoch ~/ 1000;
    final gaps = [
      GapSpan(start: t(2), end: t(5), label: 'strap flat'),
      GapSpan(start: t(8), end: t(9)),
      GapSpan(start: t(20), end: t(22)),
    ];
    expect(gapsWithin(gaps, s(4), s(12)), [(s(4), s(5), 'strap flat'), (s(8), s(9), null)]);
  });

  testWidgets('back card goes from downloading to done in place', (t) async {
    var seen = 0;
    await t.pumpWidget(_frame(const BackCard.downloading(), SignalColors.light, 1));
    expect(find.text(BackCard.downloadingBody), findsOneWidget);
    await t.pumpWidget(_frame(BackCard.done(body: 'Caught up: 3 days downloaded. Everything is in.', onSeeGap: () => seen++),
        SignalColors.light, 1));
    await t.pumpAndSettle();
    expect(find.text(BackCard.downloadingBody), findsNothing);
    expect(find.text('Caught up: 3 days downloaded. Everything is in.'), findsOneWidget);
    await t.tap(find.text('See the gap'));
    expect(seen, 1);
  });

  testWidgets('no mark draws nothing', (t) async {
    await t.pumpWidget(_frame(const DayMark(kind: DayMarkKind.none, color: Colors.indigo), SignalColors.light, 1));
    expect(find.descendant(of: find.byType(DayMark), matching: find.byType(CustomPaint)), findsNothing);
  });
}
