import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_bjj.dart';
import 'package:training_os/design/signal.dart';

Widget _frame(Widget child, {bool dark = false}) => MaterialApp(
  theme: signalTheme(dark ? SignalColors.dark : SignalColors.light),
  home: Scaffold(
    body: SingleChildScrollView(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(393, 852);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

const _usualGot = ['Armbar', 'Triangle', 'Rear naked', 'Kimura'];
const _usualCaught = ['Rear naked', 'Guillotine', 'Armbar', 'Kimura'];

Map<String, Widget Function()> _parts() => {
  'hero': () => const RoundPlanHero(count: 6, roundSec: 300, restSec: 60),
  'hero open': () => const RoundPlanHero(roundSec: 300, restSec: 60),
  'timeline': () => const RoundTimeline(count: 6, roundSec: 300, restSec: 60, endsText: 'done about 19:17'),
  'timeline open': () => const RoundTimeline(roundSec: 300, restSec: 15, endsText: 'until you stop'),
  'wheels': () => PlanWheels(count: 6, roundSec: 300, restSec: 60, onChanged: (_) {}),
  'presets': () => PlanPresets(
    presets: const [
      (name: 'Last class', count: 6, roundSec: 300, restSec: 60),
      (name: 'Most used', count: 5, roundSec: 360, restSec: 60),
      (name: 'Program', count: null, roundSec: 300, restSec: 30),
    ],
    current: (count: 6, roundSec: 300, restSec: 60),
    onPick: (_) {},
  ),
  'goal': () => GoalLine(text: 'Drop in the minute after: beat 27', onChange: () {}),
  'start': () => StartRoundsButton(onTap: () {}),
  'segments': () => const RoundSegments(planned: 6, done: 2, satOut: {3}, next: 2),
  'ring': () => const PhaseRing(secondsLeft: 41, secondsTotal: 60, rest: true, caption: 'rest left'),
  'ring round': () => const PhaseRing(secondsLeft: 108, secondsTotal: 300, rest: false, caption: 'left'),
  'rest log': () => RestLog(
    round: 3,
    usualGot: _usualGot,
    usualCaught: _usualCaught,
    got: const {'Triangle': 2},
    caught: const {'Kimura': 1},
    place: 'even',
    effort: 7,
    onSub: (_, _) {},
    onNoSubs: () {},
    onPlace: (_) {},
    onEffort: (_) {},
  ),
  'strip': () => RoundStrip(
    rounds: const [
      (start: 0, end: 300, satOut: false, logged: true),
      (start: 360, end: 660, satOut: false, logged: false),
      (start: 720, end: 900, satOut: false, logged: true),
      (start: 960, end: 1260, satOut: true, logged: false),
      (start: 1320, end: 1620, satOut: false, logged: true),
      (start: 1680, end: 1980, satOut: false, logged: true),
    ],
    selected: 1,
    onPick: (_) {},
  ),
  'effort': () => EffortRow(value: 9, onPick: (_) {}),
  'sub chips': () => SubChips(
    subs: const [(by: 'me', name: 'Triangle'), (by: 'them', name: 'Rear naked')],
    usualGot: _usualGot,
    usualCaught: _usualCaught,
    onAdd: (_, _) {},
    onRemove: (_) {},
    onAll: (_) {},
  ),
  'moves': () => MovePicker(
    position: 'Guard',
    moves: const {
      'Guard': [(name: 'Triangle', note: 'drilled 4 times'), (name: 'Scissor sweep', note: 'last on 14 Oct')],
      'Mount': [(name: 'Americana', note: 'drilled twice')],
    },
    picked: const {'Triangle', 'Americana'},
    onPosition: (_) {},
    onToggle: (_) {},
    onNew: () {},
  ),
  'tweaks': () => TweakTiles(hurt: const {'Knee': 'Left', 'Neck': 'Hurts'}, onToggle: (_) {}, onNone: () {}),
};

void main() {
  for (final dark in [false, true]) {
    for (final e in _parts().entries) {
      testWidgets('${e.key} fits 393 pt wide, ${dark ? 'dark' : 'light'}', (t) async {
        _phone(t);
        await t.pumpWidget(_frame(e.value(), dark: dark));
        await t.pump(const Duration(milliseconds: 600));
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('turning a wheel by one item reports the new plan', (t) async {
    _phone(t);
    RoundPlan? got;
    await t.pumpWidget(_frame(PlanWheels(count: 6, roundSec: 300, restSec: 60, onChanged: (p) => got = p)));
    await t.pump();
    await t.drag(find.byKey(const ValueKey('wheel-count')), const Offset(0, -40));
    await t.pumpAndSettle();
    expect(got, isNotNull);
    expect(got!.count, 7);
    expect(got!.roundSec, 300);
    expect(got!.restSec, 60);
    await t.drag(find.byKey(const ValueKey('wheel-rest')), const Offset(0, 40));
    await t.pumpAndSettle();
    expect(got!.restSec, 45);
    expect(got!.count, 7);
  });

  testWidgets('wheels stay put when the plan changes from outside', (t) async {
    _phone(t);
    final seen = <RoundPlan>[];
    Widget wheels(int? count) => _frame(PlanWheels(count: count, roundSec: 300, restSec: 60, onChanged: seen.add));
    await t.pumpWidget(wheels(6));
    await t.pumpWidget(wheels(null));
    await t.pumpAndSettle();
    expect(seen, isEmpty);
    expect(find.text('∞'), findsWidgets);
  });

  testWidgets('tapping Triangle in the rest log reports the sub', (t) async {
    _phone(t);
    final subs = <(String, String)>[];
    await t.pumpWidget(
      _frame(
        RestLog(
          round: 3,
          usualGot: _usualGot,
          usualCaught: _usualCaught,
          onSub: (by, name) => subs.add((by, name)),
          onNoSubs: () {},
          onPlace: (_) {},
          onEffort: (_) {},
        ),
      ),
    );
    expect(find.text('Log round 3'), findsOneWidget);
    expect(find.textContaining('left: subs, top or bottom, effort'), findsOneWidget);
    await t.tap(find.text('Triangle'));
    expect(subs, [('me', 'Triangle')]);
    await t.tap(find.text('Guillotine'));
    expect(subs.last, ('them', 'Guillotine'));
  });

  testWidgets('rest log shows ×2 and the logged state', (t) async {
    _phone(t);
    await t.pumpWidget(
      _frame(
        RestLog(
          round: 2,
          usualGot: _usualGot,
          usualCaught: _usualCaught,
          got: const {'Triangle': 2},
          place: 'top',
          effort: 4,
          onSub: (_, _) {},
          onNoSubs: () {},
          onPlace: (_) {},
          onEffort: (_) {},
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Triangle ×2'), findsOneWidget);
    expect(find.text('✓ logged'), findsOneWidget);
  });

  testWidgets('round strip widths are proportional to the round seconds', (t) async {
    _phone(t);
    const rounds = [
      (start: 0, end: 300, satOut: false, logged: true),
      (start: 360, end: 540, satOut: false, logged: false),
      (start: 600, end: 1000, satOut: true, logged: false),
    ];
    int? picked;
    await t.pumpWidget(_frame(RoundStrip(rounds: rounds, selected: 0, onPick: (i) => picked = i)));
    final w = [for (var i = 0; i < 3; i++) t.getSize(find.byKey(ValueKey('round-strip-$i'))).width];
    const secs = [300, 180, 400];
    final k = w[0] / secs[0];
    for (var i = 0; i < 3; i++) {
      expect(w[i], closeTo(secs[i] * k, 1));
    }
    expect(w[0] + (360 - 300) * k + w[1] + (600 - 540) * k + w[2], closeTo(361, 1));
    await t.tap(find.byKey(const ValueKey('round-strip-1')));
    expect(picked, 1);
  });

  testWidgets('tweak tiles: Nothing hurts and a part', (t) async {
    _phone(t);
    var none = 0;
    final parts = <String>[];
    await t.pumpWidget(_frame(TweakTiles(hurt: const {}, onToggle: parts.add, onNone: () => none++)));
    await t.tap(find.text('Nothing hurts'));
    expect(none, 1);
    await t.tap(find.text('Shoulder'));
    expect(parts, ['Shoulder']);
  });

  testWidgets('sub chips: add through the inline pick, remove, all subs', (t) async {
    _phone(t);
    final added = <(String, String)>[];
    final removed = <int>[];
    final all = <String>[];
    await t.pumpWidget(
      _frame(
        SubChips(
          subs: const [(by: 'me', name: 'Kimura')],
          usualGot: _usualGot,
          usualCaught: _usualCaught,
          onAdd: (b, n) => added.add((b, n)),
          onRemove: removed.add,
          onAll: all.add,
        ),
      ),
    );
    await t.tap(find.text('Got · Kimura ×'));
    expect(removed, [0]);
    await t.tap(find.text('+ Got caught'));
    await t.pump();
    await t.tap(find.text('Guillotine'));
    expect(added, [('them', 'Guillotine')]);
    await t.pump();
    await t.tap(find.text('+ I got one'));
    await t.pump();
    await t.tap(find.text('All subs…'));
    expect(all, ['me']);
  });

  testWidgets('move picker toggles a move, switches position, adds new', (t) async {
    _phone(t);
    final toggled = <String>[];
    String? pos;
    var made = 0;
    await t.pumpWidget(
      _frame(
        MovePicker(
          position: 'Guard',
          moves: const {
            'Guard': [(name: 'Triangle', note: 'drilled 4 times')],
          },
          picked: const {},
          onPosition: (p) => pos = p,
          onToggle: toggled.add,
          onNew: () => made++,
        ),
      ),
    );
    expect(find.text('Nothing picked yet'), findsOneWidget);
    await t.tap(find.text('Triangle'));
    await t.tap(find.text('Mount'));
    await t.tap(find.text('+ New move'));
    expect(toggled, ['Triangle']);
    expect(pos, 'Mount');
    expect(made, 1);
  });

  testWidgets('effort row reports the tapped number', (t) async {
    _phone(t);
    final picked = <int>[];
    await t.pumpWidget(_frame(EffortRow(onPick: picked.add)));
    await t.tap(find.text('4'));
    await t.tap(find.text('10'));
    expect(picked, [4, 10]);
  });

  testWidgets('every tap target is at least 44 pt', (t) async {
    _phone(t);
    await t.pumpWidget(_frame(EffortRow(value: 5, onPick: (_) {})));
    for (var v = 4; v <= 10; v++) {
      final s = t.getSize(find.ancestor(of: find.text('$v'), matching: find.byType(ConstrainedBox)).first);
      expect(s.height, greaterThanOrEqualTo(44));
    }
    expect(t.getSize(find.byType(EffortRow)).height, greaterThanOrEqualTo(44));
    await t.pumpWidget(_frame(GoalLine(text: 'x', onChange: () {})));
    expect(t.getSize(find.ancestor(of: find.text('Change'), matching: find.byType(Container)).first).height, greaterThanOrEqualTo(44));
  });

  testWidgets('start button glows and stops cleanly', (t) async {
    _phone(t);
    var taps = 0;
    await t.pumpWidget(_frame(StartRoundsButton(onTap: () => taps++)));
    await t.pump(const Duration(milliseconds: 1200));
    await t.tap(find.text('Start round 1'));
    expect(taps, 1);
    await t.pumpWidget(const SizedBox());
  });

  test('plan constants', () {
    expect(kRoundCounts.last, isNull);
    expect(kRoundLengths.first, 120);
    expect(kRestLengths, contains(60));
    expect(kTweakParts.length, 8);
    expect(planMinutes(6, 300, 60), 35);
  });
}
