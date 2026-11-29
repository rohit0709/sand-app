import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_dashboard.dart' show TonightLine;
import 'package:training_os/design/sand_day.dart';
import 'package:training_os/design/sand_days.dart';
import 'package:training_os/design/sand_gaps.dart';
import 'package:training_os/design/sand_motion_nav.dart' show SandSyncBar;
import 'package:training_os/design/sand_parts.dart';
import 'package:training_os/design/sand_ui.dart';
import 'package:training_os/design/signal.dart';

final _today = DateTime(2026, 10, 31);
final _themes = [('light', SignalColors.light), ('dark', SignalColors.dark)];

Widget _frame(Widget child, [SignalColors? c]) => MaterialApp(
      theme: signalTheme(c ?? SignalColors.dark),
      home: Scaffold(body: Padding(padding: const EdgeInsets.all(20), child: child)),
    );

DaySwitcher _strip({Map<DateTime, DayMarkKind> marks = const {}, List<DateTime>? days, ValueChanged<DateTime>? onSelect}) => DaySwitcher(
      selected: _today,
      days: days ?? [DateTime(2026, 10, 29), DateTime(2026, 10, 30), _today],
      today: _today,
      onSelect: onSelect ?? (_) {},
      marks: marks,
    );

Finder _dot(DayMarkKind kind) => find.byWidgetPredicate((w) => w is DayMark && w.kind == kind);

/// Every canvas call a [WeekChart] makes, as (method, arguments).
List<(Symbol, List<dynamic>)> _calls(WidgetTester t) {
  final out = <(Symbol, List<dynamic>)>[];
  final box = t.renderObject(find.descendant(of: find.byType(WeekChart), matching: find.byType(CustomPaint)).first);
  expect(box, paints..everything((m, a) {
    out.add((m, a));
    return true;
  }));
  return out;
}

Iterable<Rect> _rrects(List<(Symbol, List<dynamic>)> calls) =>
    calls.where((c) => c.$1 == #drawRRect).map((c) => (c.$2[0] as RRect).outerRect);

Iterable<Rect> _hatches(List<(Symbol, List<dynamic>)> calls) =>
    calls.where((c) => c.$1 == #clipRRect).map((c) => (c.$2[0] as RRect).outerRect);

void main() {
  group('day marks', () {
    testWidgets('without marks nothing changes', (t) async {
      final picked = <DateTime>[];
      await t.pumpWidget(_frame(_strip(onSelect: picked.add)));
      await t.tap(find.text('28')); // not in days
      await t.tap(find.text('30'));
      expect(picked, [DateTime(2026, 10, 30)]);
      final dots = t.widgetList<DayMark>(find.byType(DayMark));
      expect(dots.every((m) => m.size == 4), isTrue);
    });

    for (final (name, c) in _themes) {
      testWidgets('each mark shows on the strip, $name', (t) async {
        await t.pumpWidget(_frame(
          _strip(marks: {
            DateTime(2026, 10, 27): DayMarkKind.half,
            DateTime(2026, 10, 28): DayMarkKind.empty,
            DateTime(2026, 10, 29): DayMarkKind.none,
            DateTime(2026, 10, 30): DayMarkKind.full,
          }),
          c,
        ));
        expect(_dot(DayMarkKind.half), findsOneWidget);
        expect(_dot(DayMarkKind.empty), findsOneWidget);
        expect(_dot(DayMarkKind.full), findsOneWidget);
        expect(t.widgetList<DayMark>(find.byType(DayMark)).every((m) => m.size == 5), isTrue);
        final ink = t.widget<Text>(find.text('29')).style!.color;
        expect(ink, c.textTertiary, reason: 'a not-measured day is in tertiary, unlike a day that cannot be picked');
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('a not-measured day can be picked; an unmarked empty day cannot', (t) async {
      final picked = <DateTime>[];
      await t.pumpWidget(_frame(_strip(marks: {DateTime(2026, 10, 27): DayMarkKind.none}, onSelect: picked.add)));
      await t.tap(find.text('27'));
      await t.tap(find.text('26'));
      expect(picked, [DateTime(2026, 10, 27)]);
    });

    testWidgets('a mark older than the oldest day can be reached', (t) async {
      await t.pumpWidget(_frame(_strip(marks: {DateTime(2026, 10, 12): DayMarkKind.none})));
      await t.fling(find.text('30'), const Offset(400, 0), 1000);
      await t.pumpAndSettle();
      await t.fling(find.text('23'), const Offset(400, 0), 1000);
      await t.pumpAndSettle();
      expect(find.text('12'), findsOneWidget);
    });

    testWidgets('keys need not be midnight, and a future mark is dropped', (t) async {
      final picked = <DateTime>[];
      await t.pumpWidget(_frame(DaySwitcher(
        selected: _today,
        days: [_today],
        today: _today,
        onSelect: picked.add,
        marks: {DateTime(2026, 10, 27, 14, 10): DayMarkKind.none, DateTime(2026, 11, 2): DayMarkKind.half},
      )));
      await t.tap(find.text('27'));
      expect(picked, [DateTime(2026, 10, 27)]);
      expect(_dot(DayMarkKind.half), findsNothing);
    });

    testWidgets('the screen reader hears the mark', (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(_frame(_strip(marks: {
        DateTime(2026, 10, 27): DayMarkKind.half,
        DateTime(2026, 10, 28): DayMarkKind.empty,
        DateTime(2026, 10, 29): DayMarkKind.none,
      })));
      expect(find.bySemanticsLabel('27 October, partly measured'), findsOneWidget);
      expect(find.bySemanticsLabel('28 October, not downloaded yet'), findsOneWidget);
      expect(find.bySemanticsLabel('29 October, not measured'), findsOneWidget);
      expect(find.bySemanticsLabel('26 October, nothing recorded'), findsOneWidget);
      handle.dispose();
    });

    for (final (name, c) in _themes) {
      testWidgets('the calendar takes the same marks, $name', (t) async {
        DateTime? got;
        await t.pumpWidget(MaterialApp(
          theme: signalTheme(c),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => got = await showDayCalendar(
                context,
                selected: _today,
                days: [_today],
                today: _today,
                marks: {
                  DateTime(2026, 9, 28): DayMarkKind.half,
                  DateTime(2026, 10, 27): DayMarkKind.none,
                  DateTime(2026, 10, 28): DayMarkKind.empty,
                },
              ),
              child: const Text('open'),
            ),
          ),
        ));
        await t.tap(find.text('open'));
        await t.pumpAndSettle();
        expect(find.text('September'), findsOneWidget, reason: 'months reach back to the oldest mark');
        expect(_dot(DayMarkKind.half), findsOneWidget);
        expect(_dot(DayMarkKind.empty), findsOneWidget);
        await t.tap(find.text('26').last); // no mark, not in days
        await t.pump();
        expect(got, isNull);
        await t.tap(find.text('27').last);
        await t.pumpAndSettle();
        expect(got, DateTime(2026, 10, 27));
      });
    }
  });

  group('WeekChart', () {
    const done = <double?>[4, 0, null, 8, null, null, null];
    const none = <double?>[null, null, null, null, null, null, null];

    Widget chart({Map<int, DayMarkKind> marks = const {}, List<double?> planned = none, int today = 4, SignalColors? c, String? label}) => _frame(
          SizedBox(
            width: 350,
            child: WeekChart(done: done, planned: planned, todayIndex: today, usualDay: const (5, 7), marks: marks, semanticLabel: label),
          ),
          c,
        );

    testWidgets('without marks there is no slot and no hatch', (t) async {
      await t.pumpWidget(chart());
      final calls = _calls(t);
      expect(_hatches(calls), isEmpty);
      expect(calls.where((c) => c.$1 == #drawPath), isEmpty);
    });

    for (final (name, c) in _themes) {
      testWidgets('a day not measured is a dashed slot, not a zero, $name', (t) async {
        await t.pumpWidget(chart(c: c));
        final plain = _rrects(_calls(t)).where((r) => r.height == 3).length;
        await t.pumpWidget(chart(c: c, marks: {1: DayMarkKind.none, 2: DayMarkKind.empty}));
        final calls = _calls(t);
        expect(_rrects(calls).where((r) => r.height == 3).length, plain - 2, reason: 'no zero stub on those days');
        expect(calls.where((c) => c.$1 == #drawPath), isNotEmpty);
        expect(t.takeException(), isNull);
      });

      testWidgets('a partial day has a hatched cap above it, $name', (t) async {
        await t.pumpWidget(chart(c: c, marks: {3: DayMarkKind.half}));
        final calls = _calls(t);
        final caps = _hatches(calls).toList();
        expect(caps, hasLength(1));
        expect(caps.single.top, greaterThanOrEqualTo(0), reason: 'the tallest column leaves the cap room');
        final bar = _rrects(calls).firstWhere((r) => r.left == caps.single.left && r.height > 3);
        expect(caps.single.top, lessThan(bar.top));
      });
    }

    testWidgets('Load on a not-measured day stays: it is capped, not hidden', (t) async {
      await t.pumpWidget(chart(marks: {0: DayMarkKind.none}));
      expect(_hatches(_calls(t)), hasLength(1));
    });

    testWidgets('today can still be trained: its plan beats the slot', (t) async {
      await t.pumpWidget(chart(marks: {4: DayMarkKind.none}, planned: const [null, null, null, null, 6, null, null]));
      expect(t.widget<Text>(find.text('F')).style!.color, SignalColors.dark.text);
      await t.pumpWidget(chart(marks: {4: DayMarkKind.none}));
      expect(t.widget<Text>(find.text('F')).style!.color, SignalColors.dark.textTertiary, reason: 'the label goes tertiary with the slot');
    });

    testWidgets('the label counts what is missing', (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(chart(label: 'Load per day this week', marks: {1: DayMarkKind.none, 2: DayMarkKind.none, 3: DayMarkKind.half}));
      expect(find.bySemanticsLabel('Load per day this week, 2 days not measured, 1 day partly measured'), findsOneWidget);
      handle.dispose();
    });
  });

  group('PeriodHeader.onLineTap', () {
    Widget header({VoidCallback? onLineTap, SyncLine? sync, String? line = 'Synced 2 min ago · strap 64 %', SignalColors? c}) => _frame(
          PeriodHeader(
            title: 'Monday 19 October',
            line: line,
            onLineTap: onLineTap,
            syncLine: sync,
            dropDown: const Text('the week'),
          ),
          c,
        );

    for (final (name, c) in _themes) {
      testWidgets('the line and the title each do their own thing, $name', (t) async {
        var taps = 0;
        await t.pumpWidget(header(onLineTap: () => taps++, c: c));
        await t.tap(find.text('Synced 2 min ago · strap 64 %'));
        await t.pumpAndSettle();
        expect(taps, 1);
        expect(find.text('the week'), findsNothing);
        await t.tap(find.text('Monday 19 October'));
        await t.pumpAndSettle();
        expect(taps, 1);
        expect(find.text('the week'), findsOneWidget);
      });
    }

    testWidgets('without it the whole block opens the week, as before', (t) async {
      await t.pumpWidget(header());
      await t.tap(find.text('Synced 2 min ago · strap 64 %'));
      await t.pumpAndSettle();
      expect(find.text('the week'), findsOneWidget);
    });

    testWidgets('it does not move the line', (t) async {
      await t.pumpWidget(header());
      final before = t.getTopLeft(find.text('Synced 2 min ago · strap 64 %'));
      final title = t.getTopLeft(find.text('Monday 19 October'));
      final bottom = t.getBottomLeft(find.byType(PeriodHeader));
      await t.pumpWidget(header(onLineTap: () {}));
      expect(t.getTopLeft(find.text('Synced 2 min ago · strap 64 %')), before);
      expect(t.getTopLeft(find.text('Monday 19 October')), title);
      expect(t.getBottomLeft(find.byType(PeriodHeader)), bottom);
    });

    testWidgets('the target is at least 44 pt tall, and the week closes that room', (t) async {
      var taps = 0;
      await t.pumpWidget(header(onLineTap: () => taps++));
      final line = t.getBottomLeft(find.text('Synced 2 min ago · strap 64 %'));
      await t.tapAt(line + const Offset(4, 26));
      expect(taps, 1);
      await t.tapAt(line + const Offset(4, 3));
      expect(taps, 2);
      await t.tap(find.text('Monday 19 October'));
      await t.pumpAndSettle();
      await t.tapAt(t.getBottomLeft(find.byType(PeriodHeader)) - const Offset(-4, 8));
      expect(taps, 2);
    });

    testWidgets('it works over a sync line, which keeps its behaviour', (t) async {
      var taps = 0;
      await t.pumpWidget(header(onLineTap: () => taps++, sync: const SyncLine('Syncing · 6 of 14 h', fraction: 0.4, running: true)));
      await t.pump();
      expect(find.byType(SandSyncBar), findsOneWidget);
      expect(find.text('Synced 2 min ago · strap 64 %'), findsNothing);
      await t.tap(find.text('Syncing · 6 of 14 h'));
      expect(taps, 1);
    });

    testWidgets('with no line there is no target', (t) async {
      var taps = 0;
      await t.pumpWidget(header(onLineTap: () => taps++, line: null));
      await t.tap(find.text('Monday 19 October'));
      await t.pumpAndSettle();
      expect(taps, 0);
      expect(find.text('the week'), findsOneWidget);
    });

    testWidgets('the line is its own button for a screen reader', (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(header(onLineTap: () {}));
      expect(find.bySemanticsLabel('Synced 2 min ago · strap 64 %'), findsOneWidget);
      expect(find.bySemanticsLabel('Monday 19 October, show the week'), findsOneWidget);
      handle.dispose();
    });
  });

  group('TonightCard.late', () {
    for (final (name, c) in _themes) {
      testWidgets('no clock time, the need only, $name', (t) async {
        var taps = 0;
        await t.pumpWidget(_frame(TonightCard.late(need: '7 h 50 m of sleep', onTap: () => taps++), c));
        expect(find.textContaining('as soon as you can', findRichText: true), findsOneWidget);
        expect(find.text('7 h 50 m of sleep'), findsOneWidget);
        expect(find.textContaining('In bed by', findRichText: true), findsNothing);
        expect(find.byType(TonightLine), findsNothing);
        await t.tap(find.byType(TonightCard));
        expect(taps, 1);
      });
    }
  });
}
