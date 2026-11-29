import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/devices/notify/notify_settings.dart';
import 'package:training_os/screens/notifications_screen.dart';

void main() {
  testWidgets('every switch shows its default and writes NotifySettings', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final settings = await NotifySettings.load();
    await tester.pumpWidget(MaterialApp(theme: signalTheme(SignalColors.dark), home: NotificationsScreen(settings: settings)));
    await tester.pump();

    expect(find.text('Charge before bed'), findsOneWidget);
    expect(find.text('Strap back'), findsOneWidget);
    expect(find.text('Evening check'), findsOneWidget);
    expect(find.text('From your bedtime to your usual wake.'), findsOneWidget);
    // Every switchable id has a row.
    final ids = [for (final g in kNotificationGroups) for (final r in g.$2) r.$1];
    expect(ids.toSet(), {for (final k in NotifySettings.defaults.keys) if (k != 'N13') k});

    expect(settings.on('N1'), true);
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    expect(settings.on('N1'), false);
    expect(settings.on('N12'), false);
    await tester.tap(find.byType(Switch).at(7));
    await tester.pump();
    expect(settings.on('N12'), true);
  });
}
