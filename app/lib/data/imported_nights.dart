import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:metrics/metrics.dart';
import 'package:model/model.dart' show DataSource;
import 'package:store/store.dart';

/// One night from a WHOOP or NOOP export, for seeding Reserve
/// (docs/features/switching-from-whoop-noop.md). Only measured inputs: the
/// other app's scores are never read.
class ImportedNight {
  const ImportedNight(this.wake, this.phys);

  /// Wake time, epoch seconds.
  final int wake;
  final NightPhysiology phys;
}

const _sources = [DataSource.whoopExport, DataSource.noopExport];

/// Imported nights with both HRV and resting HR, oldest first, one per day
/// (a WHOOP-export row wins over NOOP's). Breathing comes from that day's
/// main sleep of the same source.
Future<List<ImportedNight>> importedNights(AppDatabase db) async {
  final names = [for (final s in _sources) s.name];
  final cycles = await (db.select(db.dailyCycles)..where((c) => c.source.isIn(names))).get();
  if (cycles.isEmpty) return const [];
  final sleeps = await (db.select(db.sleeps)..where((s) => s.source.isIn(names) & s.isNap.equals(false))).get();

  String dayOf(int utc, int offsetMin) {
    final d = DateTime.fromMillisecondsSinceEpoch((utc + offsetMin * 60) * 1000, isUtc: true);
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  final sleepOf = <String, SleepRow>{};
  for (final s in sleeps) {
    sleepOf['${s.source}|${dayOf(s.wakeUtc, s.offsetMin)}'] = s;
  }

  final best = <String, CycleRow>{};
  for (final c in cycles) {
    if (c.hrvMs == null || c.hrvMs! <= 0 || c.restingHr == null) continue;
    final had = best[c.day];
    if (had == null || (had.source != DataSource.whoopExport.name && c.source == DataSource.whoopExport.name)) {
      best[c.day] = c;
    }
  }

  final out = <ImportedNight>[];
  for (final c in best.values) {
    final s = sleepOf['${c.source}|${c.day}'];
    // Without a sleep row, the cycle's start plus 8 h stands in for the wake.
    final wake = s?.wakeUtc ?? c.startUtc + 8 * 3600;
    out.add(ImportedNight(
      wake,
      NightPhysiology(lnRmssd: math.log(c.hrvMs!), restingHr: c.restingHr, breathing: s?.respiratoryRate),
    ));
  }
  out.sort((a, b) => a.wake.compareTo(b.wake));
  return out;
}

/// The imported nights that can seed SAND's night woken at [wake]: before
/// SAND's [firstWake] (by at least 12 h, so the same night is never counted
/// twice) and within [days] calendar days of [wake].
List<NightPhysiology> seedFor(List<ImportedNight> imported, {required int wake, required int firstWake, required int days}) => [
  for (final n in imported)
    if (n.wake < firstWake - 12 * 3600 && n.wake >= wake - days * 86400) n.phys,
];
