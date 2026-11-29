import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import '../../data/clock.dart';
import '../../data/database.dart';
import '../../data/performance_data.dart' show runMinutes;
import '../../data/today_data.dart';
import '../../design/analytics.dart';
import '../../design/components.dart' show BackLabel, BackLink, SignalPage;
import '../../design/sand_charts.dart';
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import '../../today/today_model.dart' show MethodNote;
import '../activity_tab.dart' show RoutePainter;
import '../tab_common.dart';

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
String _date(DateTime t) => '${t.day} ${_months[t.month - 1].substring(0, 3)}';
DateTime _monday(DateTime t) {
  final d = DateTime(t.year, t.month, t.day);
  return d.subtract(Duration(days: d.weekday - 1));
}

/// One recorded run.
class RunLine {
  const RunLine({required this.session, required this.track, required this.at, this.meanHr});
  final TrainingSessionRow session;
  final Track track;
  final DateTime at;
  final double? meanHr;
}

/// A best effort: seconds, when, and whether it set a record in the range.
class BestEffort {
  const BestEffort(this.seconds, this.at, this.pr);
  final double seconds;
  final DateTime at;
  final bool pr;
}

/// What the Running page shows. Measures: docs/metrics/80-performance-and-plan.md §8.
class RunningData {
  const RunningData({
    required this.runs,
    required this.ref,
    required this.series,
    required this.efforts,
    required this.longest,
    required this.weeks,
    required this.zones,
    required this.prKeys,
  });

  /// Newest first, every recorded run.
  final List<RunLine> runs;
  final double? ref;

  /// Pace (s/km) at [ref] per qualifying run in the last 12 weeks, oldest first.
  final List<(DateTime, double)> series;

  /// 1 km, 5 km, 10 km (keys in metres) over all runs.
  final Map<double, BestEffort> efforts;
  final RunLine? longest;

  /// Kilometres per week for the last 12 weeks, oldest first.
  final List<(DateTime, double)> weeks;

  /// Seconds in zones 1–5 over the runs of the last 12 weeks.
  final List<int> zones;

  /// Session ids that set a record in the range.
  final Set<int> prKeys;

  int get zoneTotal => zones.fold(0, (a, b) => a + b);
  double? get easyShare => zoneTotal == 0 ? null : (zones[0] + zones[1]) / zoneTotal;

  /// Seconds per km the pace at heart rate got faster between the first and last runs.
  double? get faster {
    final n = series.length;
    if (n < 2) return null;
    final k = n >= 6 ? 3 : n ~/ 2;
    double avg(Iterable<(DateTime, double)> v) => v.fold(0.0, (a, x) => a + x.$2) / v.length;
    return avg(series.take(k)) - avg(series.skip(n - k));
  }
}

Future<RunningData> loadRunning(AppDatabase db, {required DateTime now, double hrMax = 202, double restingHr = 60}) async {
  final all = await db.allTrainingSessions();
  final runs = <RunLine>[];
  final to = now;
  final from = to.subtract(const Duration(days: 84));
  for (final s in all) {
    if (s.sport != 'run' || !s.extra.contains('track')) continue;
    try {
      final raw = (jsonDecode(s.extra) as Map)['track'] as List? ?? const [];
      final t = cleanTrack([for (final p in raw) TrackPoint.fromList(p as List)]);
      if (t.points.length < 2) continue;
      runs.add(RunLine(session: s, track: t, at: DateTime.fromMillisecondsSinceEpoch(s.startUtc * 1000)));
    } catch (_) {}
  }
  runs.sort((a, b) => b.at.compareTo(a.at));
  bool inRange(DateTime t) => !t.isBefore(from) && !t.isAfter(to);

  // Pace at the reference heart rate (spec §8).
  final easy = <double>[];
  final perRun = <(RunLine, List<(double, double)>)>[];
  final zones = List<int>.filled(5, 0);
  final withHr = <int, double>{};
  for (final r in runs.reversed) {
    if (!inRange(r.at)) continue;
    final mins = await runMinutes(db, r.session, r.track);
    easy.addAll([for (final m in mins) if (m.$1 <= hrMax * 0.8) m.$1]);
    perRun.add((r, mins));
    final end = r.session.endUtc ?? (r.track.points.last.t ~/ 1000);
    final rows = await db.strapSamplesBetween(r.session.startUtc, end);
    final secs = [for (final x in rows) Second(ts: x.tsEpoch, hr: x.hr)];
    final z = zoneSeconds(secs, restingHr: restingHr, hrMax: hrMax);
    for (var i = 0; i < 5; i++) {
      zones[i] += z[i];
    }
    final hrs = [for (final x in rows) if (x.hr != null && x.hr! > 0) x.hr!];
    if (hrs.isNotEmpty) withHr[r.session.id] = hrs.reduce((a, b) => a + b) / hrs.length;
  }
  final ref = referenceHr(easy);
  final series = <(DateTime, double)>[];
  if (ref != null) {
    for (final (r, mins) in perRun) {
      final p = paceAtHr(mins, ref);
      if (p != null) series.add((r.at, p));
    }
  }

  // Best efforts, and which of them set a record inside the range.
  final efforts = <double, BestEffort>{};
  final prKeys = <int>{};
  for (final k in const [1000.0, 5000.0, 10000.0]) {
    double? best;
    RunLine? holder;
    var earlier = false;
    for (final r in runs.reversed) {
      final v = bestEfforts(r.track)[k];
      if (v == null) continue;
      if (best == null || v < best) {
        earlier = best != null;
        best = v;
        holder = r;
      }
    }
    if (best != null && holder != null) {
      final pr = earlier && inRange(holder.at);
      if (pr) prKeys.add(holder.session.id);
      efforts[k] = BestEffort(best, holder.at, pr);
    }
  }
  RunLine? longest;
  for (final r in runs) {
    if (longest == null || r.track.distance > longest.track.distance) longest = r;
  }

  final thisWeek = _monday(now);
  final km = <DateTime, double>{};
  for (final r in runs) {
    final w = _monday(r.at);
    km[w] = (km[w] ?? 0) + r.track.distance / 1000;
  }
  final weeks = [
    for (var k = 11; k >= 0; k--) (thisWeek.subtract(Duration(days: 7 * k)), km[thisWeek.subtract(Duration(days: 7 * k))] ?? 0.0),
  ];

  return RunningData(
    runs: [for (final r in runs) RunLine(session: r.session, track: r.track, at: r.at, meanHr: withHr[r.session.id])],
    ref: ref,
    series: series,
    efforts: efforts,
    longest: longest,
    weeks: weeks,
    zones: zones,
    prKeys: prKeys,
  );
}

const _method = MethodNote(
  summary: 'For each run of 15 minutes or more, the minutes after the first five are paired as heart rate and pace, and a line '
      'is fitted through them. Pace at your reference heart rate is where that line crosses it, so runs of different speeds '
      'compare. The reference is the median heart rate of your easy minutes over 12 weeks, rounded to 5 bpm. A run counts only '
      'when the reference sits inside the middle 80 % of its heart rates. Easy time is zones 1–2; about 80 % easy is the '
      'distribution Seiler found in endurance athletes.',
  citation: 'Friel (efficiency factor); Seiler 2010, Int J Sports Physiol Perform 5:276',
  confidence: 'Estimate',
  version: 'docs/metrics/80 §8',
);

/// Data › Running: pace at the same heart rate, best efforts and how easy you run.
class RunningPage extends StatefulWidget {
  const RunningPage({super.key, this.hrMax, this.restingHr});
  final double? hrMax, restingHr;

  @override
  State<RunningPage> createState() => _RunningPageState();
}

class _RunningPageState extends State<RunningPage> {
  Future<RunningData>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tank = context.dependOnInheritedWidgetOfExactType<TodayScope>()?.notifier?.tank;
    _future ??= loadRunning(
      AppScope.dbOf(context),
      now: appNow(),
      hrMax: widget.hrMax ?? tank?.hrMax ?? 202,
      restingHr: widget.restingHr ?? tank?.restingHr ?? 60,
    );
  }

  @override
  Widget build(BuildContext context) => BackLabel(
        'Data',
        child: FutureBuilder<RunningData>(
          future: _future,
          builder: (context, snap) {
            final d = snap.data;
            if (d == null) return const SignalPage(leading: BackLink(), children: []);
            return _body(context, d);
          },
        ),
      );

  Widget _body(BuildContext context, RunningData d) {
    final c = context.signal;
    final f = d.faster;
    final latest = d.series.isEmpty ? null : d.series.last.$2;
    final String story;
    if (latest == null || d.ref == null) {
      story = d.runs.isEmpty
          ? 'Record a run from Activity with the strap on to see pace at heart rate.'
          : 'Run with the strap on to see pace at heart rate.';
    } else if (f != null && f >= 5) {
      story = 'At the same heart rate you now run ${f.round()} s/km faster. Your easy base is growing.';
    } else {
      story = 'Your easy pace at ${d.ref!.round()} bpm is steady.';
    }
    final first = d.series.isEmpty ? null : d.series.first;
    return ReadingPage(
      estimate: true,
      children: [
        ReadingHero(
          eyebrow: 'Running',
          value: latest == null ? Quantity.none : Quantity.of(formatPace(latest), '/km at ${d.ref!.round()} bpm'),
          color: c.strain,
          detail: f != null && f >= 5 && first != null ? '↑ from ${formatPace(first.$2)} in ${_months[first.$1.month - 1]}' : null,
          story: story,
        ),
        if (d.series.length >= 2) ...[
          SandSectionTitle('Pace at ${d.ref!.round()} bpm, each run', top: Gap.s32),
          SandCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(height: 110, child: CustomPaint(painter: _PacePainter(d.series, c), size: Size.infinite)),
              const SizedBox(height: Gap.s8),
              Text('Faster is higher', style: SandType.footnote.copyWith(color: c.textTertiary)),
            ]),
          ),
        ],
        if (d.efforts.isNotEmpty) ...[
          const SandSectionTitle('Best efforts'),
          _efforts(context, d),
        ],
        if (d.runs.isNotEmpty) ...[
          const SandSectionTitle('Kilometres per week'),
          SandCard(
            child: DayColumns(
              days: [for (final w in d.weeks) (w.$1, w.$2)],
              color: c.strain,
              format: (v) => '${v.toStringAsFixed(1)} km',
              height: 120,
            ),
          ),
        ],
        if (d.zoneTotal > 0) ...[
          const SandSectionTitle('Time in heart-rate zones'),
          _zones(context, d),
        ],
        if (d.runs.isNotEmpty) ...[
          const SandSectionTitle('Runs'),
          for (final r in d.runs.take(3)) ...[_runRow(context, r, d), const SizedBox(height: Gap.s8)],
          if (d.runs.length > 3)
            SandRow(
              title: 'All ${d.runs.length} runs',
              onTap: () => openPage(
                context,
                SignalPage(
                  leading: const BackLink('Running'),
                  title: 'Runs',
                  children: [for (final r in d.runs) Padding(padding: const EdgeInsets.only(bottom: Gap.s8), child: _runRow(context, r, d))],
                ),
              ),
            ),
        ],
        const MethodDisclosure(_method),
      ],
    );
  }

  Widget _efforts(BuildContext context, RunningData d) {
    final c = context.signal;
    Widget cell(String label, String value, DateTime? at, bool pr) => Expanded(
          child: SandCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: SandType.footnote.copyWith(color: c.textSecondary)),
              const SizedBox(height: Gap.s4),
              Text(value, style: SandType.title.copyWith(color: c.text)),
              const SizedBox(height: Gap.s4),
              Text(
                at == null ? '–' : pr ? 'PR, ${_date(at)}' : _date(at),
                style: SandType.footnote.copyWith(color: pr ? c.positive : c.textTertiary),
              ),
            ]),
          ),
        );
    BestEffort? e(double k) => d.efforts[k];
    Widget effort(String label, double k) => cell(label, e(k) == null ? '–' : formatDuration(e(k)!.seconds), e(k)?.at, e(k)?.pr ?? false);
    final l = d.longest;
    return Column(children: [
      Row(children: [effort('1 km', 1000), const SizedBox(width: Gap.s8), effort('5 km', 5000)]),
      const SizedBox(height: Gap.s8),
      Row(children: [
        effort('10 km', 10000),
        const SizedBox(width: Gap.s8),
        cell('Longest', l == null ? '–' : '${(l.track.distance / 1000).toStringAsFixed(1)} km', l?.at, false),
      ]),
    ]);
  }

  Widget _zones(BuildContext context, RunningData d) {
    final c = context.signal;
    final colors = [c.hairlineStrong, c.positive, c.warning, c.strain, c.heart];
    final share = d.easyShare!;
    return SandCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 14,
            child: Row(children: [
              for (var i = 0; i < 5; i++)
                if (d.zones[i] > 0) Expanded(flex: d.zones[i], child: ColoredBox(color: colors[i])),
            ]),
          ),
        ),
        const SizedBox(height: Gap.s12),
        Wrap(spacing: Gap.s12, runSpacing: Gap.s4, children: [
          for (var i = 0; i < 5; i++)
            if (d.zones[i] > 0)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: colors[i], shape: BoxShape.circle)),
                const SizedBox(width: Gap.s4),
                Text('${kZoneNames[i]} ${(d.zones[i] / d.zoneTotal * 100).round()} %', style: SandType.footnote.copyWith(color: c.textSecondary)),
              ]),
        ]),
        const SizedBox(height: Gap.s12),
        Text('${(share * 100).round()} % easy (zones 1–2). Most base plans aim for about 80 %.',
            style: SandType.subhead.copyWith(color: c.text)),
      ]),
    );
  }

  Widget _runRow(BuildContext context, RunLine r, RunningData d) {
    final c = context.signal;
    final pr = d.prKeys.contains(r.session.id);
    final pace = r.track.pace;
    return SandCard(
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(10)),
          child: CustomPaint(painter: RoutePainter([for (final p in r.track.points) Offset(p.lon, -p.lat)], c.strain, c.text)),
        ),
        const SizedBox(width: Gap.s12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${(r.track.distance / 1000).toStringAsFixed(1)} km', style: SandType.headline.copyWith(color: c.text)),
            Text(
              [_date(r.at), if (pace != null) '${formatPace(pace)} /km', if (r.meanHr != null) '${r.meanHr!.round()} bpm'].join(', '),
              style: SandType.footnote.copyWith(color: c.textSecondary),
            ),
          ]),
        ),
        if (pr) Text('PR', style: SandType.footnote.copyWith(color: c.positive)),
      ]),
    );
  }
}

/// One dot per run, the latest filled, faster pace higher, three labels.
class _PacePainter extends CustomPainter {
  _PacePainter(this.pts, this.c);
  final List<(DateTime, double)> pts;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    var lo = pts.map((p) => p.$2).reduce((a, b) => a < b ? a : b);
    var hi = pts.map((p) => p.$2).reduce((a, b) => a > b ? a : b);
    if (hi - lo < 10) {
      lo -= 5;
      hi += 5;
    }
    const left = 44.0, pad = 8.0;
    final t0 = pts.first.$1.millisecondsSinceEpoch, t1 = pts.last.$1.millisecondsSinceEpoch;
    double x(DateTime t) => t1 == t0 ? left + (size.width - left) / 2 : left + (t.millisecondsSinceEpoch - t0) / (t1 - t0) * (size.width - left - pad);
    // Slow (large) at the bottom, fast (small) at the top.
    double y(double v) => pad + (v - lo) / (hi - lo) * (size.height - 2 * pad);
    for (final v in [lo, (lo + hi) / 2, hi]) {
      canvas.drawLine(Offset(left, y(v)), Offset(size.width, y(v)), Paint()..color = c.hairline);
      final tp = TextPainter(
        text: TextSpan(text: formatPace(v), style: SandType.footnote.copyWith(color: c.textTertiary)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y(v) - tp.height / 2));
    }
    for (final (i, p) in pts.indexed) {
      final last = i == pts.length - 1;
      canvas.drawCircle(
        Offset(x(p.$1), y(p.$2)),
        last ? 5 : 4,
        Paint()
          ..color = c.strain
          ..style = last ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_PacePainter o) => o.pts != pts;
}
