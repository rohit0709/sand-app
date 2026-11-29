import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/devices/session_clock.dart';

const _tick = Duration(milliseconds: 150);

void main() {
  test('a deadline fires once when the timer gets there first', () async {
    final clock = SessionClock();
    var fired = 0;
    clock.at(DateTime.now().add(const Duration(milliseconds: 40)), () => fired++);
    await Future<void>.delayed(_tick);
    expect(fired, 1);
    clock.check();
    await Future<void>.delayed(_tick);
    expect(fired, 1);
  });

  test('a packet fires a deadline the timer was late for, once', () async {
    var now = DateTime(2026, 10, 22, 19);
    final clock = SessionClock(now: () => now);
    final late = <Duration>[];
    clock.onFired = late.add;
    var fired = 0;
    // The Dart timer is armed for 5 s and never gets to run in this test: the
    // wall clock moved on (app suspended) and a strap packet re-checks.
    clock.at(now.add(const Duration(seconds: 5)), () => fired++);
    clock.check();
    expect(fired, 0);
    now = now.add(const Duration(seconds: 7));
    clock.check();
    expect(fired, 1);
    expect(late.single, const Duration(seconds: 2));
    clock.check();
    expect(fired, 1);
    expect(clock.pending, 0);
  });

  test('a deadline already past fires at once; cancel drops the rest', () async {
    final now = DateTime(2026, 10, 22, 19);
    final clock = SessionClock(now: () => now);
    var fired = 0, other = 0;
    clock.at(now.subtract(const Duration(seconds: 1)), () => fired++);
    clock.at(now.add(const Duration(seconds: 5)), () => other++);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(fired, 1);
    clock.cancel();
    clock.check();
    expect(other, 0);
    expect(clock.pending, 0);
  });
}
