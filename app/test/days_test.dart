import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart' show Sex, bmrKcalPerDay;
import 'package:training_os/data/days.dart';
import 'package:training_os/data/eating.dart';
import 'package:training_os/data/nightly.dart';
import 'package:training_os/data/profile.dart';
import 'package:training_os/data/tank.dart';

import 'support.dart';

void main() {
  testWidgets('every finished day is stored, with its Load, zones and forecast', (tester) async {
    final db = await seededDb(tester, 8);
    await tester.runAsync(() => updateDays(db));
    final rows = await tester.runAsync(db.allDays);
    // 8 nights: the 7 days between them are over; the last is today.
    expect(rows, hasLength(7));
    final days = [for (final r in rows!) StoredDay(r)];
    expect(days.every((d) => d.isFinal), isTrue);
    expect(days.last.zones, hasLength(5));
    expect(days.last.load, greaterThan(0));
    // Each day ends where the next night's still stretch begins: no nap
    // reaches into the night (audit-2026-11 #5).
    final nights = [for (final r in (await tester.runAsync(() => db.nightsSince(0)))!) StoredNight(r)];
    for (var i = 0; i < days.length; i++) {
      final lieDown = nights[i + 1].motionOnset ?? nights[i + 1].onset;
      for (final n in (days[i].p['naps'] as List?) ?? const []) {
        expect((n as List)[1] as int, lessThanOrEqualTo(lieDown));
      }
    }
    // Running again rebuilds nothing.
    final before = rows.map((r) => r.computedAtUtc).toList();
    await tester.runAsync(() => updateDays(db));
    final again = await tester.runAsync(db.allDays);
    expect(again!.map((r) => r.computedAtUtc).toList(), before);
    await unmount(tester, db);
  });

  testWidgets('a day still going after midnight keeps the calories of the day you woke on', (tester) async {
    final db = await seededDb(tester, 8);
    final before = profile.value;
    profile.value = const ProfileData(sex: Sex.male, birthYear: 1995, heightCm: 180, weightKg: 75);
    addTearDown(() => profile.value = before);
    final body = profile.value.toBody(DateTime.now())!;
    final d = DateTime.now();
    // Woke at 07:00 today; 01:00 tomorrow, still up (18 h awake).
    final late = DateTime(d.year, d.month, d.day + 1, 1);
    final t = await tester.runAsync(() => loadTank(db, late));
    expect(t, isNotNull);
    final e = t!.day.energy!;
    // The whole of today (strap until noon, resting burn after), not the hour since midnight.
    expect(e.totalKcal, greaterThan(bmrKcalPerDay(body)));
    // Nothing is left of the day to add, so the target is that day's burn.
    expect(dayTargets(profile.value, t, late)!.dayBurn, closeTo(e.totalKcal, 1));
    await unmount(tester, db);
  });

  test('stored day versions', () {
    expect(dayVersion('day-v7'), 7);
    expect(dayVersion('day-v12'), 12);
    expect(dayVersion('other'), 0);
  });
}
