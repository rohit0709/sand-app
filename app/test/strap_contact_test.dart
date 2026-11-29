import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:training_os/devices/strap_contact.dart';
import 'package:training_os/devices/whoop4_link.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final t0 = DateTime(2026, 10, 26, 8, 0);

  test('contact is updated at most once a minute unless the state changes', () {
    final l = Whoop4Link()..batteryPct = 40;
    l.touchContactForTest(t0);
    l.touchContactForTest(t0.add(const Duration(seconds: 30)));
    expect(l.lastContact!.at, t0);
    l.batteryPct = 39;
    l.touchContactForTest(t0.add(const Duration(seconds: 40)));
    expect(l.lastContact!.at, t0.add(const Duration(seconds: 40)));
    expect(l.lastContact!.pct, 39);
    l.touchContactForTest(t0.add(const Duration(seconds: 101)));
    expect(l.lastContact!.at, t0.add(const Duration(seconds: 101)));
  });

  test('a silence of 10 min or more becomes an away span, with what points to flat', () {
    final l = Whoop4Link()
      ..batteryPct = 3
      ..charging = false;
    l.touchContactForTest(t0);
    l.touchContactForTest(t0.add(const Duration(minutes: 5)));
    expect(l.awaySpans, isEmpty);
    final back = DateTime(2026, 10, 31, 9, 0);
    l.batteryPct = 5;
    l.touchContactForTest(back);
    expect(l.awaySpans.single.from, t0.add(const Duration(minutes: 5)));
    expect(l.awaySpans.single.to, back);
    expect(l.awaySpans.single.pctBefore, 3);
    expect(l.awaySpans.single.flatEvidence, isTrue, reason: '3 % before');

    l.charging = true;
    l.touchContactForTest(back.add(const Duration(minutes: 2)));
    expect(l.awaySpans.single.charging, isTrue);
    l.clockWrongForTest(back.add(const Duration(minutes: 3)));
    expect(l.awaySpans.single.clockWrong, isTrue);
  });

  test('a strap that came back with its clock wrong counts as flat', () {
    final a = AwaySpan(t0, t0.add(const Duration(hours: 3)), pctBefore: 80);
    expect(a.flatEvidence, isFalse);
    a.clockWrong = true;
    expect(a.flatEvidence, isTrue);
    expect(AwaySpan(t0, t0.add(const Duration(hours: 10)), pctBefore: 60, hoursLeftBefore: 5).flatEvidence, isTrue);
  });

  test('contact and away spans survive the trip through storage', () {
    final c = StrapContact(at: t0, pct: 12.5, charging: false, worn: true);
    final back = StrapContact.fromJson(c.toJson())!;
    expect(back.at, t0);
    expect(back.sameState(c), isTrue);
    expect(StrapContact.fromJson('nonsense'), isNull);
    final spans = AwaySpan.listFromJson(AwaySpan.listToJson([AwaySpan(t0, t0.add(const Duration(hours: 1)), pctBefore: 4, clockWrong: true)]));
    expect(spans.single.pctBefore, 4);
    expect(spans.single.clockWrong, isTrue);
  });
}
