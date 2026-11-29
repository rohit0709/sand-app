import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:training_os/devices/notifications.dart';
import 'package:training_os/devices/notify/notify_service.dart';
import 'package:training_os/devices/notify/notify_settings.dart';
import 'package:training_os/devices/whoop4_link.dart';

class FakeNotes extends SandNotifications {
  final scheduled = <String, DateTime?>{};
  final cancelled = <String>[];
  int asked = 0;

  @override
  Future<void> schedule(SandNote n, {DateTime? at}) async => scheduled[n.id] = at;

  @override
  Future<void> cancel(String id) async => cancelled.add(id);

  @override
  Future<bool> requestPermission() async {
    asked++;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('writes the default switches, and with no strap paired sends nothing', () async {
    final notes = FakeNotes();
    final s = NotifyService(link: Whoop4Link(), notes: notes);
    await s.start();
    addTearDown(s.dispose);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('notify.N1'), isTrue);
    expect(prefs.getBool('notify.N7'), isFalse);
    expect(prefs.getKeys().where((k) => k.startsWith('notify.N')), hasLength(NotifySettings.defaults.length));
    expect(notes.scheduled, isEmpty);
  });

  test('a switch set to off is obeyed', () async {
    SharedPreferences.setMockInitialValues({'notify.N4': false});
    final settings = await NotifySettings.load();
    expect(settings.on('N4'), isFalse);
    expect(settings.on('N3'), isTrue);
    await settings.set('N7', true);
    expect((await SharedPreferences.getInstance()).getBool('notify.N7'), isTrue);
  });
}
