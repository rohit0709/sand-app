import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show NightPhysiology, morningLevel;

import '../data/database.dart';
import '../data/nightly.dart';
import '../design/analytics.dart';
import '../design/statistics.dart';
import '../design/trend_chart.dart';
import 'reading_data.dart';
import '../design/components.dart' show BackLink, MeasuredTag;
import '../design/sand_ui.dart';
import '../design/signal.dart';

/// Explore: any measured metric across your stored nights, against your own
/// normal, with plain statistics. Only measured nights; nothing filled in.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _Choice {
  const _Choice(this.label, this.unit, this.decimals, this.pick, this.color, [this.better = Better.neither]);
  final Better better;
  final String label;
  final String unit;
  final int decimals;
  final double? Function(StoredNight n, double? refill) pick;
  final Color Function(SignalColors) color;
}

final _choices = [
  _Choice('Sleep', ' h', 1, (n, _) => n.asleep / 3600, (c) => c.sleep),
  _Choice('HRV', ' ms', 0, (n, _) => n.hrv, (c) => c.recovery, Better.up),
  _Choice('Resting HR', ' bpm', 0, (n, _) => n.rhr, (c) => c.heart, Better.down),
  _Choice('Breathing', ' /min', 1, (n, _) => n.breathing, (c) => c.sleep),
  _Choice('Overnight refill', '', 0, (_, r) => r, (c) => c.recovery, Better.up),
  _Choice('Efficiency', ' %', 0, (n, _) => n.efficiency * 100, (c) => c.sleep, Better.up),
];

class _ExploreScreenState extends State<ExploreScreen> {
  int _i = 0;
  List<StoredNight>? _nights;
  List<double?> _refills = const [];
  StreamSubscription<Object?>? _sub;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sub ??= AppScope.dbOf(context).watchRecentNights(limit: 60).listen((rows) {
      final nights = [for (final r in rows.reversed) StoredNight(r)];
      final phys = [
        for (final n in nights) NightPhysiology(lnRmssd: n.lnHrv, restingHr: n.rhr, breathing: n.breathing),
      ];
      final refills = [for (var i = 0; i < phys.length; i++) morningLevel(phys[i], phys.sublist(0, i)).score];
      if (mounted) setState(() => (_nights = nights, _refills = refills));
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final nights = _nights;
    final ch = _choices[_i];
    final color = ch.color(c);
    final history = nights == null
        ? const <double?>[]
        : [for (var k = 0; k < nights.length; k++) ch.pick(nights[k], _refills[k])];
    final vals = history.whereType<double>().toList();
    final points = nights == null ? const <TrendPoint>[] : nightSeries(nights, (n) => ch.pick(n, _refills[nights.indexOf(n)]));

    return SandPage(
      title: 'Explore',
      tone: Tone.data,
      quietSky: true,
      leading: Navigator.of(context).canPop() ? const BackLink('Data') : null,
      actions: [if (vals.isNotEmpty) const MeasuredTag()],
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (var i = 0; i < _choices.length; i++)
                Padding(
                  padding: EdgeInsets.only(right: i == _choices.length - 1 ? 0 : Gap.s8),
                  child: Semantics(
                    button: true,
                    selected: i == _i,
                    child: SandPress(
                      onTap: () => setState(() => _i = i),
                      feel: Feel.choose,
                      child: AnimatedContainer(
                        duration: Motion.still(context) ? Duration.zero : Motion.quick,
                        curve: Motion.move,
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: Gap.s16),
                        alignment: Alignment.center,
                        decoration: ShapeDecoration(
                          color: i == _i ? c.sand.withValues(alpha: 0.14) : c.surfaceRaised,
                          shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(44)),
                        ),
                        child: Text(
                          _choices[i].label,
                          style: SandType.subhead.copyWith(color: i == _i ? c.text : c.textSecondary),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Gap.s32),
        if (nights == null)
          const SizedBox(height: 120)
        else if (vals.isEmpty)
          Text(
            ch.label == 'Overnight refill'
                ? 'The overnight refill needs 7 earlier nights to know your normal; it appears on the 8th.'
                : 'Nothing measured yet. Each night you wear the strap adds a point here.',
            style: SandType.body.copyWith(color: c.textSecondary),
          )
        else ...[
          ReadingHero(
            eyebrow: ch.label,
            value: Quantity.of(vals.last.toStringAsFixed(ch.decimals), ch.unit.trim().isEmpty ? null : ch.unit.trim()),
            color: color,
            verdict: Verdict.compare(vals.last, vals.sublist(0, vals.length - 1), better: ch.better, unit: ch.unit, decimals: ch.decimals),
          ),
          const SizedBox(height: Gap.s24),
          ChartFrame(
            title: 'Last ${points.length} days',
            legend: [LegendItem(ch.label, color), if (normalOf(vals) != null) LegendItem('Your normal', color, LegendMark.band)],
            builder: (onReadout) => vals.length < 2
                ? Text('The trend appears with the second night.', style: SandType.footnote.copyWith(color: c.textSecondary))
                : TrendChart(
                    key: ValueKey(_i),
                    points: points,
                    color: color,
                    normal: normalOf(vals),
                    unit: ch.unit,
                    decimals: ch.decimals,
                    onReadout: onReadout,
                  ),
          ),
          const SandSectionTitle('Statistics'),
          StatsTable(
            SeriesStats.of(vals, [for (var k = 0; k < nights.length; k++) if (ch.pick(nights[k], _refills[k]) != null) DateTime.fromMillisecondsSinceEpoch(nights[k].wake * 1000)]),
            format: (v) => '${v.toStringAsFixed(ch.decimals)}${ch.unit}',
            show: const [StatKey.n, StatKey.mean, StatKey.sd, StatKey.mean7, StatKey.minMax, StatKey.latestVsMean, StatKey.trend],
          ),
          const SandSectionTitle('Data'),
          DataTableView(
            columns: [('Night to', false), (ch.label, true)],
            rows: [
              for (var k = nights.length - 1; k >= 0; k--)
                [
                  _day(nights[k].wake),
                  () {
                    final v = ch.pick(nights[k], _refills[k]);
                    return v == null ? '–' : '${v.toStringAsFixed(ch.decimals)}${ch.unit}';
                  }(),
                ],
            ],
            highlight: 0,
          ),
        ],
      ],
    );
  }

  static String _day(int epoch) {
    final d = DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
    const w = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${w[d.weekday - 1]} ${d.day}/${d.month}';
  }


}
