import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/devices/battery_life.dart';

void main() {
  test('steady 1 % an hour from 80 % leaves about 3 days', () {
    final b = BatteryLife();
    // Off the charger at t=0; the first 30 minutes are skipped.
    for (var m = 0; m <= 6 * 60; m += 5) {
      b.add(m * 60, 86 - m / 60, charging: false);
    }
    expect(b.drainPerHour(), closeTo(1.0, 0.01));
    expect(b.hoursLeft(), closeTo(80, 1));
    expect(batteryLeftText(b.hoursLeft()!), '3 days 8 h');
  });

  test('no estimate until 2 hours and 2 % of readings', () {
    final b = BatteryLife();
    for (var m = 0; m <= 90; m += 5) {
      b.add(m * 60, 90 - m / 60, charging: false);
    }
    expect(b.hoursLeft(), isNull);
  });

  test('charging clears it; the drop just after the charger is left out', () {
    final b = BatteryLife();
    for (var m = 0; m <= 300; m += 5) {
      b.add(m * 60, 90 - m / 30, charging: false);
    }
    expect(b.hoursLeft(), isNotNull);
    b.add(301 * 60, 80, charging: true);
    expect(b.hoursLeft(), isNull);
    // Fast 10 %/h drop for the first 30 min off the charger, then 1 %/h.
    b.add(400 * 60, 100, charging: false);
    for (var m = 0; m < 30; m += 5) {
      b.add((400 + m) * 60, 100 - m / 6, charging: false);
    }
    for (var m = 30; m <= 330; m += 5) {
      b.add((400 + m) * 60, 95 - (m - 30) / 60, charging: false);
    }
    expect(b.drainPerHour(), closeTo(1.0, 0.02));
  });

  test('survives a round trip through storage', () {
    final b = BatteryLife();
    for (var m = 40; m <= 400; m += 10) {
      b.add(m * 60, 70 - m / 60, charging: false);
    }
    final r = BatteryLife.fromJson(b.toJson());
    expect(r.hoursLeft(), closeTo(b.hoursLeft()!, 1e-9));
    expect(BatteryLife.fromJson('not json').hoursLeft(), isNull);
  });

  test('after a charge, the last measured rate stands in until a new one is learned', () {
    final b = BatteryLife();
    for (var m = 40; m <= 400; m += 10) {
      b.add(m * 60, 90 - m / 60, charging: false); // 1 %/h
    }
    expect(b.drainPerHour(), closeTo(1.0, 0.02));
    b.add(500 * 60, 60, charging: true);
    expect(b.hoursLeft(pct: 60), closeTo(60, 1.5));
    final r = BatteryLife.fromJson(b.toJson());
    expect(r.hoursLeft(pct: 30), closeTo(30, 1));
    // The store before 2026-10-31: a bare list of points, no rate.
    expect(BatteryLife.fromJson('[[0,50.0]]').points, hasLength(1));
  });

  test('text', () {
    expect(batteryLeftText(9.4), '9 h');
    expect(batteryLeftText(0.5), '30 min');
    expect(batteryLeftText(48), '2 days');
  });
}
