import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

void main() {
  // Resting 60, max 190: the bar is 60 + 0.3 × 130 = 99 bpm.
  const rest = 60.0, max = 190.0;
  final t0 = DateTime(2026, 10, 19, 9);

  List<(int, CaptureEvent)> run(CaptureTrigger t, List<int> hrPerSecond) => [
        for (var i = 0; i < hrPerSecond.length; i++)
          if (t.update(t0.add(Duration(seconds: i)), hrPerSecond[i], restingHr: rest, hrMax: max) case final e?) (i, e),
      ];

  test('starts after 2 min above the bar, stops after 5 min below', () {
    final t = CaptureTrigger();
    final hr = [...List.filled(60, 80), ...List.filled(30 * 60, 120), ...List.filled(6 * 60, 80)];
    expect(run(t, hr), [(60 + 120, CaptureEvent.start), (60 + 1800 + 300, CaptureEvent.stop)]);
  });

  test('a short rise (a flight of stairs) never starts a capture', () {
    final t = CaptureTrigger();
    expect(run(t, [...List.filled(90, 130), ...List.filled(600, 70)]), isEmpty);
  });

  test('rests between sets do not stop it', () {
    final t = CaptureTrigger();
    final sets = [for (var s = 0; s < 6; s++) ...List.filled(60, 125), ...List.filled(180, 90)];
    final events = run(t, [...List.filled(180, 125), ...sets]);
    expect(events.map((e) => e.$2), [CaptureEvent.start]);
  });

  test('a capture is capped at 3 h and waits for heart rate to settle', () {
    final t = CaptureTrigger();
    final events = run(t, [...List.filled(4 * 3600, 120), ...List.filled(400, 70), ...List.filled(200, 120)]);
    expect(events.map((e) => e.$2), [CaptureEvent.start, CaptureEvent.cap, CaptureEvent.start]);
  });
}
