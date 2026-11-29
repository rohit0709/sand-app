import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/devices/phone_motion.dart';
import 'package:training_os/devices/speed_capture.dart';

void main() {
  final t0 = DateTime(2026, 10, 20, 15, 0);
  DateTime at(int min) => t0.add(Duration(minutes: min));
  PhoneActivity a(int min, PhoneActivityKind k) => PhoneActivity(start: at(min), kind: k, confidence: 2);

  test('vehicle opens at once; "unknown" only after 2 min', () {
    final s = SpeedStretch();
    expect(s.phoneMoving([a(0, PhoneActivityKind.walking), a(1, PhoneActivityKind.vehicle)], at(1)), isTrue);
    expect(s.phoneMoving([a(0, PhoneActivityKind.unknown)], at(1)), isFalse);
    expect(s.phoneMoving([a(0, PhoneActivityKind.unknown)], at(2)), isTrue);
    expect(s.phoneMoving([a(0, PhoneActivityKind.stationary)], at(9)), isFalse);
    expect(s.phoneMoving(const [], at(9)), isFalse);
  });

  test('a ride opens, survives a red light and closes 5 min after it ends', () {
    final s = SpeedStretch();
    final car = a(0, PhoneActivityKind.vehicle);
    expect(s.update(at(0), moving: true, hrRaised: false, latest: car), 'open');
    expect(s.update(at(1), moving: true, hrRaised: false, latest: car, fastest: 9), isNull);
    expect(s.update(at(20), moving: false, hrRaised: false, latest: a(20, PhoneActivityKind.walking)), isNull);
    expect(s.update(at(22), moving: true, hrRaised: false, latest: a(22, PhoneActivityKind.vehicle)), isNull);
    expect(s.update(at(30), moving: false, hrRaised: false, latest: a(30, PhoneActivityKind.walking)), isNull);
    expect(s.update(at(35), moving: false, hrRaised: false), 'settled');
    expect(s.open, isFalse);
  });

  test('a gym session opened by heart rate stops GPS after 10 still minutes and stays off', () {
    final s = SpeedStretch();
    final still = a(0, PhoneActivityKind.stationary);
    expect(s.update(at(0), moving: false, hrRaised: true, latest: still), 'open');
    expect(s.update(at(5), moving: false, hrRaised: true, latest: still, fastest: 0.4), isNull);
    expect(s.update(at(10), moving: false, hrRaised: true, latest: still), 'still');
    expect(s.update(at(40), moving: false, hrRaised: true, latest: still), isNull);
    // Then a ride home while heart rate is still up: a new vehicle reading.
    expect(s.update(at(90), moving: true, hrRaised: true, latest: a(89, PhoneActivityKind.vehicle)), 'open');
  });

  test('a car stuck in traffic is not "still"', () {
    final s = SpeedStretch();
    final car = a(0, PhoneActivityKind.vehicle);
    expect(s.update(at(0), moving: true, hrRaised: false, latest: car), 'open');
    expect(s.update(at(15), moving: true, hrRaised: false, latest: car, fastest: 0.5), isNull);
    expect(s.open, isTrue);
  });

  test('the cap ends a stretch; the next needs the signals to clear first', () {
    final s = SpeedStretch();
    final unk = a(0, PhoneActivityKind.unknown);
    expect(s.update(at(0), moving: true, hrRaised: false, latest: unk), 'open');
    expect(s.update(at(5), moving: true, hrRaised: false, latest: unk, fastest: 8), isNull);
    expect(s.update(at(180), moving: true, hrRaised: false, latest: unk), 'cap');
    expect(s.update(at(181), moving: true, hrRaised: false, latest: unk), isNull);
    expect(s.update(at(200), moving: false, hrRaised: false, latest: a(199, PhoneActivityKind.stationary)), isNull);
    expect(s.update(at(201), moving: true, hrRaised: false, latest: unk), 'open');
  });
}
