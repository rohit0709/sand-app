import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart' show StressBands, StressDay, StressLevel, StressWindow, kStressWindowSec, stressBands;
import 'package:training_os/screens/stress_screen.dart';

void main() {
  // Levels are only judged once your own bands are learned; these tests check
  // the levels themselves, on bands marked as learned.
  setUp(() => stressBands = const StressBands(50, 150, 500, personal: true));
  tearDown(() => stressBands = StressBands.population);

  const w = kStressWindowSec;

  test('back-to-back windows of one level are one run; moving leaves a gap', () {
    // Baevsky's population bands: under 50 calm, 50 to 150 normal.
    final day = StressDay(windows: const [
      StressWindow(0, 20),
      StressWindow(w, 30),
      StressWindow(2 * w, 100),
      // 3w missing: moving.
      StressWindow(4 * w, 100),
    ]);
    expect(stressRuns(day), [
      (0, 2 * w, StressLevel.calm),
      (2 * w, 3 * w, StressLevel.normal),
      (4 * w, 5 * w, StressLevel.normal),
    ]);
  });

  test('no windows, no runs', () {
    expect(stressRuns(const StressDay(windows: [])), isEmpty);
  });
}
