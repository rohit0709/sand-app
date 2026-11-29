import 'dart:io';

import 'package:drift/native.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

void main() {
  // A UTC hour start, and seconds of data from it.
  const h0 = 1793404800; // 2026-10-31 00:00 UTC
  StrapSample s(int t, {bool worn = true}) =>
      StrapSample(deviceId: 'strap', tsEpoch: t, hr: worn ? 60 : null, rrMs: const [], layoutVersion: 1);
  List<StrapSample> span(int from, int to, {bool worn = true}) => [for (var t = from; t < to; t++) s(t, worn: worn)];
  DateTime at(int t) => DateTime.fromMillisecondsSinceEpoch(t * 1000);

  test('minute masks: recorded, and worn when half the seconds have a pulse', () {
    final m = minuteMasksOf([
      for (var t = h0; t < h0 + 60; t++) (t, t < h0 + 30), // minute 0: half worn
      for (var t = h0 + 60; t < h0 + 120; t++) (t, t < h0 + 70), // minute 1: mostly off
      (h0 + 3600 + 5, true), // next hour, minute 0
    ]);
    expect(m.keys, [h0, h0 + 3600]);
    expect(m[h0]!.recorded, 3);
    expect(m[h0]!.worn, 1);
    expect(m[h0 + 3600]!.wornMinutes, 1);
  });

  test('gapsOf names flat, off wrist and not synced, joins blips and drops short ones', () {
    // 00:00–00:20 worn, 00:20–00:50 nothing, 00:50–01:30 off wrist with a
    // one-minute blip, 01:30–02:00 worn while the phone was away, 02:00–02:05
    // off (too short).
    final secs = <(int, bool)>[
      for (var t = h0; t < h0 + 1200; t++) (t, true),
      for (var t = h0 + 3000; t < h0 + 5400; t++) (t, t >= h0 + 4000 && t < h0 + 4060),
      for (var t = h0 + 5400; t < h0 + 7200; t++) (t, true),
      for (var t = h0 + 7200; t < h0 + 7500; t++) (t, false),
      for (var t = h0 + 7500; t < h0 + 7800; t++) (t, true),
    ];
    final masks = minuteMasksOf(secs);
    final gaps = gapsOf(
      from: h0,
      to: h0 + 7800,
      masks: (h) => masks[h],
      away: [(from: h0 + 1000, to: h0 + 7200, flat: true)],
    );
    expect(gaps, [
      StrapGap(start: at(h0 + 1200), end: at(h0 + 3000), cause: GapCause.flat, confirmed: true),
      StrapGap(start: at(h0 + 3000), end: at(h0 + 5400), cause: GapCause.offWrist),
      StrapGap(start: at(h0 + 5400), end: at(h0 + 7200), cause: GapCause.notSynced),
    ]);
  });

  test('a flat gap without a sign from the strap is stored unconfirmed', () {
    final masks = minuteMasksOf([(h0, true), (h0 + 7199, true)]);
    final gaps = gapsOf(from: h0, to: h0 + 7200, masks: (h) => masks[h]);
    expect(gaps.single.cause, GapCause.flat);
    expect(gaps.single.confirmed, isFalse);
  });

  test('saving batches keeps minutes; coverage by local hour; gaps stored and replaced', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.saveStrapBatch(span(h0, h0 + 1800), const []);
    await db.saveStrapBatch(span(h0 + 1800, h0 + 2400, worn: false), const []);
    await db.saveStrapBatch(span(h0 + 7200, h0 + 7800), const []);
    // Packing moves seconds into hour chunks; minutes stay right.
    await db.packStrapHours(before: h0 + 99999);
    await db.updateStrapMinutes(h0, h0 + 7200);

    final cov = await db.coverageByHour(at(h0), at(h0 + 3 * 3600));
    final local = at(h0);
    final first = DateTime(local.year, local.month, local.day, local.hour);
    expect(cov.values.fold<int>(0, (a, b) => a + b), 40, reason: '30 + 10 worn minutes');
    expect(cov.containsKey(first), isTrue);
    expect(cov.values.every((v) => v >= 0 && v <= 60), isTrue);

    expect(await db.recordedSpan(), (first: h0, end: h0 + 7800));
    final gaps = await db.updateGaps(h0, h0 + 7800);
    expect(gaps.map((g) => g.cause), [GapCause.offWrist, GapCause.flat]);
    expect(await db.gapsBetween(at(h0 + 2000), at(h0 + 2100)), [gaps.first]);
    // A second run from inside a stored gap widens to take it in: no split.
    final again = await db.updateGaps(h0 + 4000, h0 + 7800);
    expect(again, [gaps.last]);
    expect(await db.gapsBetween(at(h0), at(h0 + 9000)), gaps);
  });

  // P7: neither strap stores seconds while off the wrist, so its WRIST_OFF
  // and WRIST_ON events are what make a stretch with no seconds "off wrist".
  test('no seconds between WRIST_OFF and WRIST_ON is off wrist, not flat', () {
    // Worn 00:00–00:20, nothing until 01:00, worn 01:00–01:30, then nothing.
    final masks = minuteMasksOf([
      for (var t = h0; t < h0 + 1200; t++) (t, true),
      for (var t = h0 + 3600; t < h0 + 5400; t++) (t, true),
    ]);
    MinuteMasks? m(int h) => masks[h];
    // Off at 00:20, on at 00:45 (then the strap waits for a pulse until 01:00).
    final off = offWristSpans([(h0 + 1200, false), (h0 + 2700, true)], masks: m, to: h0 + 7200);
    expect(off, [(h0 + 1200, h0 + 2700)]);
    var gaps = gapsOf(from: h0, to: h0 + 5400, masks: m, offWrist: off);
    expect(gaps.map((g) => (g.cause, g.length.inMinutes)), [(GapCause.offWrist, 25), (GapCause.flat, 15)]);

    // An unclosed WRIST_OFF ends at the next worn minute...
    expect(offWristSpans([(h0 + 1200, false)], masks: m, to: h0 + 7200), [(h0 + 1200, h0 + 3600)]);
    // ...or, with nothing after it, where a silence with signs of flat began.
    final away = [(from: h0 + 6000, to: h0 + 7200, flat: true)];
    expect(offWristSpans([(h0 + 5400, false)], masks: m, to: h0 + 7200, away: away), [(h0 + 5400, h0 + 6000)]);
    gaps = gapsOf(from: h0 + 5400, to: h0 + 7200, masks: m, away: away,
        offWrist: offWristSpans([(h0 + 5400, false)], masks: m, to: h0 + 7200, away: away));
    expect(gaps.map((g) => g.cause), [GapCause.offWrist, GapCause.flat]);
  });

  test('wrist events are kept from downloaded packets and used by updateGaps', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    RawStrapRecord ev(int id, int ts, String key) {
      final b = List<int>.filled(12, 0);
      b[0] = 0x30;
      b[2] = id;
      b[4] = ts & 0xff;
      b[5] = (ts >> 8) & 0xff;
      b[6] = (ts >> 16) & 0xff;
      b[7] = (ts >> 24) & 0xff;
      return RawStrapRecord(deviceId: 'strap', key: key, packetType: 0x30, receivedAt: at(h0 + 9000), bytes: b, decoded: true, tsEpoch: ts);
    }
    await db.saveStrapBatch([...span(h0, h0 + 1200), ...span(h0 + 3600, h0 + 4200)],
        [ev(10, h0 + 1200, 'off'), ev(9, h0 + 3500, 'on'), ev(10, h0 + 99999, 'future')]);
    final rows = await db.select(db.strapWrist).get();
    expect(rows.map((r) => (r.ts, r.isOn)), [(h0 + 1200, false), (h0 + 3500, true)], reason: 'one dated ahead is dropped');
    final gaps = await db.updateGaps(h0, h0 + 4200);
    expect(gaps.map((g) => g.cause), [GapCause.offWrist]);
    expect(gaps.single.start, at(h0 + 1200));
    expect(gaps.single.end, at(h0 + 3540), reason: 'to the end of the minute of WRIST_ON; the one after it is too short to be a gap');
  });

  test('a version 13 database gains minutes and gaps and keeps its programs', () async {
    final dir = await Directory.systemTemp.createTemp('sand_store');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    final fresh = AppDatabase(NativeDatabase(file));
    await fresh.addProgram(name: 'Base', startDay: '2026-10-01');
    await fresh.customStatement('DROP TABLE strap_minutes');
    await fresh.customStatement('DROP TABLE strap_gaps');
    await fresh.customStatement('DROP TABLE strap_wrist');
    await fresh.customStatement('PRAGMA user_version = 13');
    await fresh.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.allPrograms()).single.name, 'Base');
    expect(await db.gapsBetween(at(0), at(h0)), isEmpty);
    await db.saveStrapBatch(span(h0, h0 + 60), const []);
    expect(await db.coverageByHour(at(h0), at(h0 + 3600)), isNotEmpty);
    final v = await db.customSelect('PRAGMA user_version').getSingle();
    expect(v.data.values.first, db.schemaVersion);
  });
}
