import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_motion_nav.dart' show SandPull;
import 'package:training_os/design/sand_ui.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/tab_common.dart';

void main() {
  testWidgets('the header line says Syncing, then Synced just now, then its own line', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: signalTheme(SignalColors.dark),
      home: Scaffold(body: PullSyncHeader(builder: (sync) => PeriodHeader(title: 'Monday', line: 'Usual line', syncLine: sync))),
    ));
    expect(find.text('Usual line'), findsOneWidget);

    SandPull.syncing.value = true;
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Syncing'), findsOneWidget);

    SandPull.syncing.value = false;
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Synced just now'), findsOneWidget);

    await tester.pump(PullSyncHeader.doneFor + const Duration(seconds: 1));
    expect(find.text('Usual line'), findsOneWidget);
  });
}
