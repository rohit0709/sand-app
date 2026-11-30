import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show LiftStatus, formatDuration, formatPace;
import 'package:store/store.dart';

import '../data/clock.dart';
import '../data/days.dart';
import '../data/imported_days.dart';
import '../data/lift_units.dart';
import '../data/database.dart';
import '../data/nightly.dart';
import '../data/performance_data.dart';
import '../data/profile.dart';
import '../data/today_data.dart';
import '../design/components.dart' show BackLink;
import '../design/sand_dashboard.dart';
import '../design/sand_icons.dart';
import '../design/sand_parts.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import 'accuracy_screen.dart';
import 'calendar_screen.dart';
import 'explore_screen.dart';
import 'imported_history_screen.dart';
import 'night_metric_screen.dart';
import 'profile_screen.dart';
import 'gap_cards.dart' show GapSpans;
import 'reading_data.dart' show normalOf;
import 'strap_entry.dart' show strapSync;
import 'tab_common.dart';
import 'performance/bjj_page.dart';
import 'performance/lifting_page.dart';
import 'performance/running_page.dart';

const _ranges = [(4, 'Last 4 weeks'), (12, 'Last 12 weeks'), (26, 'Last 6 months'), (52, 'Last year')];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
String _date(DateTime t) => '${t.day} ${_months[t.month - 1]}';

/// Data: how your sports are going. A verdict about progress and records,
/// a card per sport, the records, then the body over the same period.
class DataTab extends StatefulWidget {
  const DataTab({super.key});

  @override
  State<DataTab> createState() => _DataTabState();
}

class _DataTabState extends State<DataTab> {
  int _weeks = 12;
  String _sport = 'all';
  Future<PerformanceData>? _future;
  (int, int, int)? _key;
  Stream<List<ImportedDay>>? _imports;
  List<ImportedDay> _imported = const [];

  Future<PerformanceData> _load(AppDatabase db, int sessions) {
    final today = _dayOf(appNow());
    final key = (_weeks, today.millisecondsSinceEpoch ~/ 86400000, sessions);
    if (_key != key || _future == null) {
      _key = key;
      final to = today.add(const Duration(hours: 23, minutes: 59, seconds: 59));
      _future = loadPerformance(db, from: today.subtract(Duration(days: _weeks * 7 - 1)), to: to);
    }
    return _future!;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    final today = _dayOf(appNow());
    final from = today.subtract(Duration(days: _weeks * 7 - 1));
    _imports ??= watchImportedDays(db);
    return StreamBuilder<List<ImportedDay>>(
      stream: _imports,
      builder: (context, importSnap) {
        _imported = importSnap.data ?? const [];
        return StreamBuilder<List<TrainingSessionRow>>(
      stream: db.watchTrainingSessions(),
      builder: (context, snap) {
        final count = snap.data?.length ?? 0;
        return StreamBuilder(
          stream: db.watchDays(),
          builder: (context, daySnap) {
            final days = [for (final r in daySnap.data ?? const []) StoredDay(r)];
            return FutureBuilder<PerformanceData>(
              future: _load(db, count),
              builder: (context, perf) {
                final p = perf.data;
                return SandPage(
                  title: 'Data',
                  tone: Tone.data,
                  onRefresh: strapSync,
                  header: PullSyncHeader(builder: (sync) => PeriodHeader(
 syncLine: sync,
                    title: _ranges.firstWhere((r) => r.$1 == _weeks).$2,
                    line: p == null ? null : '${_date(from)} – ${_date(today)} · ${p.sessions} ${p.sessions == 1 ? 'session' : 'sessions'}',
                    dropDown: _RangeChips(weeks: _weeks, onPick: (w) {
                      setState(() => _weeks = w);
                      PeriodHeader.closeOf(context);
                    }),
                    actions: [
                      SandButton('Compare',
                          color: c.sand,
                          icon: SandIcons.trend,
                          kind: SandButtonKind.tinted,
                          height: 36,
                          expand: false,
                          onTap: () => openPage(context, const ExploreScreen())),
                    ],
                  )),
                  children: p == null ? const [] : _body(context, p, days),
                );
              },
            );
          },
        );
      },
    );
      },
    );
  }

  List<Widget> _body(BuildContext context, PerformanceData p, List<StoredDay> days) {
    final c = context.signal;
    final sentence = _sentence(p);
    final diff = p.records.length - p.previousRecords;
    bool shown(String id) => _sport == 'all' || _sport == id;
    final cards = <Widget>[
      if (p.lifting != null && shown('lift')) DashWide(_liftCard(context, p.lifting!, p)),
      if (p.bjj != null && shown('bjj')) DashWide(_bjjCard(context, p.bjj!, p)),
      if (p.running != null && shown('run')) DashWide(_runCard(context, p.running!, p)),
      if (p.swimming != null && shown('swim')) DashWide(_swimCard(context, p.swimming!, p)),
    ];
    return [
      VerdictBlock(
        sentence: sentence,
        value: p.sessions < 4 ? null : '${p.records.length}',
        label: p.sessions < 4 ? null : 'personal records',
        word: p.sessions < 4
            ? null
            : diff > 0
            ? '↑ $diff more than the $_weeks weeks before'
            : diff < 0
                ? '${-diff} fewer than the $_weeks weeks before'
                : 'same as before',
        wordColor: diff > 0 ? c.positive : c.textSecondary,
      ),
      const SizedBox(height: Gap.s24),
      _SportChips(selected: _sport, onPick: (s) => setState(() => _sport = s)),
      const SizedBox(height: Gap.s16),
      if (cards.isEmpty)
        Text('No sessions in this period.', style: SandType.footnote.copyWith(color: c.textTertiary))
      else
        DashGrid(cards),
      SandSectionTitle('Personal records'),
      _records(context, p.records),
      const SandSectionTitle('Your body'),
      ..._body2(context, p, days),
      const SandSectionTitle('More'),
      SandGroup(children: [
        SandRow(title: 'Any day or night', onTap: () => openPage(context, const CalendarScreen())),
        if (_imported.isNotEmpty)
          SandRow(
            title: 'From your earlier app',
            subtitle: '${_imported.length} nights from before SAND',
            onTap: () => openPage(context, ImportedHistoryScreen(before: _sandFirst(days))),
          ),
        SandRow(title: 'How accurate SAND is', onTap: () => openPage(context, const AccuracyScreen())),
      ]),
    ];
  }

  String _sentence(PerformanceData p) {
    if (p.sessions < 4) return 'Your sports history is building.';
    String lifts(List<LiftLine> l) {
      final names = [for (final x in l.take(3)) x.name.toLowerCase()];
      final s = names.length == 1 ? names.first : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
      return s[0].toUpperCase() + s.substring(1);
    }

    final parts = <String>[
      if (p.stuck.isNotEmpty)
        '${p.stuck.first.name} has been stuck at ${p.stuck.first.current.round()} kg for ${p.stuck.first.trend.stuckWeeks} weeks.',
      if (p.rising.isNotEmpty) '${lifts(p.rising)} ${p.rising.length == 1 ? 'is' : 'are'} still climbing.',
      if (p.fitter) 'You recover faster between rounds.',
      if ((p.runFasterSec ?? 0) >= 5) 'Your easy runs are faster at the same heart rate.',
      if ((p.swimFasterSec ?? 0) >= 2) 'Your swims are getting faster.',
    ];
    return parts.isEmpty ? 'A steady stretch across your sports.' : parts.take(2).join(' ');
  }

  // --- Sport cards ----------------------------------------------------------

  Widget _liftCard(BuildContext context, SportSummary s, PerformanceData p) {
    final c = context.signal;
    final shades = [c.strain, c.strain.withValues(alpha: 0.65), c.strain.withValues(alpha: 0.4)];
    final lines = s.lifts;
    final top = lines.take(3).toList();
    return DashCard(
      wide: true,
      title: 'Lifting',
      color: c.strain,
      value: '${s.sessions}',
      unit: s.sessions == 1 ? 'session' : 'sessions',
      pictureHeight: 0,
      picture: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 96,
          child: CustomPaint(
            painter: _LinesPainter(
              from: p.from,
              to: p.to,
              lines: [
                for (final (i, l) in top.indexed)
                  _Line(l.trend.perSession, l.trend.status == LiftStatus.stuck ? c.textTertiary : shades[i],
                      stuckWeeks: l.trend.status == LiftStatus.stuck ? l.trend.stuckWeeks : 0),
              ],
              shade: c.load,
            ),
            size: Size.infinite,
          ),
        ),
        const SizedBox(height: Gap.s12),
        for (final l in lines.take(4)) _LiftRow(l),
      ]),
      onTap: () => openPage(context, LiftingPage(from: p.from, to: p.to)),
    );
  }

  Widget _bjjCard(BuildContext context, SportSummary s, PerformanceData p) {
    final c = context.signal;
    final hr = s.stats['hr'], hrC = s.stats['hrChange'], drop = s.stats['drop'], dropC = s.stats['dropChange'];
    return DashCard(
      wide: true,
      title: 'BJJ',
      color: c.strain,
      value: s.weeks.fold(0.0, (a, w) => a + w.$2).toStringAsFixed(1),
      unit: 'h on the mat',
      pictureHeight: 0,
      picture: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 72,
          child: CustomPaint(painter: _BarsPainter([for (final w in s.weeks) w.$2], c.strain, solidFrom: s.weeks.length - 1), size: Size.infinite),
        ),
        const SizedBox(height: Gap.s12),
        Row(children: [
          Expanded(
            child: _Stat('Heart rate in rounds', hr == null ? '—' : '${hr.round()} bpm',
                hrC == null || hrC.abs() < 1 ? null : '${hrC < 0 ? '↓' : '↑'} ${hrC.abs().round()}', good: hrC != null && hrC < 0),
          ),
          Expanded(
            child: _Stat('Drop after a round', drop == null ? '—' : '${drop.round()} bpm',
                dropC == null || dropC.abs() < 1 ? null : '${dropC > 0 ? '↑' : '↓'} ${dropC.abs().round()}', good: dropC != null && dropC > 0),
          ),
        ]),
      ]),
      onTap: () => openPage(context, BjjPage(weeks: ((p.to.difference(p.from).inDays + 1) / 7).round())),
    );
  }

  Widget _runCard(BuildContext context, SportSummary s, PerformanceData p) {
    final c = context.signal;
    final easy = s.stats['easy'], ch = s.stats['easyChange'], best = s.stats['best'];
    return DashCard(
      wide: true,
      title: 'Running',
      color: c.strain,
      value: '${s.sessions}',
      unit: s.sessions == 1 ? 'run' : 'runs',
      pictureHeight: 0,
      picture: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (s.series.length >= 2)
          SizedBox(
            height: 72,
            // Pace is better when lower, so the line is drawn upside down.
            child: TrendPicture(values: [for (final x in s.series) -x.$2], color: c.strain),
          )
        else
          Text('Pace at a set heart rate needs two runs with the strap.', style: SandType.footnote.copyWith(color: c.textTertiary)),
        const SizedBox(height: Gap.s12),
        Row(children: [
          Expanded(
            child: _Stat('Easy pace', easy == null ? '—' : '${formatPace(easy)} /km',
                ch == null || ch.abs() < 1 ? null : '${ch > 0 ? '↑' : '↓'} ${ch.abs().round()} s ${ch > 0 ? 'faster' : 'slower'}, same heart',
                good: ch != null && ch > 0),
          ),
          Expanded(child: _Stat('Best 5 km', best == null ? '—' : formatDuration(best), null)),
        ]),
      ]),
      onTap: () => openPage(context, const RunningPage()),
    );
  }

  Widget _swimCard(BuildContext context, SportSummary s, PerformanceData p) {
    final c = context.signal;
    final pace = s.stats['pace'], best = s.stats['best'];
    return DashCard(
      wide: true,
      title: 'Swimming',
      color: c.strain,
      value: '${s.sessions}',
      unit: s.sessions == 1 ? 'swim' : 'swims',
      pictureHeight: 0,
      picture: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (s.series.length >= 2)
          SizedBox(height: 72, child: TrendPicture(values: [for (final x in s.series) -x.$2], color: c.strain)),
        if (s.series.length >= 2) const SizedBox(height: Gap.s12),
        Row(children: [
          Expanded(child: _Stat('Pace', pace == null ? '—' : '${formatPace(pace)} /100 m', null)),
          Expanded(child: _Stat('Best 1.5 km', best == null ? '—' : formatDuration(best), null)),
        ]),
      ]),
    );
  }

  // --- Records ---------------------------------------------------------------

  Widget _records(BuildContext context, List<PerfRecord> all) {
    final c = context.signal;
    if (all.isEmpty) {
      return Text('Records you set show here, dated.', style: SandType.footnote.copyWith(color: c.textTertiary));
    }
    Widget row(PerfRecord r) => SandRow(title: r.what, subtitle: _date(r.at), value: r.value);
    return SandGroup(children: [
      for (final r in all.take(4)) row(r),
      if (all.length > 4)
        SandRow(
          title: '${all.length - 4} more',
          onTap: () => openPage(
            context,
            SandPage(
              title: 'Personal records',
              tone: Tone.data,
              quietSky: true,
              leading: const BackLink('Data'),
              children: [SandGroup(children: [for (final r in all) row(r)])],
            ),
          ),
        ),
    ]);
  }

  // --- Your body -------------------------------------------------------------

  List<Widget> _body2(BuildContext context, PerformanceData p, List<StoredDay> days) {
    final c = context.signal;
    final scope = TodayScope.of(context);
    final nights = [
      for (final n in scope.picture?.recent ?? const <StoredNight>[])
        if (!DateTime.fromMillisecondsSinceEpoch(n.wake * 1000).isBefore(p.from)) n,
    ];
    final inRange = [for (final d in days) if (!d.date.isBefore(p.from) && !d.date.isAfter(p.to)) d];
    final mornings = [for (final d in inRange) d.morning];
    // Load per week, oldest first.
    DateTime monday(DateTime t) => DateTime(t.year, t.month, t.day).subtract(Duration(days: t.weekday - 1));
    final weekly = <DateTime, double>{};
    for (final d in days) {
      weekly[monday(d.date)] = (weekly[monday(d.date)] ?? 0) + d.load;
    }
    final weekKeys = [for (var w = monday(p.from); !w.isAfter(p.to); w = w.add(const Duration(days: 7))) w];
    final loads = [for (final w in weekKeys) weekly[w] ?? 0.0];
    final stall = _stallLine(p, days, weekly);
    final vo2 = [for (final d in inRange) d.n('vo2max')];
    final lastVo2 = vo2.lastWhere((v) => v != null, orElse: () => null);
    // One value per calendar day, so a missing night is an empty day and a
    // trend line breaks there (spec §3.6).
    final pic = scope.picture;
    final hrv = pic == null ? <double?>[] : pic.byDay((n) => n.hrv);
    final asleepDay = pic == null ? <double?>[] : pic.byDay((n) => n.asleep / 3600);
    final dayEnd = pic == null ? null : DateTime.fromMillisecondsSinceEpoch(pic.last.wake * 1000);
    final nightDates = dayEnd == null
        ? const <DateTime>[]
        : [for (var i = 0; i < hrv.length; i++) DateTime(dayEnd.year, dayEnd.month, dayEnd.day - (hrv.length - 1 - i))];
    // Days from an earlier app's export, before SAND's first, fill the
    // start of the trend so it isn't empty on day one; the note says where
    // they came from (docs/features/switching-from-whoop-noop.md).
    // SAND's first measured night (the 60-day window starts with empty days).
    DateTime? firstMeasured() {
      for (var i = 0; i < nightDates.length; i++) {
        if (hrv[i] != null || asleepDay[i] != null) return nightDates[i];
      }
      return _sandFirst(days);
    }
    final sandFirst = firstMeasured();
    final early = [
      for (final d in _imported)
        if (!d.date.isBefore(p.from) && (sandFirst == null || d.date.isBefore(sandFirst))) d,
    ];
    String? earlyNote(double? Function(ImportedDay) pick) {
      final k = early.where((d) => pick(d) != null).length;
      if (k == 0) return null;
      final app = early.every((d) => d.fromWhoop) ? 'WHOOP' : early.every((d) => !d.fromWhoop) ? 'NOOP' : 'WHOOP, NOOP';
      return sandFirst == null ? 'All $k from $app' : '$k nights from $app';
    }
    // One value per day from the first imported day to SAND's last: the
    // export's before SAND's first night, SAND's from then on.
    final DateTime? joinFrom = early.isEmpty ? null : early.first.date;
    final DateTime? joinTo = nightDates.isEmpty ? (early.isEmpty ? null : early.last.date) : nightDates.last;
    final joinDates = joinFrom == null || joinTo == null
        ? nightDates
        : [for (var t = joinFrom; !t.isAfter(joinTo); t = DateTime(t.year, t.month, t.day + 1)) t];
    List<double?> joined(List<double?> own, double? Function(ImportedDay) pick) {
      if (joinFrom == null) return own;
      final mine = {for (var i = 0; i < nightDates.length; i++) nightDates[i]: own[i]};
      final theirs = {for (final d in early) d.date: pick(d)};
      return [for (final t in joinDates) (sandFirst != null && !t.isBefore(sandFirst)) ? mine[t] : theirs[t]];
    }
    final hrvAll = joined(hrv, (d) => d.hrv);
    final hrvDates = joinDates;
    final asleepAll = joined(asleepDay, (d) => d.asleepHours);
    final asleepDates = joinDates;
    final hrvNote = earlyNote((d) => d.hrv);
    final asleepNote = earlyNote((d) => d.asleepHours);
    final lastHrv = hrvAll.lastWhere((v) => v != null, orElse: () => null);
    final asleep = asleepAll.whereType<double>().toList();
    Widget trend(List<double?> v, Color color, (double, double)? normal) => nightDates.isEmpty
        ? TrendPicture(values: v, color: color, normal: normal)
        : GapSpans(
            from: nightDates.first,
            to: nightDates.last.add(const Duration(days: 1)),
            min: const Duration(hours: 24),
            builder: (gaps) => TrendPicture(values: v, color: color, normal: normal, dates: nightDates, gaps: gaps),
          );
    // With imported days the dates run past SAND's, and their gaps are the
    // export's own: no strap gap hatching there.
    Widget trendOn(List<double?> v, List<DateTime> dates, Color color, (double, double)? normal) =>
        identical(dates, nightDates) ? trend(v, color, normal) : TrendPicture(values: v, color: color, normal: normal, dates: dates);
    final weight = profile.value.weightKg;
    String hm(double h) => '${h.floor()} h ${((h - h.floor()) * 60).round().toString().padLeft(2, '0')} m';
    return [
      DashGrid([
        if (mornings.whereType<double>().length >= 2)
        DashWide(DashCard(
          wide: true,
          title: 'Reserve on waking, against Load per week',
          color: c.recovery,
          value: mornings.lastWhere((v) => v != null, orElse: () => null)?.round().toString() ?? '—',
          pictureHeight: 0,
          picture: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(height: 72, child: TrendPicture(values: mornings, color: c.recovery, normal: normalOf(mornings))),
            const SizedBox(height: Gap.s12),
            SizedBox(
              height: 48,
              child: CustomPaint(
                painter: _BarsPainter(loads, c.strain, solidFrom: loads.length - 4),
                size: Size.infinite,
              ),
            ),
          ]),
          note: stall,
        )),
        if (lastVo2 != null)
        DashCard(
          title: 'VO₂max',
          color: c.recovery,
          value: lastVo2.toStringAsFixed(0),
          unit: 'ml/kg/min',
          picture: vo2.whereType<double>().length >= 2 ? TrendPicture(values: vo2, color: c.recovery) : null,
        ),
        DashCard(
          title: 'Weight',
          color: c.sand,
          value: weight == null ? '—' : weight.toStringAsFixed(1),
          unit: weight == null ? null : 'kg',
          note: weight == null ? 'Add it in your body' : null,
          onTap: weight == null ? () => openPage(context, const ProfileScreen()) : null,
        ),
        if (lastHrv != null)
        DashCard(
          title: 'HRV',
          color: c.recovery,
          value: lastHrv.round().toString(),
          unit: 'ms',
          picture: hrvAll.whereType<double>().length >= 2 ? trendOn(hrvAll, hrvDates, c.recovery, normalOf(hrvAll)) : null,
          note: hrvNote,
          onTap: nights.isEmpty ? null : () => openPage(context, LiveReading((d) => NightMetricScreen(metric: NightMetric.hrv, nights: d.picture?.recent ?? nights))),
        ),
        if (asleep.isNotEmpty)
        DashCard(
          title: 'Asleep',
          color: c.sleep,
          value: hm(asleep.last),
          picture: asleep.length >= 2 ? trendOn(asleepAll, asleepDates, c.sleep, normalOf(asleepAll)) : null,
          note: asleepNote,
        ),
      ]),
    ];
  }

  /// SAND's first stored day, or null before it has one.
  DateTime? _sandFirst(List<StoredDay> days) =>
      days.isEmpty ? null : days.map((d) => d.date).reduce((a, b) => a.isBefore(b) ? a : b);

  /// "The N weeks Bench stalled are the N weeks Load rose and Reserve fell."
  /// Only when a lift is stuck and both moved against the N weeks before.
  String? _stallLine(PerformanceData p, List<StoredDay> days, Map<DateTime, double> weekly) {
    if (p.stuck.isEmpty) return null;
    final lift = p.stuck.first;
    final n = lift.trend.stuckWeeks.clamp(1, 8);
    DateTime monday(DateTime t) => DateTime(t.year, t.month, t.day).subtract(Duration(days: t.weekday - 1));
    final thisMonday = monday(p.to);
    double load(int from, int to) {
      var sum = 0.0;
      for (var k = from; k < to; k++) {
        sum += weekly[thisMonday.subtract(Duration(days: 7 * k))] ?? 0;
      }
      return sum / (to - from);
    }

    double? morning(int from, int to) {
      final a = thisMonday.subtract(Duration(days: 7 * (to - 1)));
      final b = thisMonday.subtract(Duration(days: 7 * from)).add(const Duration(days: 7));
      final v = [for (final d in days) if (!d.date.isBefore(a) && d.date.isBefore(b) && d.morning != null) d.morning!];
      return v.isEmpty ? null : v.reduce((x, y) => x + y) / v.length;
    }

    final now = morning(0, n), before = morning(n, 2 * n);
    if (now == null || before == null) return null;
    if (load(0, n) <= load(n, 2 * n) || now >= before) return null;
    return 'The $n weeks ${lift.name} stalled are the $n weeks Load rose and Reserve fell.';
  }
}

// ---------------------------------------------------------------------------
// Small pieces.
// ---------------------------------------------------------------------------

class _RangeChips extends StatelessWidget {
  const _RangeChips({required this.weeks, required this.onPick});
  final int weeks;
  final void Function(int) onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: Gap.s8, runSpacing: Gap.s8, children: [
      for (final (w, label) in _ranges)
        _Pill(label: {4: '4 weeks', 12: '12 weeks', 26: '6 months', 52: '1 year'}[w]!, selected: w == weeks, onTap: () => onPick(w), semantics: label),
    ]);
  }
}

class _SportChips extends StatelessWidget {
  const _SportChips({required this.selected, required this.onPick});
  final String selected;
  final void Function(String) onPick;

  @override
  Widget build(BuildContext context) {
    const sports = [('all', 'All'), ('lift', 'Lifting'), ('bjj', 'BJJ'), ('run', 'Running'), ('swim', 'Swimming')];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final (id, label) in sports) ...[
          _Pill(label: label, selected: id == selected, onTap: () => onPick(id)),
          const SizedBox(width: Gap.s8),
        ],
      ]),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.selected, required this.onTap, this.semantics});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Semantics(
      button: true,
      selected: selected,
      label: semantics ?? label,
      excludeSemantics: true,
      child: SandPress(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: Gap.s16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.sand.withValues(alpha: 0.16) : c.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(label, style: SandType.subhead.copyWith(color: selected ? c.sand : c.textSecondary, fontWeight: selected ? FontWeight.w600 : null)),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.change, {this.good = false});
  final String label;
  final String value;
  final String? change;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: SandType.footnote.copyWith(color: c.textTertiary)),
      const SizedBox(height: 2),
      Text.rich(TextSpan(text: value, style: SandType.subhead.copyWith(color: c.text), children: [
        if (change != null) TextSpan(text: '  $change', style: SandType.footnote.copyWith(color: good ? c.positive : c.textSecondary)),
      ])),
    ]);
  }
}

class _LiftRow extends StatelessWidget {
  const _LiftRow(this.l);
  final LiftLine l;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final ch = l.trend.change;
    final stuck = l.trend.status == LiftStatus.stuck;
    final String note;
    final Color color;
    if (stuck) {
      note = 'stuck ${l.trend.stuckWeeks} weeks';
      color = c.load;
    } else if (ch != null && ch.abs() >= 1) {
      note = '${ch > 0 ? '↑' : '↓'} ${ch.abs().round()}${l.hadPr ? ' · PR' : ''}';
      color = ch > 0 ? c.positive : c.textSecondary;
    } else {
      note = l.hadPr ? 'PR' : 'steady';
      color = l.hadPr ? c.positive : c.textTertiary;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(child: Text(l.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: SandType.subhead.copyWith(color: c.text))),
        const SizedBox(width: Gap.s12),
        SizedBox(
          width: 64,
          child: Text('${liftUnits.value.show(l.current).round()} ${liftUnits.value.label}',
              textAlign: TextAlign.right,
              style: SandType.subhead.copyWith(color: c.text, fontFeatures: const [FontFeature.tabularFigures()])),
        ),
        SizedBox(width: 104, child: Text(note, textAlign: TextAlign.right, style: SandType.footnote.copyWith(color: color))),
      ]),
    );
  }
}

class _Line {
  const _Line(this.points, this.color, {this.stuckWeeks = 0});
  final List<(DateTime, double)> points;
  final Color color;
  final int stuckWeeks;
}

/// Estimated one-rep max over the period, one line per lift on a shared scale.
class _LinesPainter extends CustomPainter {
  _LinesPainter({required this.from, required this.to, required this.lines, required this.shade});
  final DateTime from, to;
  final List<_Line> lines;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [for (final l in lines) for (final p in l.points) p.$2];
    if (all.isEmpty) return;
    var lo = all.reduce((a, b) => a < b ? a : b), hi = all.reduce((a, b) => a > b ? a : b);
    if (hi - lo < 5) {
      lo -= 2.5;
      hi += 2.5;
    }
    final span = to.difference(from).inSeconds.toDouble();
    double x(DateTime t) => (t.difference(from).inSeconds / span).clamp(0.0, 1.0) * size.width;
    double y(double v) => size.height - 6 - (v - lo) / (hi - lo) * (size.height - 12);
    for (final l in lines) {
      if (l.stuckWeeks > 0) {
        final x0 = x(to.subtract(Duration(days: l.stuckWeeks * 7)));
        canvas.drawRect(Rect.fromLTRB(x0, 0, size.width, size.height), Paint()..color = shade.withValues(alpha: 0.10));
      }
    }
    for (final l in lines.reversed) {
      final paint = Paint()
        ..color = l.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      final path = Path();
      for (final (i, p) in l.points.indexed) {
        final o = Offset(x(p.$1), y(p.$2));
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      if (l.points.length == 1) {
        canvas.drawCircle(Offset(x(l.points.first.$1), y(l.points.first.$2)), 3, Paint()..color = l.color);
      } else {
        canvas.drawPath(path, paint);
        final last = l.points.last;
        canvas.drawCircle(Offset(x(last.$1), y(last.$2)), 3.5, Paint()..color = l.color);
      }
    }
  }

  @override
  bool shouldRepaint(_LinesPainter o) => o.lines != lines || o.from != from || o.to != to;
}

/// Weekly amounts from zero; weeks from [solidFrom] on in full colour, earlier ones paler.
class _BarsPainter extends CustomPainter {
  _BarsPainter(this.values, this.color, {required this.solidFrom});
  final List<double> values;
  final Color color;
  final int solidFrom;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final top = values.reduce((a, b) => a > b ? a : b);
    final w = size.width / values.length;
    for (final (i, v) in values.indexed) {
      final h = top <= 0 ? 0.0 : v / top * size.height;
      final rect = Rect.fromLTWH(i * w + w * 0.18, size.height - h.clamp(2, size.height), w * 0.64, h.clamp(2, size.height));
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()..color = i >= solidFrom ? color : color.withValues(alpha: 0.4),
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter o) => o.values != values || o.color != color || o.solidFrom != solidFrom;
}
