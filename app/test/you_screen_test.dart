import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:training_os/devices/notify/notify_settings.dart';
import 'package:training_os/screens/you_screen.dart';

void main() {
  test('places read as a short list', () {
    expect(placesValue([]), 'Add');
    expect(placesValue(['Gym']), 'Gym');
    expect(placesValue(['Gym', 'Academy']), 'Gym and academy');
    expect(placesValue(['Gym', 'Academy', 'Pool', 'Home']), 'Gym, academy and 2 more');
  });

  test('notifications value counts the visible switches that are on', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await NotifySettings.load();
    expect(notificationsValue(s, null), '8 on · quiet 22:30');
    expect(notificationsValue(s, DateTime(2026, 10, 31, 23, 5)), '8 on · quiet 23:05');
    await s.set('N7', true);
    expect(notificationsValue(s, null), '9 on · quiet 22:30');
  });
}
