import 'package:drift/drift.dart';
import 'package:model/model.dart' show DataSource;
import 'package:store/store.dart';

/// One day from a WHOOP or NOOP export, as the other app measured it
/// (docs/features/switching-from-whoop-noop.md, "Imported history"). Only
/// measured values: the other app's scores are never read.
class ImportedDay {
  const ImportedDay({
    required this.date,
    required this.source,
    this.hrv,
    this.restingHr,
    this.breathing,
    this.asleepHours,
  });

  /// The calendar day woken on, local midnight.
  final DateTime date;
  final DataSource source;
  final double? hrv;
  final double? restingHr;
  final double? breathing;
  final double? asleepHours;

  bool get fromWhoop => source == DataSource.whoopExport;
}

const _sources = [DataSource.whoopExport, DataSource.noopExport];

DataSource _sourceOf(String name) => name == DataSource.noopExport.name ? DataSource.noopExport : DataSource.whoopExport;

String _dayOf(int utc, int offsetMin) {
  final d = DateTime.fromMillisecondsSinceEpoch((utc + offsetMin * 60) * 1000, isUtc: true);
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// Every imported day with at least one measured value, oldest first, one
/// per day: a WHOOP-export row wins over NOOP's. Days on or after [before]
/// (SAND's first own day) are left out, so a day never shows two apps' values.
Future<List<ImportedDay>> importedDays(AppDatabase db, {DateTime? before}) async {
  final names = [for (final s in _sources) s.name];
  final cycles = await (db.select(db.dailyCycles)..where((c) => c.source.isIn(names))).get();
  final sleeps = await (db.select(db.sleeps)..where((s) => s.source.isIn(names) & s.isNap.equals(false))).get();
  if (cycles.isEmpty && sleeps.isEmpty) return const [];

  final cycleOf = <String, CycleRow>{for (final c in cycles) '${c.source}|${c.day}': c};
  final sleepOf = <String, SleepRow>{for (final s in sleeps) '${s.source}|${_dayOf(s.wakeUtc, s.offsetMin)}': s};

  final byDay = <String, ImportedDay>{};
  for (final key in {...cycleOf.keys, ...sleepOf.keys}) {
    final parts = key.split('|');
    final c = cycleOf[key], s = sleepOf[key];
    final hrv = (c?.hrvMs ?? 0) > 0 ? c!.hrvMs : null;
    final asleep = (s?.asleepMin ?? 0) > 0 ? s!.asleepMin! / 60 : null;
    final d = ImportedDay(
      date: DateTime.parse(parts[1]),
      source: _sourceOf(parts[0]),
      hrv: hrv,
      restingHr: c?.restingHr,
      breathing: s?.respiratoryRate,
      asleepHours: asleep,
    );
    if (d.hrv == null && d.restingHr == null && d.breathing == null && d.asleepHours == null) continue;
    if (before != null && !d.date.isBefore(DateTime(before.year, before.month, before.day))) continue;
    final had = byDay[parts[1]];
    if (had == null || (!had.fromWhoop && d.fromWhoop)) byDay[parts[1]] = d;
  }
  return byDay.values.toList()..sort((a, b) => a.date.compareTo(b.date));
}

/// [importedDays] now and again after every import.
Stream<List<ImportedDay>> watchImportedDays(AppDatabase db, {DateTime? before}) async* {
  yield await importedDays(db, before: before);
  await for (final _ in db.tableUpdates(TableUpdateQuery.onTable(db.dailyCycles))) {
    yield await importedDays(db, before: before);
  }
}

/// One value per calendar day from the first imported day to the last, null
/// where the export has none, with the dates alongside.
({List<DateTime> dates, List<double?> values}) importedSeries(List<ImportedDay> days, double? Function(ImportedDay) pick) {
  if (days.isEmpty) return (dates: const [], values: const []);
  final at = {for (final d in days) d.date: pick(d)};
  final first = days.first.date, last = days.last.date;
  final dates = <DateTime>[];
  for (var t = first; !t.isAfter(last); t = DateTime(t.year, t.month, t.day + 1)) {
    dates.add(t);
  }
  return (dates: dates, values: [for (final t in dates) at[t]]);
}
