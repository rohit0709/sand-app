import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import '../../data/clock.dart';
import '../../data/database.dart';
import '../../data/exercises.dart';
import '../../data/lift_units.dart';
import '../../data/performance_data.dart';
import '../../data/training.dart';
import '../../design/analytics.dart';
import '../../design/components.dart' show BackLabel, thousands;
import '../../design/sand_dashboard.dart';
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import '../tab_common.dart';
import 'exercise_page.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
DateTime _monday(DateTime t) => _day(t).subtract(Duration(days: t.weekday - 1));
String _date(DateTime t) => '${t.day} ${_months[t.month - 1]}';
/// [kg] in the weights unit, for reading: "62.5 kg", "135 lb".
String _w(double kg) => liftUnits.value.words(kg);

/// [kg] in the weights unit, whole: "140 kg", "310 lb".
String _wr(double kg) => '${liftUnits.value.show(kg).round()} ${liftUnits.value.label}';
String _n(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// Muscles grouped into six body areas.
const _areas = {
  'Legs': ['quadriceps', 'hamstrings', 'glutes', 'calves', 'adductors', 'abductors'],
  'Back': ['lats', 'middle back', 'lower back', 'traps'],
  'Chest': ['chest'],
  'Shoulders': ['shoulders'],
  'Arms': ['biceps', 'triceps', 'forearms'],
  'Core': ['abdominals'],
};

String? _areaOf(String muscle) {
  for (final e in _areas.entries) {
    if (e.value.contains(muscle)) return e.key;
  }
  return null;
}

class _Area {
  const _Area(this.name, this.recent, this.prior);
  final String name;

  /// Mean hard sets a week over the last 4 weeks, and over the 8 before.
  final double recent, prior;
}

class _Loaded {
  const _Loaded(this.perf, this.lib, this.rows);
  final PerformanceData perf;
  final ExerciseLibrary lib;
  final List<SetLogRow> rows;
}

/// Lifting: which main lifts are rising or stuck, the work behind them, your
/// records and every exercise (spec 80 §6).
class LiftingPage extends StatefulWidget {
  const LiftingPage({super.key, this.from, this.to});

  /// The period; defaults to the last 12 weeks.
  final DateTime? from, to;

  @override
  State<LiftingPage> createState() => _LiftingPageState();
}

class _LiftingPageState extends State<LiftingPage> {
  Future<_Loaded>? _future;

  Future<_Loaded> _load(AppDatabase db) async {
    final today = _day(appNow());
    final to = widget.to ?? today.add(const Duration(hours: 23, minutes: 59, seconds: 59));
    final from = widget.from ?? today.subtract(const Duration(days: 83));
    final perf = await loadPerformance(db, from: from, to: to);
    final lib = await ExerciseLibrary.load(db);
    return _Loaded(perf, lib, await db.allDoneSets());
  }

  @override
  Widget build(BuildContext context) {
    _future ??= _load(AppScope.dbOf(context));
    return BackLabel(
      'Data',
      child: FutureBuilder<_Loaded>(
        future: _future,
        builder: (context, snap) {
          final d = snap.data;
          if (d == null) return const ReadingPage(children: []);
          return ReadingPage(children: _children(context, d));
        },
      ),
    );
  }

  List<Widget> _children(BuildContext context, _Loaded d) {
    final c = context.signal;
    final p = d.perf;
    final lifts = p.lifting?.lifts ?? const <LiftLine>[];
    if (lifts.isEmpty) {
      return [
        ReadingHero(
          eyebrow: 'Lifting',
          value: Quantity.of('0', 'sessions'),
          color: c.strain,
          story: 'Log a lifting session and your progress builds here: main lifts, hard sets, records.',
        ),
      ];
    }
    final rows = [for (final r in d.rows) if (!r.warmup && r.exerciseId != null) r];
    final byEx = <String, List<SetLogRow>>{};
    for (final r in rows) {
      byEx.putIfAbsent(r.exerciseId!, () => []).add(r);
    }
    final records = [for (final r in p.records) if (r.sport == 'lift') r];
    final rising = p.rising.length;
    final weeks = (p.to.difference(p.from).inDays / 7).round();

    // Hard sets per body area: the last 4 weeks against the 8 before.
    final end = p.to;
    List<String?> idsBetween(DateTime a, DateTime b) => [
          for (final r in rows)
            if (r.loggedAtUtc != null && _between(DateTime.fromMillisecondsSinceEpoch(r.loggedAtUtc! * 1000), a, b)) r.exerciseId,
        ];
    Map<String, double> areaSets(DateTime a, DateTime b) {
      final out = <String, double>{};
      for (final e in setsPerMuscle(idsBetween(a, b), d.lib.muscleMap).entries) {
        final area = _areaOf(e.key);
        if (area != null) out[area] = (out[area] ?? 0) + e.value;
      }
      return out;
    }

    final mid = end.subtract(const Duration(days: 28)), start = end.subtract(const Duration(days: 84));
    final recent = areaSets(mid, end), prior = areaSets(start, mid);
    final areas = [
      for (final name in _areas.keys)
        if ((recent[name] ?? 0) > 0 || (prior[name] ?? 0) > 0) _Area(name, (recent[name] ?? 0) / 4, (prior[name] ?? 0) / 8),
    ];

    String? footnote;
    for (final l in p.stuck) {
      final primary = d.lib.byId[l.id]?.primary ?? const <String>[];
      final area = primary.map(_areaOf).whereType<String>().firstOrNull;
      final a = areas.where((x) => x.name == area).firstOrNull;
      if (a != null && a.prior > 0 && a.recent <= a.prior * 2 / 3) {
        footnote = '${a.name} work fell by a third in the weeks ${l.name} stalled.';
        break;
      }
    }

    // The old screen's two views: sets per muscle this week, kilograms a week.
    final thisWeek = _monday(appNow());
    final weekIds = idsBetween(thisWeek, thisWeek.add(const Duration(days: 7)));
    final perMuscle = setsPerMuscle(weekIds, d.lib.muscleMap).entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final sets = loggedSets(rows);
    final byWeek = <DateTime, double>{};
    for (final s in sets) {
      final w = _monday(s.at);
      byWeek[w] = (byWeek[w] ?? 0) + s.kg * s.reps;
    }
    final wk = [for (var k = 11; k >= 0; k--) thisWeek.subtract(Duration(days: 7 * k))];
    final vols = [for (final w in wk) byWeek[w] ?? 0.0];

    return [
      ReadingHero(
        eyebrow: 'Lifting',
        value: Quantity.of('$rising', 'of ${lifts.length}'),
        color: c.strain,
        detail: 'main lifts still rising',
        story: _sentence(p),
      ),
      if (records.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: Gap.s8),
          child: Text('${records.length} ${records.length == 1 ? 'record' : 'records'} in $weeks weeks',
              style: SandType.footnote.copyWith(color: c.positive)),
        ),
      const SandSectionTitle('Main lifts'),
      SandGroup(children: [
        for (final l in lifts) _LiftRowTile(line: l, lib: d.lib, rows: byEx[l.id] ?? const [], from: p.from, to: p.to),
      ]),
      if (areas.isNotEmpty) ...[
        const SandSectionTitle('Hard sets per week'),
        SandCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final a in areas) _AreaBar(area: a, scale: areas.map((x) => math.max(x.recent, x.prior)).reduce(math.max)),
            const SizedBox(height: Gap.s8),
            Text('Bar: the last 4 weeks. Tick: the 8 weeks before.', style: SandType.footnote.copyWith(color: c.textTertiary)),
            if (footnote != null) ...[
              const SizedBox(height: Gap.s4),
              Text(footnote, style: SandType.footnote.copyWith(color: c.textSecondary)),
            ],
          ]),
        ),
      ],
      const SandSectionTitle('Records'),
      records.isEmpty
          ? Text('Lifting records you set show here, dated.', style: SandType.footnote.copyWith(color: c.textTertiary))
          : SandGroup(children: [
              for (final r in records.take(5)) SandRow(title: r.what, subtitle: _date(r.at), value: r.value),
              if (records.length > 5)
                SandRow(
                  title: '${records.length - 5} more',
                  onTap: () => openPage(
                    context,
                    BackLabel('Lifting', child: ReadingPage(children: [
                      SandGroup(children: [for (final r in records) SandRow(title: r.what, subtitle: _date(r.at), value: r.value)]),
                    ])),
                  ),
                ),
            ]),
      const SizedBox(height: Gap.s16),
      DashGrid([
        DashWide(DashCard(
          wide: true,
          title: 'Sets per muscle',
          color: c.strain,
          value: perMuscle.isEmpty ? '0' : _n(perMuscle.fold(0.0, (a, m) => a + m.value)),
          unit: 'this week',
          pictureHeight: 0,
          picture: perMuscle.isEmpty
              ? Text('Hard sets you log this week count here.', style: SandType.footnote.copyWith(color: c.textTertiary))
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final m in perMuscle.take(8)) _MuscleBar(name: capitalise(m.key), sets: m.value),
                  const SizedBox(height: Gap.s4),
                  Text('Tick: 10 sets a week, a common reference for growth (Schoenfeld 2017). Secondary muscles count half.',
                      style: SandType.footnote.copyWith(color: c.textTertiary)),
                ]),
        )),
        DashWide(DashCard(
          wide: true,
          title: 'Kilograms lifted per week',
          color: c.strain,
          value: thousands(vols.last.round()),
          unit: 'kg this week',
          pictureHeight: 0,
          picture: SizedBox(height: 80, child: LiftWeekBars(weeks: wk, values: vols, color: c.strain, grey: c.hairlineStrong)),
        )),
      ]),
      const SandSectionTitle('Every exercise'),
      SandGroup(children: [
        SandRow(
          title: 'Every exercise, ${byEx.length}',
          onTap: () => openPage(context, _EveryExercise(lib: d.lib, byEx: byEx)),
        ),
      ]),
    ];
  }

  static bool _between(DateTime t, DateTime a, DateTime b) => !t.isBefore(a) && t.isBefore(b);

  /// The Data verdict's lifting part.
  String _sentence(PerformanceData p) {
    String names(List<LiftLine> l) {
      final n = [for (final x in l.take(3)) x.name.toLowerCase()];
      final s = n.length == 1 ? n.first : '${n.sublist(0, n.length - 1).join(', ')} and ${n.last}';
      return s[0].toUpperCase() + s.substring(1);
    }

    final parts = <String>[
      if (p.stuck.isNotEmpty) '${p.stuck.first.name} has been stuck at ${_wr(p.stuck.first.current)} for ${p.stuck.first.trend.stuckWeeks} weeks.',
      if (p.rising.isNotEmpty) '${names(p.rising)} ${p.rising.length == 1 ? 'is' : 'are'} still climbing.',
    ];
    return parts.isEmpty ? 'A steady stretch under the bar.' : parts.join(' ');
  }
}

/// One main lift: name, current estimate, sparkline and change.
class _LiftRowTile extends StatelessWidget {
  const _LiftRowTile({required this.line, required this.lib, required this.rows, required this.from, required this.to});
  final LiftLine line;
  final ExerciseLibrary lib;
  final List<SetLogRow> rows;
  final DateTime from, to;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final l = line;
    final ch = l.trend.change;
    final stuck = l.trend.status == LiftStatus.stuck;
    final String note;
    final Color color;
    if (stuck) {
      note = 'stuck ${l.trend.stuckWeeks} wk';
      color = c.load;
    } else if (ch != null && ch.abs() >= 1) {
      note = '${ch > 0 ? '↑' : '↓'} ${liftUnits.value.show(ch.abs()).round()}${l.hadPr ? ' · PR' : ''}';
      color = ch > 0 ? c.positive : c.textSecondary;
    } else {
      note = l.hadPr ? 'PR' : 'steady';
      color = l.hadPr ? c.positive : c.textTertiary;
    }
    final ex = lib.byId[l.id];
    String current = _wr(l.current);
    if (ex?.equipment == 'body only') {
      final last = liftSessions(rows).lastOrNull?.top;
      if (last != null && last.kg > 0) current = '+${_w(last.kg)} × ${last.reps}';
    }
    return SandRow(
      title: l.name,
      subtitle: current,
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        CustomPaint(
          size: const Size(60, 24),
          painter: _LiftSpark(
            l.trend.perSession,
            from: from,
            to: to,
            color: stuck ? c.textTertiary : c.strain,
            shade: stuck ? c.load.withValues(alpha: 0.08) : null,
            stuckWeeks: stuck ? l.trend.stuckWeeks : 0,
          ),
        ),
        const SizedBox(width: Gap.s8),
        SizedBox(width: 78, child: Text(note, textAlign: TextAlign.right, maxLines: 1, style: SandType.footnote.copyWith(color: color))),
      ]),
      onTap: () => openPage(context, ExercisePage(exerciseId: l.id, name: l.name)),
    );
  }
}

/// Estimated 1-rep max over the period, on a time axis, with the stuck weeks shaded.
class _LiftSpark extends CustomPainter {
  _LiftSpark(this.pts, {required this.from, required this.to, required this.color, this.shade, this.stuckWeeks = 0});
  final List<(DateTime, double)> pts;
  final DateTime from, to;
  final Color color;
  final Color? shade;
  final int stuckWeeks;

  @override
  void paint(Canvas canvas, Size size) {
    if (pts.isEmpty) return;
    final span = math.max(1, to.difference(from).inMilliseconds);
    double x(DateTime t) => (t.difference(from).inMilliseconds / span).clamp(0.0, 1.0) * (size.width - 4) + 2;
    if (shade != null && stuckWeeks > 0) {
      final x0 = x(to.subtract(Duration(days: stuckWeeks * 7)));
      canvas.drawRect(Rect.fromLTRB(x0, 0, size.width, size.height), Paint()..color = shade!);
    }
    final lo = pts.map((p) => p.$2).reduce(math.min), hi = pts.map((p) => p.$2).reduce(math.max);
    double y(double v) => hi == lo ? size.height / 2 : size.height - 3 - (v - lo) / (hi - lo) * (size.height - 6);
    final path = Path();
    for (final (i, p) in pts.indexed) {
      i == 0 ? path.moveTo(x(p.$1), y(p.$2)) : path.lineTo(x(p.$1), y(p.$2));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(Offset(x(pts.last.$1), y(pts.last.$2)), 2.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LiftSpark old) => old.pts != pts || old.color != color || old.stuckWeeks != stuckWeeks;
}

/// A body area: the last 4 weeks' mean as a bar, a 2 pt tick at the 8 weeks before.
class _AreaBar extends StatelessWidget {
  const _AreaBar({required this.area, required this.scale});
  final _Area area;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final lower = area.prior - area.recent >= 2;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        SizedBox(width: 78, child: Text(area.name, style: SandType.subhead.copyWith(color: c.text))),
        Expanded(
          child: SizedBox(
            height: 14,
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final bar = scale == 0 ? 0.0 : area.recent / scale * w;
              final tick = scale == 0 ? 0.0 : area.prior / scale * w;
              return Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: c.hairline.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(4)))),
                Positioned(left: 0, top: 0, bottom: 0, width: bar, child: DecoratedBox(decoration: BoxDecoration(color: c.strain, borderRadius: BorderRadius.circular(4)))),
                if (area.prior > 0) Positioned(left: math.max(0.0, tick - 1), top: -2, bottom: -2, width: 2, child: ColoredBox(color: c.text)),
              ]);
            }),
          ),
        ),
        SizedBox(
          width: 74,
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: _n(double.parse(area.recent.toStringAsFixed(1))), style: SandType.subhead.copyWith(color: c.text)),
              if (lower) TextSpan(text: '  was ${area.prior.round()}', style: SandType.footnote.copyWith(color: c.load)),
            ]),
            textAlign: TextAlign.right,
            maxLines: 1,
          ),
        ),
      ]),
    );
  }
}

/// A muscle's hard sets this week against the 10-set reference.
class _MuscleBar extends StatelessWidget {
  const _MuscleBar({required this.name, required this.sets});
  final String name;
  final double sets;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        SizedBox(width: 100, child: Text(name, style: SandType.footnote.copyWith(color: c.text))),
        Expanded(
          child: SizedBox(
            height: 10,
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final top = math.max(12.0, sets);
              return Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: c.hairline.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(3)))),
                Positioned(left: 0, top: 0, bottom: 0, width: sets / top * w, child: DecoratedBox(decoration: BoxDecoration(color: c.strain, borderRadius: BorderRadius.circular(3)))),
                Positioned(left: 10 / top * w - 1, top: -2, bottom: -2, width: 2, child: ColoredBox(color: c.text)),
              ]);
            }),
          ),
        ),
        SizedBox(width: 40, child: Text(_n(sets), textAlign: TextAlign.right, style: SandType.footnote.copyWith(color: c.textSecondary))),
      ]),
    );
  }
}

/// All exercises with logged sessions, most recent first.
class _EveryExercise extends StatelessWidget {
  const _EveryExercise({required this.lib, required this.byEx});
  final ExerciseLibrary lib;
  final Map<String, List<SetLogRow>> byEx;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final items = <(String, String, List<LiftSession>)>[
      for (final e in byEx.entries) (e.key, lib.byId[e.key]?.name ?? e.value.first.title, liftSessions(e.value)),
    ]..sort((a, b) {
        final x = a.$3.isEmpty ? DateTime(2000) : a.$3.last.day, y = b.$3.isEmpty ? DateTime(2000) : b.$3.last.day;
        return y.compareTo(x);
      });
    return BackLabel(
      'Lifting',
      child: ReadingPage(children: [
        Text('Every exercise, ${items.length}', style: SandType.title.copyWith(color: c.text)),
        const SizedBox(height: Gap.s16),
        SandGroup(children: [
          for (final (id, name, s) in items)
            SandRow(
              title: name,
              subtitle: '${s.length} ${s.length == 1 ? 'session' : 'sessions'}${s.isEmpty ? '' : ', last ${_date(s.last.day)}'}',
              value: s.lastOrNull?.estimate == null ? null : _wr(s.last.estimate!),
              onTap: () => openPage(context, ExercisePage(exerciseId: id, name: name)),
            ),
        ]),
      ]),
    );
  }
}
