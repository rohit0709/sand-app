import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/components.dart';
import 'package:training_os/design/sand_add.dart';
import 'package:training_os/design/sand_icons.dart';
import 'package:training_os/design/sand_motion.dart';
import 'package:training_os/design/sand_motion_nav.dart' show SandSyncBar;
import 'package:training_os/design/sand_strap.dart';
import 'package:training_os/design/sand_tab_icons.dart' show TabGlyph;
import 'package:training_os/design/sand_ui.dart';
import 'package:training_os/design/sand_you_add_gallery.dart';
import 'package:training_os/design/signal.dart';

Widget _app(Widget child, {bool still = false, SignalColors c = SignalColors.dark}) => MaterialApp(
      theme: signalTheme(c),
      builder: (context, w) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: still), child: w!),
      home: Scaffold(body: child),
    );

void main() {
  setUpAll(() async {
    final font = FontLoader('Geist')..addFont(rootBundle.load('assets/fonts/Geist.ttf'));
    await font.load();
  });

  group('page frame', () {
    testWidgets('SandPage takes a leading back link and a quiet sky', (t) async {
      Future<double> sky({required bool quiet}) async {
        await t.pumpWidget(_app(SandPage(
          title: 'You',
          tone: Tone.today,
          leading: const BackLink('Today'),
          quietSky: quiet,
          children: const [SizedBox(height: 900)],
        )));
        return t.getSize(find.ancestor(of: find.byWidgetPredicate((w) => w is CustomPaint && w.painter is SkyPainter), matching: find.byType(IgnorePointer)).first).height;
      }

      final loud = await sky(quiet: false), quiet = await sky(quiet: true);
      expect(quiet / loud, closeTo(25 / 40, 0.001));
      expect(find.text('Today'), findsOneWidget);
      expect(t.getTopLeft(find.text('Today')).dy, lessThan(t.getTopLeft(find.text('You')).dy));
    });

    testWidgets('SandGroup not divided: no hairlines, rows 16 pt apart', (t) async {
      Widget group(bool divided) => _app(Center(
            child: SandGroup(divided: divided, children: const [SandRow(title: 'One'), SandRow(title: 'Two')]),
          ));
      await t.pumpWidget(group(false));
      expect(find.byWidgetPredicate((w) => w is Container && w.constraints?.maxHeight == 0.5), findsNothing);
      expect(t.getTopLeft(find.text('Two')).dy - t.getBottomLeft(find.text('One')).dy, 16);
      await t.pumpWidget(group(true));
      expect(find.byWidgetPredicate((w) => w is Container && w.constraints?.maxHeight == 0.5), findsOneWidget);
    });

    for (final width in [393.0, 375.0]) {
      testWidgets('five tab labels fit beside AddButton at $width pt', (t) async {
        t.view.physicalSize = Size(width, 852);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        const labels = ['Today', 'Sleep', 'Activity', 'Nutrition', 'Data'];
        await t.pumpWidget(_app(Align(
          alignment: Alignment.bottomCenter,
          child: SandTabBar(
            items: [for (final l in labels) (l, TabGlyph.today, Tone.today)],
            index: 0,
            onSelect: (_) {},
            trailing: AddButton(onTap: () {}),
          ),
        )));
        expect(t.takeException(), isNull);
        for (final l in labels) {
          final text = find.text(l);
          final painter = TextPainter(
            text: TextSpan(text: l, style: t.widget<Text>(text).style),
            textDirection: TextDirection.ltr,
          )..layout();
          final cell = t.getSize(find.ancestor(of: text, matching: find.byType(Expanded)).first).width;
          expect(painter.width, lessThan(cell), reason: '$l fits its cell');
          painter.dispose();
        }
        final capsule = find.byType(BackdropFilter).first;
        expect(t.getSize(capsule).width, width - 2 * Gap.margin - 64);
        expect(t.getTopRight(capsule).dx + 8, t.getTopLeft(find.byType(AddButton)).dx);
      });
    }
  });

  group('BatteryRing', () {
    testWidgets('holds its child at the size given', (t) async {
      await t.pumpWidget(_app(Center(child: BatteryRing(fraction: 0.64, color: Colors.amber, size: 64, child: const Text('64 %')))));
      expect(t.getSize(find.byType(BatteryRing)), const Size.square(64));
      expect(find.text('64 %'), findsOneWidget);
    });

    testWidgets('sweeps, and stands still under Reduce Motion', (t) async {
      await t.pumpWidget(_app(const Center(child: BatteryRing(color: Colors.amber, sweep: true))));
      expect(t.binding.hasScheduledFrame, isTrue);
      await t.pumpWidget(_app(const Center(child: BatteryRing(color: Colors.amber, sweep: true)), still: true));
      await t.pump();
      expect(t.binding.hasScheduledFrame, isFalse);
    });
  });

  group('StrapCard', () {
    for (final (name, c) in [('dark', SignalColors.dark), ('light', SignalColors.light)]) {
      testWidgets('all ten states, $name', (t) async {
        final states = strapCardStates(c);
        expect(states, hasLength(10));
        for (final s in states) {
          await t.pumpWidget(_app(Center(child: s), c: c));
          await t.pump();
          expect(t.takeException(), isNull);
        }
        await t.pumpWidget(_app(const SizedBox(), c: c));
      });
    }

    testWidgets('the card opens, the button acts, the bar sits below', (t) async {
      var opened = 0, acted = 0;
      await t.pumpWidget(_app(Center(
        child: StrapCard(
          ring: const SizedBox(width: 64, height: 64),
          title: 'Strap',
          line1: 'No strap yet',
          below: const SandSyncBar(),
          action: 'Pair your strap',
          onAction: () => acted++,
          onTap: () => opened++,
        ),
      )));
      await t.tap(find.text('No strap yet'));
      await t.pump(Motion.base);
      await t.tap(find.text('Pair your strap'));
      await t.pump(Motion.base);
      expect((opened, acted), (1, 1));
    });
  });

  group('AddButton', () {
    double angle(WidgetTester t) {
      final m = t.widget<Transform>(find.descendant(of: find.byType(AddButton), matching: find.byType(Transform)).last).transform;
      return m.storage[4].abs();
    }

    testWidgets('turns to × and says so; slims when compact', (t) async {
      await t.pumpWidget(_app(Center(child: AddButton(onTap: () {}))));
      expect(t.getSize(find.byType(AddButton)), const Size.square(56));
      expect(t.getSemantics(find.byType(AddButton)).label, 'Add');
      await t.pumpWidget(_app(Center(child: AddButton(open: true, compact: true, onTap: () {}))));
      await t.pumpAndSettle();
      expect(t.getSize(find.byType(AddButton)), const Size.square(48));
      expect(t.getSemantics(find.byType(AddButton)).label, 'Close');
      expect(angle(t), closeTo(0.7071, 0.001));
    });

    testWidgets('Reduce Motion: fades to ×, no turning', (t) async {
      await t.pumpWidget(_app(Center(child: AddButton(onTap: () {})), still: true));
      await t.pumpWidget(_app(Center(child: AddButton(open: true, onTap: () {})), still: true));
      await t.pump(const Duration(milliseconds: 100));
      final fades = t.widgetList<Opacity>(find.descendant(of: find.byType(AddButton), matching: find.byType(Opacity))).toList();
      expect(fades[1].opacity, closeTo(0.5, 0.05));
      await t.pumpAndSettle();
    });

    testWidgets('long-press acts', (t) async {
      var held = 0;
      await t.pumpWidget(_app(Center(child: AddButton(onTap: () {}, onLongPress: () => held++))));
      await t.longPress(find.byType(AddButton));
      expect(held, 1);
    });
  });

  group('WeightRuler', () {
    Widget host(ValueChanged<double> on, {double kg = 76.4, bool still = false}) => _app(
          Center(child: StatefulBuilder(builder: (context, set) => WeightRuler(kg: kg, onChanged: on))),
          still: still,
        );

    testWidgets('moves in 0.1 kg steps', (t) async {
      final seen = <double>[];
      await t.pumpWidget(host(seen.add));
      final g = await t.startGesture(t.getCenter(find.byType(WeightRuler)));
      await g.moveBy(const Offset(-20, 0)); // past the slop
      await t.pump();
      seen.clear();
      await g.moveBy(const Offset(-WeightRuler.tickGap, 0));
      await t.pump();
      await g.moveBy(const Offset(-WeightRuler.tickGap, 0));
      await t.pump();
      expect(seen, hasLength(2));
      expect(seen[1] - seen[0], closeTo(0.1, 1e-9));
      for (final v in seen) {
        expect((v * 10).roundToDouble() / 10, v);
      }
      await g.up();
      await t.pumpAndSettle();
    });

    testWidgets('a selection haptic per tick, a light one per whole kg', (t) async {
      final calls = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (m) async {
        if (m.method == 'HapticFeedback.vibrate') calls.add(m.arguments as String);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await t.pumpWidget(host((_) {}, kg: 76.9));
      final g = await t.startGesture(t.getCenter(find.byType(WeightRuler)));
      await g.moveBy(const Offset(-20, 0));
      await t.pump();
      calls.clear();
      // 76.9 + the drag so far is past the first ticks; go on to the next whole kg.
      for (var i = 0; i < 12; i++) {
        await g.moveBy(const Offset(-WeightRuler.tickGap, 0));
        await t.pump();
      }
      expect(calls, contains('HapticFeedbackType.lightImpact'));
      expect(calls, contains('HapticFeedbackType.selectionClick'));
      expect(calls.where((c) => c.endsWith('lightImpact')), hasLength(1));
      await g.up();
      await t.pumpAndSettle();
    });

    testWidgets('settles on a tick after a throw', (t) async {
      double? last;
      await t.pumpWidget(host((v) => last = v));
      await t.fling(find.byType(WeightRuler), const Offset(-120, 0), 600);
      await t.pumpAndSettle();
      expect(last, isNotNull);
      expect(last!, greaterThan(76.4));
      expect((last! * 10).roundToDouble() / 10, last);
    });

    testWidgets('VoiceOver adjusts it by 0.1 kg', (t) async {
      double? last;
      await t.pumpWidget(host((v) => last = v));
      final h = t.ensureSemantics();
      final sem = t.getSemantics(find.byType(WeightRuler));
      expect(sem.value, '76.4 kg');
      expect(sem.increasedValue, '76.5 kg');
      expect(sem.decreasedValue, '76.3 kg');
      sem.owner!.performAction(sem.id, SemanticsAction.increase);
      await t.pump();
      expect(last, 76.5);
      h.dispose();
    });

    testWidgets('a value set from outside moves it without calling back', (t) async {
      final seen = <double>[];
      await t.pumpWidget(host(seen.add, kg: 70));
      await t.pumpWidget(host(seen.add, kg: 72));
      await t.pumpAndSettle();
      expect(seen, isEmpty);
    });
  });

  group('TagChips', () {
    testWidgets('toggles; a selected chip shows its tick', (t) async {
      final on = <String>{'Alcohol'};
      final tapped = <String>[];
      await t.pumpWidget(_app(StatefulBuilder(
        builder: (context, set) => TagChips(
          tags: const ['Alcohol', 'Travel'],
          selected: on,
          onToggle: (x) => set(() {
            tapped.add(x);
            on.contains(x) ? on.remove(x) : on.add(x);
          }),
        ),
      )));
      expect(find.byIcon(SandIcons.check), findsOneWidget);
      await t.tap(find.text('Travel'));
      await t.pumpAndSettle();
      expect(find.byIcon(SandIcons.check), findsNWidgets(2));
      await t.tap(find.text('Alcohol'));
      await t.pumpAndSettle();
      expect(tapped, ['Travel', 'Alcohol']);
      expect(on, {'Travel'});
      expect(find.byIcon(SandIcons.check), findsOneWidget);
    });
  });

  testWidgets('tiles and the suggestion act', (t) async {
    var n = 0;
    await t.pumpWidget(_app(Column(children: [
      AddTile(icon: SandIcons.start, hue: Colors.orange, title: 'Session', line: 'Any sport', onTap: () => n++),
      SuggestionCard(icon: SandIcons.start, tint: Colors.orange, title: 'Upper A', action: 'Start', onAction: () => n++),
    ])));
    await t.tap(find.text('Session'));
    await t.pump(Motion.base);
    await t.tap(find.text('Start'));
    await t.pump(Motion.base);
    expect(n, 2);
  });

  for (final (name, c) in [('light', SignalColors.light), ('dark', SignalColors.dark)]) {
    testWidgets('the gallery lays out, $name', (t) async {
      SandMemory.reset();
      t.view.physicalSize = const Size(393, 4200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(const YouAddPartsGallery(), c: c));
      await t.pump(const Duration(milliseconds: 500));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
