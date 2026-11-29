import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/data/openstrap_check.dart';

void main() {
  test('OpenStrap packages compile and give the expected RMSSD', () {
    final r = OpenStrapCheck.run();
    expect(r.rmssdMs, closeTo(22.55, 0.01));
    expect(r.passed, isTrue);
  });
}
