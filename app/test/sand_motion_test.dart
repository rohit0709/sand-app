import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoPageTransition;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/components.dart';
import 'package:training_os/design/sand_motion.dart';
import 'package:training_os/design/sand_motion_nav.dart';
import 'package:training_os/design/sand_tab_icons.dart' show TabGlyph;
import 'package:training_os/design/sand_ui.dart';
import 'package:training_os/design/signal.dart';

final _style = SandType.title;

Widget _app(Widget child, {bool still = false, SignalColors c = SignalColors.dark}) => MaterialApp(
      theme: signalTheme(c),
      builder: (context, w) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: w!,
      ),
      home: Scaffold(body: Center(child: child)),
    );

/// The Shell's shape: a tab's Navigator as the body of an extendBody Scaffold.
Widget _shell(WidgetBuilder page, {void Function(int)? onTab, bool still = false}) => MaterialApp(
      theme: signalTheme(SignalColors.light),
      builder: (context, w) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: w!,
      ),
      home: Scaffold(
        extendBody: true,
        body: Navigator(onGenerateRoute: (_) => MaterialPageRoute(builder: page)),
        bottomNavigationBar: SandTabBar(
          items: const [('Today', TabGlyph.today, Tone.today), ('Sleep', TabGlyph.today, Tone.sleep)],
          index: 0,
          onSelect: onTab ?? (_) {},
        ),
      ),
    );

double _dy(WidgetTester t, Finder f) => t.getTopLeft(f).dy;

void main() {
  setUp(SandMemory.reset);
  tearDown(SandToast.hide);

  test('tokens', () {
    expect(Motion.out(Motion.slow), const Duration(microseconds: 266666));
    expect(Motion.page.damping * Motion.page.damping, closeTo(4 * Motion.page.mass * Motion.page.stiffness, 1e-6));
  });

  testWidgets('Motion.of caps a cross-fade under Reduce Motion', (t) async {
    late BuildContext ctx;
    await t.pumpWidget(_app(Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    }), still: true));
    expect(Motion.still(ctx), isTrue);
    expect(Motion.of(ctx, Motion.draw), Motion.base);
    expect(Motion.of(ctx, Motion.quick), Motion.quick);
  });

  group('SandPress', () {
    testWidgets('no haptic unless given a Feel', (t) async {
      final calls = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (m) async {
        if (m.method == 'HapticFeedback.vibrate') calls.add(m.arguments as String);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      var taps = 0;
      await t.pumpWidget(_app(Column(children: [
        Pressable(onTap: () => taps++, child: const Text('open')),
        SandPress(onTap: () => taps++, feel: Feel.choose, child: const Text('pick')),
      ])));
      await t.tap(find.text('open'));
      expect(calls, isEmpty);
      await t.tap(find.text('pick'));
      expect(calls, ['HapticFeedbackType.selectionClick']);
      expect(taps, 2);
    });

    testWidgets('dips to Motion.press; only fades under Reduce Motion', (t) async {
      for (final still in [false, true]) {
        await t.pumpWidget(_app(SandPress(onTap: () {}, child: const Text('x')), still: still));
        final g = await t.startGesture(t.getCenter(find.text('x')));
        await t.pump(const Duration(milliseconds: 200));
        expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, still ? 1 : Motion.press);
        expect(t.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity, 0.75);
        await g.up();
        await t.pumpAndSettle();
      }
    });
  });

  group('SandEntrance', () {
    testWidgets('rises; only fades under Reduce Motion', (t) async {
      await t.pumpWidget(_app(const SandEntrance(child: Text('x'))));
      await t.pump(const Duration(milliseconds: 20));
      expect(find.byType(Transform), findsWidgets);
      final moved = t.widget<Transform>(find.ancestor(of: find.text('x'), matching: find.byType(Transform)).first);
      expect(moved.transform.getTranslation().y, greaterThan(0));
      await t.pumpAndSettle();

      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_app(const SandEntrance(child: Text('y')), still: true));
      await t.pump(const Duration(milliseconds: 20));
      final held = t.widget<Transform>(find.ancestor(of: find.text('y'), matching: find.byType(Transform)).first);
      expect(held.transform.getTranslation().y, 0);
      await t.pumpAndSettle();
    });
  });

  group('SandDrawIn', () {
    testWidgets('with an id it draws once a session', (t) async {
      await t.pumpWidget(_app(const SandDrawIn(id: 'a', child: Text('x'))));
      await t.pump(const Duration(milliseconds: 50));
      expect(find.byType(ClipRect), findsWidgets);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_app(const SandDrawIn(key: ValueKey(2), id: 'a', child: Text('x'))));
      await t.pump(const Duration(milliseconds: 50));
      expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
    });

    testWidgets('Reduce Motion: no wipe', (t) async {
      await t.pumpWidget(_app(const SandDrawIn(child: Text('x')), still: true));
      expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
    });
  });

  group('SandDigits', () {
    testWidgets('rolls only what changed, then is one text', (t) async {
      await t.pumpWidget(_app(SandDigits('7 h 51 m', style: _style)));
      expect(find.text('7 h 51 m'), findsOneWidget);
      await t.pumpWidget(_app(SandDigits('7 h 52 m', style: _style)));
      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('1'), findsOneWidget, reason: 'the old digit leaving');
      expect(find.text('2'), findsOneWidget, reason: 'the new digit arriving');
      expect(find.text('5'), findsOneWidget, reason: 'unchanged, in place');
      await t.pumpAndSettle();
      expect(find.text('7 h 52 m'), findsOneWidget);
    });

    testWidgets('Reduce Motion: the new value at once', (t) async {
      await t.pumpWidget(_app(SandDigits('35 ms', style: _style), still: true));
      await t.pumpWidget(_app(SandDigits('36 ms', style: _style), still: true));
      await t.pump();
      expect(find.text('36 ms'), findsOneWidget);
    });

    testWidgets('survives a change of length', (t) async {
      await t.pumpWidget(_app(SandDigits('9.5', style: _style)));
      await t.pumpWidget(_app(SandDigits('10.5', style: _style)));
      await t.pump(const Duration(milliseconds: 60));
      await t.pumpWidget(_app(SandDigits('8', style: _style)));
      await t.pumpAndSettle();
      expect(find.text('8'), findsOneWidget);
    });
  });

  group('SandCountText', () {
    testWidgets('counts from the last value kept for its id', (t) async {
      await t.pumpWidget(_app(SandCountText('60', id: 'n', style: _style)));
      await t.pump(const Duration(milliseconds: 16));
      expect(find.text('60'), findsNothing, reason: 'first time: from zero');
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_app(SandCountText('60', id: 'n', style: _style)));
      await t.pump(const Duration(milliseconds: 16));
      expect(find.text('60'), findsOneWidget, reason: 'seen before: no recount');
    });

    testWidgets('Reduce Motion: the final value at once', (t) async {
      await t.pumpWidget(_app(SandCountText('60', style: _style), still: true));
      await t.pump();
      expect(find.text('60'), findsOneWidget);
    });

    testWidgets('anything but a whole number rolls', (t) async {
      await t.pumpWidget(_app(SandCountText('7 h 51 m', style: _style)));
      expect(find.byType(SandDigits), findsOneWidget);
    });
  });

  group('SandArrive', () {
    double shift(WidgetTester t) =>
        t.widget<Transform>(find.ancestor(of: find.text('x'), matching: find.byType(Transform)).first).transform.getTranslation().x;

    testWidgets('moves in the direction of time', (t) async {
      final monday = DateTime(2026, 10, 19), sunday = DateTime(2026, 10, 18);
      await t.pumpWidget(_app(SandArrive(turn: monday, child: const Text('x'))));
      await t.pumpWidget(_app(SandArrive(turn: sunday, child: const Text('x'))));
      await t.pump(const Duration(milliseconds: 16));
      expect(shift(t), lessThan(0), reason: 'an earlier day comes from the left');
      await t.pumpAndSettle();
      await t.pumpWidget(_app(SandArrive(turn: (monday, true), child: const Text('x'))));
      await t.pump(const Duration(milliseconds: 16));
      expect(shift(t), greaterThan(0), reason: 'a later day from the right');
      await t.pumpAndSettle();
    });

    testWidgets('Reduce Motion: fades without moving', (t) async {
      await t.pumpWidget(_app(SandArrive(turn: DateTime(2026, 10, 19), child: const Text('x')), still: true));
      await t.pumpWidget(_app(SandArrive(turn: DateTime(2026, 10, 18), child: const Text('x')), still: true));
      await t.pump(const Duration(milliseconds: 16));
      expect(shift(t), 0);
      await t.pumpAndSettle();
    });
  });

  group('SandBreathe', () {
    double opacity(WidgetTester t) => t.widget<Opacity>(find.byType(Opacity)).opacity;

    testWidgets('breathes, and stands still under Reduce Motion', (t) async {
      await t.pumpWidget(_app(const SandBreathe(child: Text('x'))));
      await t.pump();
      final low = opacity(t);
      expect(low, closeTo(0.45, 0.01));
      await t.pump(const Duration(milliseconds: 700));
      expect(opacity(t), closeTo(1, 0.01));

      await t.pumpWidget(_app(const SandBreathe(child: Text('x')), still: true));
      await t.pump();
      final held = opacity(t);
      await t.pump(const Duration(milliseconds: 300));
      expect(opacity(t), held);
      expect(held, 1);
      expect(t.binding.hasScheduledFrame, isFalse);
    });
  });

  group('SandRoute', () {
    Future<void> open(WidgetTester t, {bool still = false}) async {
      await t.pumpWidget(_app(Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(SandRoute<void>(builder: (_) => const Scaffold(body: Text('next')))),
          child: const Text('go'),
        ),
      ), still: still));
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
    }

    testWidgets('slides in on the spring and pops', (t) async {
      await open(t);
      expect(t.getTopLeft(find.text('next')).dx, greaterThan(0));
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('next')).dx, 0);
      t.state<NavigatorState>(find.byType(Navigator)).pop();
      await t.pumpAndSettle();
      expect(find.text('next'), findsNothing);
      expect(find.text('go'), findsOneWidget);
    });

    testWidgets('Reduce Motion: a cross-fade, no movement', (t) async {
      await open(t, still: true);
      expect(t.getTopLeft(find.text('next')).dx, 0);
      final fade = t.widget<FadeTransition>(find.ancestor(of: find.text('next'), matching: find.byType(FadeTransition)).first);
      expect(fade.opacity.value, inExclusiveRange(0, 1));
      expect(find.byType(CupertinoPageTransition), findsWidgets);
      await t.pumpAndSettle();
    });
  });

  group('SandShared', () {
    Widget page(BuildContext? _, Widget number, Widget? next) => Builder(
          builder: (context) => Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: GestureDetector(
                onTap: next == null
                    ? null
                    : () => Navigator.of(context).push(SandRoute<void>(builder: (_) => next)),
                child: number,
              ),
            ),
          ),
        );

    testWidgets('flies between two pages, and not under Reduce Motion', (t) async {
      for (final still in [false, true]) {
        final next = page(null, const Padding(padding: EdgeInsets.all(100), child: SandShared(tag: 'n', child: Text('62'))), null);
        await t.pumpWidget(_app(page(null, const SandShared(tag: 'n', child: Text('62')), next), still: still));
        await t.tap(find.text('62'));
        await t.pump();
        await t.pump();
        expect(t.widget<HeroMode>(find.byType(HeroMode).first).enabled, !still);
        await t.pump(const Duration(milliseconds: 40));
        if (!still) expect(find.text('62').evaluate().length, greaterThan(0));
        await t.pumpAndSettle();
        t.state<NavigatorState>(find.byType(Navigator)).pop();
        await t.pumpAndSettle();
      }
    });
  });

  group('SandSheet', () {
    Widget opener(BuildContext context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showSandSheetRoute<String>(context, (_) => const SizedBox(height: 300, child: Text('sheet'))),
              child: const Text('open'),
            ),
          ),
        );

    testWidgets('leaves the tab bar visible, working and undimmed', (t) async {
      int? tab;
      await t.pumpWidget(_shell(opener, onTab: (i) => tab = i));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('sheet'), findsOneWidget);
      final bar = t.getTopLeft(find.byType(SandTabBar)).dy;
      final content = t.getBottomLeft(find.text('sheet')).dy;
      expect(content, lessThanOrEqualTo(bar), reason: 'its content stops above the bar');
      expect(find.ancestor(of: find.byType(SandTabBar), matching: find.byType(ModalBarrier)), findsNothing);
      await t.tap(find.text('Sleep'));
      expect(tab, 1);
    });

    testWidgets('closes by a tap on the dim and by a drag; a small drag returns', (t) async {
      await t.pumpWidget(_shell(opener));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      final top = _dy(t, find.text('sheet'));

      await t.drag(find.text('sheet'), const Offset(0, 30), touchSlopY: 0);
      await t.pumpAndSettle();
      expect(_dy(t, find.text('sheet')), closeTo(top, 1));

      await t.drag(find.text('sheet'), const Offset(0, 250), touchSlopY: 0);
      await t.pumpAndSettle();
      expect(find.text('sheet'), findsNothing);

      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tapAt(const Offset(200, 40));
      await t.pumpAndSettle();
      expect(find.text('sheet'), findsNothing);
    });

    testWidgets('Reduce Motion: a fade, no rise', (t) async {
      await t.pumpWidget(_shell(opener, still: true));
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      final during = _dy(t, find.text('sheet'));
      await t.pumpAndSettle();
      expect(_dy(t, find.text('sheet')), during);
    });
  });

  group('SandStep', () {
    Widget step(int i, {bool back = false, bool still = false}) =>
        _app(SandStep(step: i, back: back, child: SizedBox(height: 100.0 * (i + 1), width: 100, child: Text('step $i'))), still: still);

    testWidgets('slides sideways, height follows; back reverses', (t) async {
      await t.pumpWidget(step(0));
      final x = t.getTopLeft(find.text('step 0')).dx;
      await t.pumpWidget(step(1));
      await t.pump(const Duration(milliseconds: 16));
      expect(t.getTopLeft(find.text('step 1')).dx, greaterThan(x));
      expect(t.getTopLeft(find.text('step 0')).dx, lessThanOrEqualTo(x));
      await t.pumpAndSettle();
      expect(find.text('step 0'), findsNothing);
      expect(t.getSize(find.byType(SandStep)).height, 200);

      await t.pumpWidget(step(0, back: true));
      await t.pump(const Duration(milliseconds: 16));
      expect(t.getTopLeft(find.text('step 0')).dx, lessThan(x));
      await t.pumpAndSettle();
    });

    testWidgets('Reduce Motion: no sideways move', (t) async {
      await t.pumpWidget(step(0, still: true));
      final x = t.getTopLeft(find.text('step 0')).dx;
      await t.pumpWidget(step(1, still: true));
      await t.pump(const Duration(milliseconds: 16));
      expect(t.getTopLeft(find.text('step 1')).dx, x);
      await t.pumpAndSettle();
    });
  });

  group('SandToast', () {
    Widget page(void Function(BuildContext) show) => Scaffold(
          body: Builder(builder: (context) => Center(child: TextButton(onPressed: () => show(context), child: const Text('show')))),
        );

    testWidgets('sits 12 pt above the tab bar and leaves after 4 s', (t) async {
      await t.pumpWidget(_shell((_) => page((c) => SandToast.show(c, 'Saved 76.2 kg', tick: true))));
      await t.tap(find.text('show'));
      await t.pump();
      await t.pump(Motion.slow);
      expect(find.text('Saved 76.2 kg'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing);
      final capsule = find.ancestor(of: find.text('Saved 76.2 kg'), matching: find.byType(GestureDetector)).first;
      expect(t.getBottomLeft(capsule).dy, closeTo(t.getTopLeft(find.byType(SandTabBar)).dy - 12, 0.5));
      await t.pump(const Duration(seconds: 3));
      expect(find.text('Saved 76.2 kg'), findsOneWidget);
      await t.pump(const Duration(milliseconds: 1000));
      await t.pumpAndSettle();
      expect(find.text('Saved 76.2 kg'), findsNothing);
    });

    testWidgets('with Undo stays 5 s; the action runs and closes it', (t) async {
      var undone = 0;
      await t.pumpWidget(_shell((_) => page((c) => SandToast.show(c, 'Noted', actions: [('Undo', () => undone++)]))));
      await t.tap(find.text('show'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 4500));
      expect(find.text('Noted'), findsOneWidget);
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Noted'), findsNothing);
    });

    testWidgets('a new toast replaces the one showing; swipe down dismisses', (t) async {
      var n = 0;
      await t.pumpWidget(_shell((_) => page((c) => SandToast.show(c, 'toast ${++n}'))));
      await t.tap(find.text('show'));
      await t.pump();
      await t.tap(find.text('show'));
      await t.pump();
      await t.pump(Motion.slow);
      expect(find.text('toast 1'), findsNothing);
      expect(find.text('toast 2'), findsOneWidget);
      await t.fling(find.text('toast 2'), const Offset(0, 60), 800);
      await t.pumpAndSettle();
      expect(find.text('toast 2'), findsNothing);
    });

    testWidgets('Reduce Motion: fades in place', (t) async {
      await t.pumpWidget(_shell((_) => page((c) => SandToast.show(c, 'Saved')), still: true));
      await t.tap(find.text('show'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 40));
      final during = _dy(t, find.text('Saved'));
      await t.pump(Motion.slow);
      expect(_dy(t, find.text('Saved')), during);
      SandToast.hide();
    });
  });

  group('SandPull', () {
    Widget page(Future<void> Function() sync, {PeriodHeader? header, bool still = false}) => _app(
          SandPage(title: 'Today', tone: Tone.today, onRefresh: sync, header: header, children: const [SizedBox(height: 900, child: Text('body'))]),
          still: still,
        );

    testWidgets('gives the page back at once and does not wait for the sync', (t) async {
      final sync = Completer<void>();
      var ran = 0;
      await t.pumpWidget(page(() {
        ran++;
        return sync.future;
      }));
      final top = _dy(t, find.text('body'));
      await t.fling(find.text('body'), const Offset(0, 200), 800);
      for (var i = 0; i < 90; i++) {
        await t.pump(const Duration(milliseconds: 16)); // the bar breathes: it never settles
      }
      expect(ran, 1);
      expect(_dy(t, find.text('body')), closeTo(top, 0.5), reason: 'back at the top with the sync still running');
      expect(SandPull.syncing.value, isTrue);
      expect(find.byType(SandSyncBar), findsOneWidget);
      sync.complete();
      await t.pump();
      expect(SandPull.syncing.value, isFalse);
      await t.pumpAndSettle();
      expect(find.byType(SandSyncBar), findsNothing);
    });

    testWidgets('a failed sync ends the bar and is not thrown', (t) async {
      final sync = Completer<void>();
      await t.pumpWidget(page(() => sync.future, still: true));
      await t.fling(find.text('body'), const Offset(0, 200), 800);
      await t.pumpAndSettle();
      expect(SandPull.syncing.value, isTrue);
      sync.completeError(StateError('no strap'));
      await t.pump();
      expect(SandPull.syncing.value, isFalse);
      expect(t.takeException(), isNull);
    });

    testWidgets('PeriodHeader shows syncLine in line 2, with the bar while it runs', (t) async {
      await t.pumpWidget(_app(PeriodHeader(title: 'Monday', line: 'Synced 08:29', syncLine: const SyncLine('Syncing · 6 of 14 h', fraction: 0.4, running: true))));
      expect(find.text('Syncing · 6 of 14 h'), findsOneWidget);
      expect(find.text('Synced 08:29'), findsNothing);
      expect(t.widget<SandSyncBar>(find.byType(SandSyncBar)).fraction, 0.4);

      await t.pumpWidget(_app(PeriodHeader(title: 'Monday', line: 'Synced 08:29', syncLine: const SyncLine('Strap out of reach', failed: true))));
      await t.pumpAndSettle();
      expect(find.byType(SandSyncBar), findsNothing);
      expect(t.widget<Text>(find.text('Strap out of reach')).style!.color, SignalColors.dark.strain);
    });
  });
}
