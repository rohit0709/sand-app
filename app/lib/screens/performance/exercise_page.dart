import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import '../../data/clock.dart';
import '../../data/database.dart';
import '../../data/exercises.dart';
import '../../data/lift_units.dart';
import '../../data/training.dart';
import '../../design/analytics.dart';
import '../../design/components.dart' show BackLabel, Segmented, thousands;
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import '../../today/today_model.dart' show MethodNote;
import '../tab_common.dart';
import '../training/session_screen.dart' show SessionSummaryScreen;

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
DateTime _monday(DateTime t) => _day(t).subtract(Duration(days: t.weekday - 1));
String _date(DateTime t) => '${t.day} ${_months[t.month - 1]}';
/// [kg] in the weights unit, for reading: "62.5 kg", "135 lb".
String _w(double kg) => liftUnits.value.words(kg);

/// [kg] in the weights unit, whole: "140 kg", "310 lb".
String _wr(double kg) => '${liftUnits.value.show(kg).round()} ${liftUnits.value.label}';

/// One day's work on one exercise: what the lifting pages call a session.
class LiftSession {
  const LiftSession({
    required this.day,
    required this.sessionId,
    required this.estimate,
    required this.top,
    required this.sets,
    required this.volume,
    required this.record,
  });
  final DateTime day;
  final int sessionId;

  /// Best estimated 1-rep max of the day (sets of up to 10 reps); null without one.
  final double? estimate;

  /// The heaviest set (ties: more reps).
  final LoggedSet top;
  final int sets;
  final double volume;

  /// A new best for the estimate or for any rep count.
  final bool record;
}

/// Done working sets of one exercise grouped by day, oldest first.
List<LiftSession> liftSessions(List<SetLogRow> rows) {
  final pairs = <(LoggedSet, int)>[
    for (final r in rows)
      if (r.done && !r.warmup && r.reps != null && r.kg != null)
        (
          LoggedSet(
            at: DateTime.fromMillisecondsSinceEpoch((r.loggedAtUtc ?? 0) * 1000),
            reps: r.reps!,
            kg: r.kg!,
            exerciseId: r.exerciseId,
          ),
          r.sessionId,
        ),
  ]..sort((a, b) => a.$1.at.compareTo(b.$1.at));
  final days = <DateTime, List<(LoggedSet, int)>>{};
  for (final p in pairs) {
    days.putIfAbsent(_day(p.$1.at), () => []).add(p);
  }
  final out = <LiftSession>[];
  final earlier = <LoggedSet>[];
  for (final e in days.entries.toList()..sort((a, b) => a.key.compareTo(b.key))) {
    final sets = [for (final p in e.value) p.$1];
    double? best;
    var bestId = e.value.last.$2;
    for (final p in e.value) {
      final est = p.$1.reps <= 10 ? p.$1.estimate : null;
      if (est != null && (best == null || est > best)) {
        best = est;
        bestId = p.$2;
      }
    }
    final top = sets.reduce((a, b) => b.kg > a.kg || (b.kg == a.kg && b.reps > a.reps) ? b : a);
    final record = earlier.isNotEmpty && sets.any((s) => isPr(s, earlier));
    out.add(LiftSession(
      day: e.key,
      sessionId: bestId,
      estimate: best,
      top: top,
      sets: sets.length,
      volume: volume(sets),
      record: record,
    ));
    earlier.addAll(sets);
  }
  return out;
}

class _ExerciseData {
  const _ExerciseData(this.name, this.sets, this.sessions, this.next);
  final String name;
  final List<LoggedSet> sets;
  final List<LiftSession> sessions;

  /// The plan's next step for this exercise, e.g. "62.5 kg × 5".
  final String? next;
}

Future<_ExerciseData> _load(AppDatabase db, String id, String? name) async {
  final lib = await ExerciseLibrary.load(db);
  final rows = await db.setsForExercise(id);
  final sessions = liftSessions(rows);
  String? next;
  final today = _day(appNow());
  for (final due in await dueSessions(db, today)) {
    if (due.doneToday != null) continue;
    for (final item in await db.itemsOf(due.session.id)) {
      if (item.exerciseId != id) continue;
      final t = await targetToday(db, item, due.program, today);
      if (t?.kg == null) continue;
      next = t!.reps == null ? _w(t.kg!) : '${_w(t.kg!)} × ${t.reps}';
      break;
    }
    if (next != null) break;
  }
  return _ExerciseData(lib.byId[id]?.name ?? name ?? id, loggedSets(rows), sessions, next);
}

/// One exercise: its estimated 1-rep max over time, best at 1, 3, 5 and 8
/// reps, weekly volume and every session (spec 80 §6).
class ExercisePage extends StatefulWidget {
  const ExercisePage({super.key, required this.exerciseId, this.name});
  final String exerciseId;
  final String? name;

  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  Future<_ExerciseData>? _future;
  int _mode = 0;

  @override
  Widget build(BuildContext context) {
    final db = AppScope.dbOf(context);
    _future ??= _load(db, widget.exerciseId, widget.name);
    return BackLabel(
      'Lifting',
      child: FutureBuilder<_ExerciseData>(
        future: _future,
        builder: (context, snap) {
          final d = snap.data;
          if (d == null) return const ReadingPage(children: []);
          return ReadingPage(children: _children(context, d));
        },
      ),
    );
  }

  List<Widget> _children(BuildContext context, _ExerciseData d) {
    final c = context.signal;
    final now = appNow();
    final from = _day(now).subtract(const Duration(days: 83));
    final to = _day(now).add(const Duration(days: 1));
    final sessions = d.sessions;
    if (sessions.isEmpty) {
      return [
        ReadingHero(
          eyebrow: d.name,
          value: Quantity.of('0', 'sessions'),
          color: c.strain,
          story: 'Log this exercise and its progress builds here.',
        ),
      ];
    }
    final trend = liftTrend(d.sets, from: from, to: to, now: now);
    final recs = recordsOf(d.sets);
    final withEst = [for (final s in sessions) if (s.estimate != null) s];
    final latest = withEst.isEmpty ? null : withEst.last;
    final inRange = [for (final s in sessions) if (!s.day.isBefore(from)) s];
    final shown = inRange.length >= 2 ? inRange : sessions;

    final best = recs.bestE1rm;
    final String story;
    final change = trend.change;
    switch (trend.status) {
      case LiftStatus.rising when change != null && change >= 0.5:
        final weeks = math.max(1, (trend.perSession.last.$1.difference(trend.perSession.first.$1).inDays / 7).round());
        final per = change / weeks;
        final u = liftUnits.value, perU = u.show(per);
        story = 'Up ${_wr(change)} in 12 weeks, about ${perU < 10 ? perU.toStringAsFixed(1) : perU.round()} ${u.label} a week, and still rising.';
      case LiftStatus.stuck:
        story = 'Stuck at ${_wr(best ?? latest?.estimate ?? 0)} for ${trend.stuckWeeks} weeks.';
      case LiftStatus.down when best != null && latest != null:
        story = 'Down ${_wr(best - trend.perSession.last.$2)} from your best.';
      default:
        story = withEst.length < 3 ? 'A few more sessions and the trend shows.' : 'Holding steady around ${_wr(latest?.estimate ?? 0)}.';
    }

    String word = '';
    Color? wordColor;
    if (latest != null && latest.record && inRange.isNotEmpty) {
      final first = inRange.firstWhere((s) => s.estimate != null, orElse: () => latest);
      final up = liftUnits.value.show(latest.estimate! - first.estimate!).round();
      word = '${up > 0 ? '↑ $up since ${_months[first.day.month - 1]} · ' : ''}PR';
      wordColor = c.positive;
    }

    // Chart values per mode.
    double? value(LiftSession s) {
      final kg = switch (_mode) {
        0 => s.estimate,
        1 => s.top.kg,
        _ => s.volume,
      };
      return kg == null ? null : liftUnits.value.show(kg);
    }
    final pts = [for (final s in shown) if (value(s) != null) (s.day, value(s)!, s.record)];

    // Weekly volume, 12 weeks.
    final thisWeek = _monday(now);
    final weeks = [for (var k = 11; k >= 0; k--) thisWeek.subtract(Duration(days: 7 * k))];
    final byWeek = <DateTime, double>{};
    for (final s in sessions) {
      final w = _monday(s.day);
      byWeek[w] = (byWeek[w] ?? 0) + s.volume;
    }
    final vols = [for (final w in weeks) byWeek[w] ?? 0.0];
    final deload = <bool>[];
    for (var i = 0; i < vols.length; i++) {
      final prev = vols.sublist(math.max(0, i - 4), i);
      final mean = prev.isEmpty ? 0.0 : prev.reduce((a, b) => a + b) / prev.length;
      // The current week is still in progress, so it is never a deload.
      deload.add(i < vols.length - 1 && vols[i] > 0 && mean > 0 && vols[i] < 0.6 * mean);
    }

    final newest = sessions.reversed.toList();
    Widget sessionRow(LiftSession s) => SandRow(
          title: _date(s.day),
          subtitle: '${_w(s.top.kg)} × ${s.top.reps} top · ${s.sets} ${s.sets == 1 ? 'set' : 'sets'}, ${thousands(liftUnits.value.show(s.volume).round())} ${liftUnits.value.label}',
          value: s.estimate == null ? null : '${s.estimate!.round()}${s.record ? ' · PR' : ''}',
          valueColor: s.record ? c.positive : null,
          onTap: () => openPage(context, SessionSummaryScreen(sessionId: s.sessionId)),
        );

    return [
      ReadingHero(
        eyebrow: d.name,
        value: latest == null ? Quantity.of('–') : Quantity.of('${liftUnits.value.show(latest.estimate!).round()}', liftUnits.value.label),
        color: c.strain,
        detail: 'estimated 1-rep max',
        story: d.next == null ? story : "$story The plan's next step is ${d.next}.",
      ),
      if (word.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: Gap.s8),
          child: Text(word, style: SandType.footnote.copyWith(color: wordColor)),
        ),
      const SizedBox(height: Gap.s24),
      Segmented(options: const ['1-rep max', 'Top set', 'Volume'], index: _mode, expand: true, onChanged: (i) => setState(() => _mode = i)),
      const SizedBox(height: Gap.s16),
      pts.length < 2
          ? Text('Two sessions draw the chart.', style: SandType.footnote.copyWith(color: c.textTertiary))
          : SizedBox(
              height: 140,
              child: CustomPaint(
                size: Size.infinite,
                painter: _DotChart(pts, c, unit: _mode == 2 ? '' : ' ${liftUnits.value.label}'),
              ),
            ),
      const SandSectionTitle('Best at 1, 3, 5 and 8 reps'),
      Row(children: [
        for (final (i, reps) in const [1, 3, 5, 8].indexed) ...[
          if (i > 0) const SizedBox(width: Gap.s8),
          Expanded(child: _RepBest(reps: reps, best: recs.repMax[reps])),
        ],
      ]),
      const SandSectionTitle('Weekly volume'),
      SizedBox(height: 96, child: LiftWeekBars(weeks: weeks, values: vols, deload: deload, color: c.strain, grey: c.hairlineStrong)),
      const SandSectionTitle('Sessions'),
      SandGroup(children: [
        for (final s in newest.take(8)) sessionRow(s),
        if (newest.length > 8)
          SandRow(
            title: '${newest.length - 8} earlier',
            onTap: () => openPage(
              context,
              BackLabel(d.name, child: ReadingPage(children: [SandGroup(children: [for (final s in newest) sessionRow(s)])])),
            ),
          ),
      ]),
      const MethodDisclosure(MethodNote(
        summary: 'Estimated 1-rep max is the Epley formula on each session\'s best set of up to 10 reps: '
            'weight × (1 + reps ÷ 30). A record is a new best for the estimate or for any rep count.',
        citation: 'Epley 1985; docs/metrics/80 §6',
        confidence: 'Good to about 10 reps',
        version: 'lift-v1',
      )),
    ];
  }
}

class _RepBest extends StatelessWidget {
  const _RepBest({required this.reps, required this.best});
  final int reps;
  final (double, DateTime)? best;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandCard(
      padding: Gap.s12,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(reps == 1 ? '1 rep' : '$reps reps', style: SandType.footnote.copyWith(color: c.textSecondary)),
        const SizedBox(height: Gap.s4),
        if (best == null)
          Text('untested', style: SandType.footnote.copyWith(color: c.textTertiary))
        else ...[
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(_w(best!.$1), style: SandType.headline.copyWith(color: c.text)),
          ),
          Text(_date(best!.$2), style: SandType.footnote.copyWith(color: c.textTertiary)),
        ],
      ]),
    );
  }
}

/// Weekly bars, oldest first; a deload week is grey.
class LiftWeekBars extends StatelessWidget {
  const LiftWeekBars({super.key, required this.weeks, required this.values, this.deload = const [], required this.color, required this.grey});
  final List<DateTime> weeks;
  final List<double> values;
  final List<bool> deload;
  final Color color, grey;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final top = values.fold(0.0, math.max);
    return Column(children: [
      Expanded(
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (i, v) in values.indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FractionallySizedBox(
                  heightFactor: top == 0 ? 0 : math.max(v / top, v > 0 ? 0.04 : 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: i < deload.length && deload[i] ? grey : color.withValues(alpha: i == values.length - 1 ? 0.55 : 1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: Gap.s4),
      Row(children: [
        Text(_date(weeks.first), style: SandType.footnote.copyWith(color: c.textTertiary)),
        const Spacer(),
        if (deload.contains(true)) ...[
          const Spacer(),
          Text('grey: a lighter week', style: SandType.footnote.copyWith(color: c.textTertiary)),
        ],
        const Spacer(),
        Text('this week', style: SandType.footnote.copyWith(color: c.textTertiary)),
      ]),
    ]);
  }
}

/// One dot per session; records are filled, the others hollow.
class _DotChart extends CustomPainter {
  _DotChart(this.pts, this.c, {required this.unit});
  final List<(DateTime, double, bool)> pts;
  final SignalColors c;
  final String unit;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 0.0, bottom = 16.0, top = 14.0;
    final lo = pts.map((p) => p.$2).reduce(math.min), hi = pts.map((p) => p.$2).reduce(math.max);
    final pad = (hi - lo) * 0.12 + 0.5;
    final a = lo - pad, b = hi + pad;
    final t0 = pts.first.$1.millisecondsSinceEpoch, t1 = pts.last.$1.millisecondsSinceEpoch;
    final w = size.width - left - 8, h = size.height - bottom - top;
    Offset at(DateTime t, double v) => Offset(
          left + 4 + (t1 == t0 ? w / 2 : (t.millisecondsSinceEpoch - t0) / (t1 - t0) * w),
          top + h - (v - a) / (b - a) * h,
        );
    final line = Paint()
      ..color = c.strain.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path();
    for (final (i, p) in pts.indexed) {
      final o = at(p.$1, p.$2);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(path, line);
    for (final p in pts) {
      final o = at(p.$1, p.$2);
      if (p.$3) {
        canvas.drawCircle(o, 5, Paint()..color = c.strain);
      } else {
        canvas.drawCircle(o, 4, Paint()..color = c.canvas);
        canvas.drawCircle(
          o,
          4,
          Paint()
            ..color = c.strain
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
    void label(String s, Offset o, {bool right = false}) {
      final tp = TextPainter(text: TextSpan(text: s, style: SandType.footnote.copyWith(color: c.textTertiary)), textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, right ? Offset(o.dx - tp.width, o.dy) : o);
    }

    String f(double v) => '${v < 100 ? v.toStringAsFixed(v % 1 == 0 ? 0 : 1) : thousands(v.round())}$unit';
    label(f(hi), const Offset(0, 0));
    label(_date(pts.first.$1), Offset(0, size.height - 14));
    label(_date(pts.last.$1), Offset(size.width, size.height - 14), right: true);
  }

  @override
  bool shouldRepaint(_DotChart old) => old.pts != pts || old.c != c;
}
