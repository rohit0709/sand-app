import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:model/model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';
import 'package:training_os/devices/strap_gaps.dart';
import 'package:training_os/devices/whoop4_link.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  int s(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;
  List<StrapSample> span(DateTime from, DateTime to, {bool worn = true}) => [
        for (var t = s(from); t < s(to); t++)
          StrapSample(deviceId: 'strap', tsEpoch: t, hr: worn ? 58 : null, rrMs: const [], layoutVersion: 1),
      ];

  test('the strap went flat while away and came back charging: one confirmed flat gap', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final link = Whoop4Link();
    final keeper = StrapGapsKeeper(db, link);
    addTearDown(keeper.dispose);

    // Worn until 08:24 Monday while connected, then out of range at 3 %.
    final mon = DateTime(2026, 10, 26, 6), lastSeen = DateTime(2026, 10, 26, 8, 24);
    await db.saveStrapBatch(span(mon, lastSeen), const []);
    link
      ..batteryPct = 3
      ..charging = false;
    link.touchContactForTest(lastSeen);
    // Back Saturday on the pack: the strap kept 20 min worn, then nothing,
    // then an hour charging off the wrist.
    final sat = DateTime(2026, 10, 31, 18);
    link.charging = true;
    link.touchContactForTest(sat);
    await db.saveStrapBatch(span(lastSeen, lastSeen.add(const Duration(minutes: 20))), const []);
    await db.saveStrapBatch(span(sat.subtract(const Duration(hours: 1)), sat, worn: false), const []);

    await keeper.update(now: sat);
    final gaps = await db.gapsBetween(mon, sat);
    expect(gaps.map((g) => g.cause), [GapCause.notSynced, GapCause.flat, GapCause.offWrist]);
    expect(gaps[1].confirmed, isTrue);
    expect(gaps[1].start, lastSeen.add(const Duration(minutes: 20)));
    expect((await SharedPreferences.getInstance()).getInt(gapsDoneKey), s(sat));
    expect(link.awaySpans, hasLength(1), reason: 'kept a while for the next run');

    // The next run starts where this one stopped and keeps what it found.
    await db.saveStrapBatch(span(sat, sat.add(const Duration(hours: 3))), const []);
    await keeper.update(now: sat.add(const Duration(hours: 3)));
    expect(await db.gapsBetween(mon, sat.add(const Duration(hours: 3))), gaps);
    expect(link.awaySpans, isEmpty, reason: 'worked into the record');
  });
}
