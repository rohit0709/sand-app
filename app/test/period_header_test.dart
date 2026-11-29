import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_days.dart';
import 'package:training_os/design/sand_ui.dart';
import 'package:training_os/design/signal.dart';

Widget _page({required DateTime today, required ValueNotifier<DateTime> picked, double scale = 1}) {
  final days = [for (var i = 20; i >= 0; i--) today.subtract(Duration(days: i))];
  return MaterialApp(
    theme: signalTheme(SignalColors.dark),
    builder: (context, child) =>
        MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
    home: ValueListenableBuilder<DateTime>(
      valueListenable: picked,
      builder: (context, sel, _) => SandPage(
        title: 'Today',
        tone: Tone.today,
        header: PeriodHeader(
          title: 'Monday 19 October',
          line: 'Synced 2 min ago · strap 64 %',
          dropDown: DaySwitcher(
            inCard: true,
            selected: sel,
            days: days,
            today: today,
            onSelect: (d) => picked.value = d,
          ),
        ),
        children: [for (var i = 0; i < 20; i++) SizedBox(height: 80, child: Text('row $i'))],
      ),
    ),
  );
}

void main() {
  final today = DateTime(2026, 10, 19);

  testWidgets('header opens the week, a pick closes it', (tester) async {
    final picked = ValueNotifier(today);
    await tester.pumpWidget(_page(today: today, picked: picked));
    expect(find.text('Monday 19 October'), findsOneWidget);
    expect(find.text('Today'), findsNothing);
    expect(find.byType(DaySwitcher), findsNothing);

    await tester.tap(find.text('Monday 19 October'));
    await tester.pumpAndSettle();
    expect(find.byType(DaySwitcher), findsOneWidget);
    expect(find.text('Swipe for earlier weeks'), findsOneWidget);

    await tester.tap(find.text('17'));
    await tester.pumpAndSettle();
    expect(picked.value, DateTime(2026, 10, 17));
    expect(find.byType(DaySwitcher), findsNothing);
  });

  testWidgets('scrolling past 80 closes the week', (tester) async {
    final picked = ValueNotifier(today);
    await tester.pumpWidget(_page(today: today, picked: picked));
    await tester.tap(find.text('Monday 19 October'));
    await tester.pumpAndSettle();
    expect(find.byType(DaySwitcher), findsOneWidget);

    await tester.drag(find.text('row 0'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.byType(DaySwitcher), findsNothing);
  });

  testWidgets('large text does not overflow', (tester) async {
    final picked = ValueNotifier(today);
    await tester.pumpWidget(_page(today: today, picked: picked, scale: 1.5));
    await tester.tap(find.text('Monday 19 October'));
    await tester.pumpAndSettle();
    expect(find.byType(DaySwitcher), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
