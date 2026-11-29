import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/devices/whoop4_link.dart';

// audit-gaps-2026-11 P-e: a Dart timer does not run while iOS has SAND
// suspended, so a re-arm that waits on one can leave the strap unheard for
// hours (06:42 to 10:23 on 2026-10-20).
void main() {
  test('the first three re-arms are immediate pending connections', () {
    expect(Whoop4Link.rearmDelay(0), isNull);
    expect(Whoop4Link.rearmDelay(1), isNull, reason: 'the 2026-10-20 failure was the second in a row');
    expect(Whoop4Link.rearmDelay(2), isNull);
  });

  test('a link that keeps failing backs off, at most a minute', () {
    expect(Whoop4Link.rearmDelay(3), const Duration(seconds: 15));
    expect(Whoop4Link.rearmDelay(4), const Duration(seconds: 30));
    expect(Whoop4Link.rearmDelay(5), const Duration(minutes: 1));
    expect(Whoop4Link.rearmDelay(50), const Duration(minutes: 1));
  });
}
