// Puts back the WHOOP 4.0 seconds that the old decoder lost to layout 25
// (docs/devices/whoop-protocol.md §8). The old code made an empty second
// (layout 25, no heart rate, beats or gravity) from each optical burst
// record, and that row replaced the real layout-24 second of the same
// timestamp. The raw packets were kept, so the real second is decoded again
// here with packages/strap.

import 'package:drift/drift.dart';
import 'package:strap/strap.dart';

import 'database.dart';
import 'day_file.dart';
import 'strap_pack.dart';

/// What a repair changed.
class Layout25Count {
  /// Empty seconds replaced by the real one from the raw packets.
  int restored = 0;

  /// Empty seconds with no layout-24 packet for their timestamp: removed, as
  /// SAND makes no sample from layout 25.
  int dropped = 0;

  /// Empty seconds left alone because their hour has no raw packets here.
  int noRaw = 0;

  /// Hours rewritten.
  int hours = 0;

  /// Earliest and latest second changed (unix), to recompute nights and days.
  int? first, last;

  void _at(int ts) {
    first = first == null || ts < first! ? ts : first;
    last = last == null || ts > last! ? ts : last;
  }

  void add(Layout25Count o) {
    restored += o.restored;
    dropped += o.dropped;
    noRaw += o.noRaw;
    hours += o.hours;
    if (o.first != null) _at(o.first!);
    if (o.last != null) _at(o.last!);
  }

  @override
  String toString() => '$restored restored, $dropped removed, $noRaw without raw packets, $hours hours';
}

/// A stored second the old decoder made from layout 25.
bool isLayout25Second(StrapSampleRow r) => r.layoutVersion == 25;

/// The real seconds in [raws], by timestamp (WHOOP 4.0 layouts 24 and 12).
Map<int, StrapSampleRow> _realSeconds(Iterable<RawStrapRow> raws, String deviceId) {
  final out = <int, StrapSampleRow>{};
  for (final p in raws) {
    final s = readHistory(StrapGen.whoop4, p.bytes)?.second;
    if (s == null) continue;
    final g = s.gravity;
    out[s.unix] = StrapSampleRow(
      deviceId: deviceId,
      tsEpoch: s.unix,
      hr: s.hr,
      rrMs: s.rrMs.join(','),
      accelX: g?[0],
      accelY: g?[1],
      accelZ: g?[2],
      ppgGreen: s.ppgGreen,
      opticalRaw: s.opticalRaw,
      ambientRaw: s.ambientRaw,
      skinTempC: s.skinTempC,
      layoutVersion: s.layout,
    );
  }
  return out;
}

/// [seconds] with every layout-25 second replaced by the real one decoded
/// from [raws], or removed when there is none. Null when nothing changes.
/// With [raws] null (the hour's packets are not here) nothing changes and the
/// empty seconds are counted in [count]'s noRaw.
List<StrapSampleRow>? repairLayout25(List<StrapSampleRow> seconds, Iterable<RawStrapRow>? raws, Layout25Count count) {
  final empty = seconds.where(isLayout25Second).toList();
  if (empty.isEmpty) return null;
  if (raws == null) {
    count.noRaw += empty.length;
    return null;
  }
  final real = _realSeconds(raws, empty.first.deviceId);
  final out = <StrapSampleRow>[];
  for (final r in seconds) {
    if (!isLayout25Second(r)) {
      out.add(r);
      continue;
    }
    final fix = real[r.tsEpoch];
    if (fix != null) {
      out.add(fix);
      count.restored++;
    } else {
      count.dropped++;
    }
    count._at(r.tsEpoch);
  }
  count.hours++;
  return out;
}

/// [d] with its seconds hours repaired from its own raw hours, or null when
/// nothing changes. Thinned hours (format 2) are left as they are.
DayFile? repairLayout25DayFile(DayFile d, Layout25Count count) {
  final raw = {for (final p in d.parts) if (p.kind == 'raw') p.hour: p};
  var changed = false;
  final parts = <DayPart>[
    for (final p in d.parts)
      if (p.kind != 'seconds' || p.format != kSecondsFormat)
        p
      else
        () {
          final rows = unpackSeconds(p.bytes, deviceId: d.device, hourStart: p.hour);
          final r = raw[p.hour];
          final fixed = repairLayout25(rows, r == null ? null : unpackRaw(r.bytes, deviceId: d.device, hourStart: r.hour), count);
          if (fixed == null) return p;
          changed = true;
          return DayPart(kind: 'seconds', hour: p.hour, format: kSecondsFormat, count: fixed.length, bytes: packSeconds(fixed, hourStart: p.hour));
        }(),
  ];
  if (!changed) return null;
  return DayFile(
    device: d.device,
    day: d.day,
    dayStart: d.dayStart,
    dayEnd: d.dayEnd,
    utcOffsetMin: d.utcOffsetMin,
    writtenAt: d.writtenAt,
    parts: parts,
  );
}

/// Raw packets for one strap's hour from somewhere outside the database (the
/// phone's day files not yet on the Mac), or null if there are none.
typedef ExtraRaw = List<RawStrapRow>? Function(String device, int hour);

extension Layout25Repair on AppDatabase {
  /// Repairs every stored hour that holds a layout-25 second, one transaction
  /// per hour, so an interrupted run leaves each hour either as it was or
  /// repaired; running again finds only what is left. Raw packets come from
  /// the database, then from [extraRaw]. Nights and days that held a changed
  /// second are marked for recomputing (algorithm version cleared).
  Future<Layout25Count> repairLayout25Seconds({ExtraRaw? extraRaw}) async {
    final total = Layout25Count();
    final devices = {for (final d in await select(strapDevices).get()) d.id: d.uuid};

    // Packed hours first. Which ones hold a layout-25 second is only known by
    // unpacking, so look one at a time without keeping them.
    final keys = await (selectOnly(strapHours)
          ..addColumns([strapHours.device, strapHours.hour])
          ..where(strapHours.format.equals(kSecondsFormat))
          ..orderBy([OrderingTerm.asc(strapHours.hour)]))
        .map((r) => (r.read(strapHours.device)!, r.read(strapHours.hour)!))
        .get();
    for (final (id, hour) in keys) {
      final uuid = devices[id]!;
      await transaction(() async {
        final h = await (select(strapHours)..where((t) => t.device.equals(id) & t.hour.equals(hour))).getSingle();
        if (h.format != kSecondsFormat) return; // thinned meanwhile
        final rows = unpackSeconds(h.seconds, deviceId: uuid, hourStart: hour);
        if (!rows.any(isLayout25Second)) return;
        final count = Layout25Count();
        final fixed = repairLayout25(rows, await _rawOfHour(id, uuid, hour, extraRaw), count);
        if (fixed != null) {
          await (update(strapHours)..where((t) => t.device.equals(id) & t.hour.equals(hour))).write(StrapHoursCompanion(
            count: Value(fixed.length),
            firstTs: Value(fixed.first.tsEpoch),
            lastTs: Value(fixed.last.tsEpoch),
            seconds: Value(packSeconds(fixed, hourStart: hour)),
          ));
          await _markStale(count);
        }
        total.add(count);
      });
      await Future<void>.delayed(Duration.zero); // let the app breathe between hours
    }

    // Seconds not packed yet, by hour.
    final fresh = await (selectOnly(strapSamples, distinct: true)
          ..addColumns([strapSamples.deviceId, strapSamples.tsEpoch])
          ..where(strapSamples.layoutVersion.equals(25)))
        .map((r) => (r.read(strapSamples.deviceId)!, r.read(strapSamples.tsEpoch)!))
        .get();
    final freshHours = {for (final (d, ts) in fresh) (d, ts - ts % 3600)};
    for (final (uuid, hour) in freshHours) {
      await transaction(() async {
        final empty = await (select(strapSamples)
              ..where((t) =>
                  t.deviceId.equals(uuid) &
                  t.layoutVersion.equals(25) &
                  t.tsEpoch.isBiggerOrEqualValue(hour) &
                  t.tsEpoch.isSmallerThanValue(hour + 3600)))
            .get();
        if (empty.isEmpty) return; // packed meanwhile, and repaired above or next run
        final id = devices.entries.where((e) => e.value == uuid).map((e) => e.key).firstOrNull;
        final count = Layout25Count();
        final fixed = repairLayout25(empty, await _rawOfHour(id, uuid, hour, extraRaw), count);
        if (fixed != null) {
          await (delete(strapSamples)..where((t) => t.deviceId.equals(uuid) & t.tsEpoch.isIn([for (final r in empty) r.tsEpoch])))
              .go();
          await batch((b) => b.insertAll(strapSamples, fixed.map((r) => r.toCompanion(false))));
          await _markStale(count);
        }
        total.add(count);
      });
    }
    return total;
  }

  /// One strap's raw packets for [hour]: fresh rows, the packed hour, then
  /// [extraRaw]. Null when none of them has any.
  Future<List<RawStrapRow>?> _rawOfHour(int? id, String uuid, int hour, ExtraRaw? extraRaw) async {
    final out = <RawStrapRow>[
      ...await (select(rawStrapRecords)
            ..where((t) =>
                t.deviceId.equals(uuid) &
                coalesce([t.tsEpoch, t.receivedAtUtc]).isBiggerOrEqualValue(hour) &
                coalesce([t.tsEpoch, t.receivedAtUtc]).isSmallerThanValue(hour + 3600)))
          .get(),
    ];
    if (id != null) {
      final packed = await (select(rawHours)..where((t) => t.device.equals(id) & t.hour.equals(hour))).getSingleOrNull();
      if (packed != null) out.addAll(unpackRaw(packed.packets, deviceId: uuid, hourStart: hour));
    }
    if (extraRaw != null) out.addAll(extraRaw(uuid, hour) ?? const []);
    return out.isEmpty ? null : out;
  }

  /// Clears the algorithm version of every night and day that may hold a
  /// changed second, so the app analyses them again.
  Future<void> _markStale(Layout25Count c) async {
    if (c.first == null) return;
    // A night runs noon to noon; a day from waking up to 20 hours on.
    await (update(sleepNights)
          ..where((t) => t.dayStart.isBiggerThanValue(c.first! - 86400) & t.dayStart.isSmallerOrEqualValue(c.last!)))
        .write(const SleepNightsCompanion(algorithmVersion: Value('')));
    String key(int ts) {
      final d = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }

    await (update(dailySummaries)
          ..where((t) => t.day.isBetweenValues(key(c.first! - 86400), key(c.last! + 86400))))
        .write(const DailySummariesCompanion(algorithmVersion: Value('')));
  }
}

/// Raw packets of [d] by hour, for [Layout25Repair.repairLayout25Seconds].
Map<int, List<RawStrapRow>> rawHoursOf(DayFile d) => {
      for (final p in d.parts)
        if (p.kind == 'raw') p.hour: unpackRaw(p.bytes, deviceId: d.device, hourStart: p.hour),
    };
