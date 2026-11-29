import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:training_os/data/profile.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/profile_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => profile.value = const ProfileData());

  testWidgets('saving Body keeps the eating goal and sets, then clears, the initial', (tester) async {
    SharedPreferences.setMockInitialValues({});
    profile.value = const ProfileData(goal: NutritionGoal.lose);
    await tester.pumpWidget(MaterialApp(theme: signalTheme(SignalColors.light), home: const ProfileScreen()));
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, 'r');
    await tester.pump();
    expect(profile.value.goal, NutritionGoal.lose);
    expect(profile.value.initial, 'R');

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pump();
    expect(profile.value.initial, isNull);
    expect(profile.value.goal, NutritionGoal.lose);
  });
}
