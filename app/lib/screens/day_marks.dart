import 'package:flutter/material.dart';
import 'package:store/store.dart' show AppDatabase;
import '../data/clock.dart';
import '../data/database.dart' show AppScope;
import '../data/gaps.dart';
import '../data/history.dart' show dateOnly;
import '../design/sand_gaps.dart' show DayMarkKind;

/// How much of each day from [since] to today was measured, as the mark under
/// it on the day strip and calendar (design spec data-gaps §3.9): measured →
/// full, partial → half, not measured → none, still on the strap → empty.
/// Days before [since] get no mark, so a day before the first night cannot be
/// picked.
Future<Map<DateTime, DayMarkKind>> loadDayMarks(AppDatabase db, DateTime since, DateTime now) async {
  final first = dateOnly(since);
  final today = dateOnly(now);
  if (first.isAfter(today)) return const {};
  final byHour = await db.coverageByHour(first, today.add(const Duration(days: 1)));
  // Still on the strap: after the last minute downloaded. A gap the phone
  // missed live is not, once its data is in (audit-gaps-2026-11 §2).
  final span = await db.recordedSpan();
  final syncedTo = span == null ? null : DateTime.fromMillisecondsSinceEpoch(span.end * 1000);
  final out = <DateTime, DayMarkKind>{};
  for (var d = first; !d.isAfter(today); d = DateTime(d.year, d.month, d.day + 1)) {
    final coverage = dayCoverage(d, byHour: byHour, now: now, syncedTo: syncedTo);
    final waiting = syncedTo != null && syncedTo.isBefore(d.add(const Duration(days: 1)));
    out[d] = switch (coverage) {
      DayCoverage.measured => DayMarkKind.full,
      DayCoverage.partial => waiting ? DayMarkKind.empty : DayMarkKind.half,
      DayCoverage.notMeasured => waiting ? DayMarkKind.empty : DayMarkKind.none,
    };
  }
  return out;
}

/// Loads [loadDayMarks] again when the day or the hour turns, and hands the
/// marks (empty until loaded) to [builder].
class DayMarksBuilder extends StatefulWidget {
  const DayMarksBuilder({super.key, required this.since, required this.builder});

  /// The first day to mark; null: no marks.
  final DateTime? since;
  final Widget Function(BuildContext context, Map<DateTime, DayMarkKind> marks) builder;

  @override
  State<DayMarksBuilder> createState() => _DayMarksBuilderState();
}

class _DayMarksBuilderState extends State<DayMarksBuilder> {
  Map<DateTime, DayMarkKind> _marks = const {};
  String? _key;

  @override
  Widget build(BuildContext context) {
    final now = appNow();
    final since = widget.since;
    final key = since == null ? null : '${dateOnly(since)}|${dateOnly(now)}|${now.hour}';
    if (key != _key) {
      _key = key;
      if (since == null) {
        _marks = const {};
      } else {
        loadDayMarks(AppScope.dbOf(context), since, now).then((m) {
          if (mounted && _key == key) setState(() => _marks = m);
        });
      }
    }
    return widget.builder(context, _marks);
  }
}
