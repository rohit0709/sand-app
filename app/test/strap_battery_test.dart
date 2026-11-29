import 'package:flutter_test/flutter_test.dart';
import 'package:strap/strap.dart';
import 'package:training_os/devices/whoop4_link.dart';

// Charging and pack state, replayed from sequences seen in this strap's own
// log (2026-10-17). See docs/devices/whoop4-battery.md.
void main() {
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  // What each event says about the battery, as packages/strap reads it.
  BatteryNews ev(String event, int ts, {bool? charging, bool? pack}) =>
      BatteryNews(charging: charging, packOn: pack, at: ts);
  BatteryNews level(bool charging, int ts) => BatteryNews(pct: 60.0, mv: 3900, charging: charging, at: ts);

  test('pack removed means not charging, and stays so', () {
    final l = Whoop4Link();
    l.absorbBatteryForTest(ev('BATTERY_PACK_CONNECTED', now - 300, pack: true));
    l.absorbBatteryForTest(ev('CHARGING_ON', now - 300, charging: true));
    l.absorbBatteryForTest(level(true, now - 200));
    l.absorbBatteryForTest(ev('BATTERY_PACK_REMOVED', now - 100, pack: false));
    expect(l.packAttached, isFalse);
    expect(l.charging, isFalse);
  });

  test('a late-arriving older event does not override a newer one', () {
    final l = Whoop4Link();
    l.absorbBatteryForTest(level(true, now - 10));
    l.absorbBatteryForTest(ev('CHARGING_OFF', now - 120, charging: false));
    expect(l.charging, isTrue);
    expect(l.packAttached, isTrue);
  });

  test('pack on with a full strap: attached, not charging', () {
    final l = Whoop4Link();
    l.absorbBatteryForTest(ev('BATTERY_PACK_CONNECTED', now - 400, pack: true));
    l.absorbBatteryForTest(ev('CHARGING_OFF', now - 60, charging: false));
    expect(l.packAttached, isTrue);
    expect(l.charging, isFalse);
  });

  test('old replayed events wait for the download to end, then the newest applies', () {
    final l = Whoop4Link();
    final day = 86400;
    l.absorbBatteryForTest(ev('CHARGING_ON', now - 40 * day, charging: true));
    l.absorbBatteryForTest(ev('BATTERY_PACK_CONNECTED', now - 40 * day, pack: true));
    expect(l.charging, isNull, reason: 'no flicker while the backlog drains');
    l.absorbBatteryForTest(ev('BATTERY_PACK_REMOVED', now - 2 * 3600, pack: false));
    l.endDownloadForTest();
    expect(l.packAttached, isFalse);
    expect(l.charging, isFalse);
  });

  test('a live event during a download beats older replayed ones', () {
    final l = Whoop4Link();
    l.absorbBatteryForTest(ev('BATTERY_PACK_REMOVED', now - 3600, pack: false));
    l.absorbBatteryForTest(level(true, now - 5));
    l.endDownloadForTest();
    expect(l.charging, isTrue);
    expect(l.packAttached, isTrue);
  });

  // 2026-10-31: the strap ran flat on 26 Oct and came back with its clock
  // 36 h ahead, logging its charging events at that wrong time.
  test('events dated ahead of the phone are ignored', () {
    final l = Whoop4Link();
    final ahead = now + 36 * 3600;
    l.absorbBatteryForTest(ev('BATTERY_PACK_CONNECTED', ahead, pack: true));
    l.absorbBatteryForTest(ev('CHARGING_ON', ahead, charging: true));
    l.endDownloadForTest();
    expect(l.charging, isNull);
    l.absorbBatteryForTest(level(false, now - 5));
    expect(l.charging, isFalse);
  });

  test('replayed events with the same time: the last one wins', () {
    final l = Whoop4Link();
    final t = now - 3600;
    l.absorbBatteryForTest(ev('BATTERY_PACK_CONNECTED', t, pack: true));
    l.absorbBatteryForTest(ev('CHARGING_ON', t, charging: true));
    l.absorbBatteryForTest(ev('BATTERY_PACK_REMOVED', t, pack: false));
    l.absorbBatteryForTest(ev('CHARGING_OFF', t, charging: false));
    l.endDownloadForTest();
    expect(l.packAttached, isFalse);
    expect(l.charging, isFalse);
  });
}
