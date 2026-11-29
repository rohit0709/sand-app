import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart' show NightSummary, kMaxNeedSeconds, sleepNeed;
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/nightly.dart';
import 'package:training_os/data/tonight.dart';

class _Night implements StoredNight {
  _Night(DateTime wakeAt, double hours)
      : wake = wakeAt.millisecondsSinceEpoch ~/ 1000,
        asleep = (hours * 3600).round(),
        onset = wakeAt.millisecondsSinceEpoch ~/ 1000 - (hours * 3600 / 0.9).round();
  @override
  final int wake, onset, asleep;
  @override
  bool get free => true;
  @override
  double get efficiency => 0.9;
  @override
  int? get stillBefore => 15 * 60;
  @override
  NightSummary get summary =>
      NightSummary(dayStart: onset, onset: onset, wake: wake, asleepSeconds: asleep, free: free);
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

void main() {
  // The owner's three nights before 31 Oct 2026 (5.78, 6.94 and 10.35 h, all
  // free). Today said "14 h 12 m of sleep, in bed by 17:17".
  final nights = [
    _Night(DateTime(2026, 10, 25, 7), 5.78),
    _Night(DateTime(2026, 10, 26, 7), 6.94),
    _Night(DateTime(2026, 10, 31, 7), 10.35),
  ];
  TonightPlan at(DateTime now) {
    appNow = () => now;
    addTearDown(() => appNow = DateTime.now);
    return TonightPlan.from(
      recent: nights,
      need: sleepNeed([for (final n in nights) n.summary]),
      extraSleepHours: 1,
      now: now,
    );
  }

  test('31 Oct: the default 8 h, a plausible need, no afternoon bedtime', () {
    final p = at(DateTime(2026, 10, 31, 15));
    expect(p.learned, isFalse);
    expect(p.usualNeed, 8 * 3600);
    expect(p.freeNightsToGo, 4);
    // Debt against 8 h: 2.22 + 1.06 − 2.35 = 0.93 h, a seventh of it tonight,
    // plus the hour of Load extra.
    expect(p.need, closeTo(8 * 3600 + 0.93 * 3600 / 7 + 3600, 60));
    expect(p.need, lessThanOrEqualTo(kMaxNeedSeconds));
    expect(p.wake, DateTime(2026, 11, 1, 7));
    expect(p.late, isFalse);
    expect(p.inBedBy!.hour, 20);
  });

  test('in bed by is never in the past or within the hour', () {
    final p = at(DateTime(2026, 10, 31, 22, 30));
    expect(p.late, isTrue);
    expect(p.inBedBy, DateTime(2026, 10, 31, 23, 30));
    expect(p.asleepBy, DateTime(2026, 10, 31, 23, 45));
    expect(p.windDown, DateTime(2026, 10, 31, 23));
  });
}
