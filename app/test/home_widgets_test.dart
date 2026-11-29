import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart' show SleepStages, Stage;
import 'package:training_os/devices/home_widgets.dart';

void main() {
  test('no tank yet: an empty snapshot the widgets can read', () {
    final now = DateTime(2026, 10, 19, 8, 7);
    final s = widgetSnapshot(null, const [], now);
    expect(s['made'], now.millisecondsSinceEpoch ~/ 1000);
    expect(s['reserve'], isEmpty);
    expect(s['bedtime'], isNull);
    expect(s['sessions'], isEmpty);
    expect(s['sleep'], isNull);
    expect(s['load'], isNull);
    expect(s['reserveDay'], isEmpty);
  });

  test('stages are sent at 5-minute steps, the stage most of each step was in', () {
    final epochs = [
      ...List.filled(7, Stage.light), ...List.filled(3, Stage.deep), // step 1: light
      ...List.filled(10, Stage.deep), // step 2: deep
      ...List.filled(4, Stage.rem), // step 3, short: rem
    ];
    expect(widgetStages(SleepStages(start: 0, epochSec: 30, epochs: epochs, confidence: 1)), 'ldr');
  });

  test('publish does nothing off iOS', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await HomeWidgets.publish(null, null, const [], DateTime(2026, 10, 19));
  });
}
