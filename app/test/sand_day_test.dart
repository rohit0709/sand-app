import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_day.dart';
import 'package:training_os/design/sand_icons.dart';
import 'package:training_os/design/signal.dart';

Widget _host(SignalColors c, Widget child, {double width = 350, double scale = 1}) => MaterialApp(
  theme: signalTheme(c),
  home: MediaQuery(
    data: MediaQueryData(size: Size(width, 800), textScaler: TextScaler.linear(scale)),
    child: Scaffold(
      backgroundColor: c.canvas,
      body: Center(
        child: SizedBox(
          width: width,
          child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    ),
  ),
);

void main() {
  // Real Geist metrics; the test font is far wider and would overflow everything.
  setUpAll(() async {
    final bytes = File('assets/fonts/Geist.ttf').readAsBytesSync();
    await (FontLoader('Geist')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  final day = DateTime(2026, 10, 20, 22, 30);
  final all = <String, Widget Function(Color)>{
    'next': (g) => NextCard(
      when: 'Next · 18:30',
      program: 'Strength block, week 3',
      title: 'Upper body, heavy',
      usualCost: 18,
      room: 24,
      onStart: () {},
      missed: MissedSession(title: 'Morning run', planned: '07:30', onLater: () {}, onSkip: () {}),
    ),
    'agenda': (g) => DayAgenda(
      note: '2 of 4 done',
      children: [
        AgendaRow(
          time: '07:10',
          icon: SandIcons.walk,
          tint: g,
          title: 'Walk',
          detail: '35 min · 3.1 km',
          chip: '+ 4 pts',
          chipKind: AgendaChip.refill,
        ),
        const NowRow(time: '12:41'),
        AgendaQuestion(
          time: '12:40',
          icon: SandIcons.run,
          tint: g,
          title: 'Did you walk at 12:40?',
          onYes: () {},
          onOther: () {},
        ),
        AgendaRow(
          time: '18:30',
          icon: SandIcons.lift,
          tint: g,
          title: 'Upper body, heavy',
          toCome: true,
          chip: 'about 18 pts',
          chipKind: AgendaChip.plan,
        ),
        AgendaRow(
          time: '19:35',
          icon: SandIcons.best,
          tint: g,
          title: 'Bench press',
          chip: 'Record',
          chipKind: AgendaChip.record,
        ),
        AgendaRow(
          time: '20:00',
          icon: SandIcons.ride,
          tint: g,
          title: 'Ride',
          chip: '12 pts',
          chipKind: AgendaChip.cost,
        ),
        AgendaMore(text: 'Show 3 more', onTap: () {}),
      ],
    ),
    'done': (g) => DoneCard(
      when: 'Done · 18:30 – 19:35',
      program: 'Strength block',
      title: 'Upper body, heavy',
      stats: [('time', '1 h 05 m', null), ('cost', '17 pts', g), ('avg HR', '121 bpm', null), ('sets', '18', null)],
      record: DoneRecord(title: 'New bench record', detail: '100 kg × 5', onTap: () {}),
      felt: 'Felt hard, 8 of 10',
      onTap: () {},
    ),
    'live': (g) => LiveSessionCard(
      elapsed: 'In session · 22 min',
      program: 'Strength block',
      title: 'Upper body, heavy',
      hr: 132,
      hrWord: 'working',
      hrCurve: const [90, 100, 118, 130, 125, 132],
      set: const LiveSet(
        exercise: 'Bench press',
        setLabel: 'set 3 of 4',
        target: '100 kg × 5',
        isRecord: true,
        setsDone: 2,
        setsTotal: 4,
      ),
      restLeft: const Duration(seconds: 74),
      onSetDone: () {},
      onOpen: () {},
      loadLine: 'About 11 pts so far',
    ),
    'tonight': (g) => TonightCard(
      inBed: day,
      windDown: day.subtract(const Duration(minutes: 45)),
      asleep: day.add(const Duration(minutes: 15)),
      wake: day.add(const Duration(hours: 8)),
      need: '7 h 50 m of sleep',
      parts: const [('Your usual need', '7 h 30 m'), ('Repay', '+ 20 m')],
      tomorrow: '58–72',
    ),
  };

  for (final (name, c) in [('light', SignalColors.light), ('dark', SignalColors.dark)]) {
    for (final (label, width, scale) in [
      ('350 wide', 350.0, 1.0),
      ('text 1.5', 390.0, 1.5),
      ('350 and 1.5', 350.0, 1.5),
    ]) {
      for (final e in all.entries) {
        testWidgets('${e.key}, $name, $label: no overflow', (t) async {
          await t.pumpWidget(_host(c, e.value(c.strain), width: width, scale: scale));
          await t.pump();
          final err = t.takeException();
          if (err != null) debugPrint(err is FlutterError ? err.toStringDeep() : '$err');
          expect(err, isNull);
        });
      }
    }
  }

  testWidgets('NextCard without a cost has no bar and no cost line', (t) async {
    await t.pumpWidget(_host(SignalColors.light, NextCard(when: 'Next · 18:30', title: 'Run', onStart: () {})));
    expect(find.byKey(const ValueKey('cost-bar')), findsNothing);
    expect(find.textContaining('Usually about'), findsNothing);
  });

  testWidgets('NextCard with room under the cost shows the tick', (t) async {
    await t.pumpWidget(
      _host(SignalColors.light, NextCard(when: 'Next', title: 'Run', usualCost: 20, room: 8, onStart: () {})),
    );
    expect(find.byKey(const ValueKey('room-tick')), findsOneWidget);
    expect(find.text('Usually about 20 pts. About 8 of today\'s room is left.'), findsOneWidget);
  });

  testWidgets('NextCard with room over the cost has no tick', (t) async {
    await t.pumpWidget(
      _host(SignalColors.light, NextCard(when: 'Next', title: 'Run', usualCost: 8, room: 20, onStart: () {})),
    );
    expect(find.byKey(const ValueKey('room-tick')), findsNothing);
    expect(find.text('Usually about 8 pts, inside today\'s room of about 20.'), findsOneWidget);
  });

  testWidgets('Later and Skip hide when their callbacks are null', (t) async {
    await t.pumpWidget(
      _host(
        SignalColors.light,
        NextCard(
          when: 'Next',
          title: 'Run',
          onStart: () {},
          missed: const MissedSession(title: 'Swim', planned: '07:00'),
        ),
      ),
    );
    expect(find.text('Later'), findsNothing);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('planned 07:00, not done'), findsOneWidget);
    await t.pumpWidget(
      _host(
        SignalColors.light,
        NextCard(
          when: 'Next',
          title: 'Run',
          onStart: () {},
          missed: MissedSession(title: 'Swim', planned: '07:00', onLater: () {}),
        ),
      ),
    );
    expect(find.text('Later'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
  });

  testWidgets('Start calls onStart', (t) async {
    var n = 0;
    await t.pumpWidget(_host(SignalColors.light, NextCard(when: 'Next', title: 'Run', onStart: () => n++)));
    await t.tap(find.text('Start'));
    expect(n, 1);
  });

  testWidgets('AgendaQuestion calls onYes and onOther', (t) async {
    var yes = 0, other = 0;
    await t.pumpWidget(
      _host(
        SignalColors.light,
        AgendaQuestion(
          time: '12:40',
          icon: SandIcons.walk,
          tint: Colors.green,
          title: 'Did you walk?',
          onYes: () => yes++,
          onOther: () => other++,
        ),
      ),
    );
    await t.tap(find.text('Yes'));
    await t.tap(find.text('Something else'));
    expect((yes, other), (1, 1));
  });
}
