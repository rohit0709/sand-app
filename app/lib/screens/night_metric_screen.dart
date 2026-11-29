import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/findings.dart';
import '../data/night_detail.dart';
import '../data/nightly.dart';
import '../design/analytics.dart';
import '../design/charts.dart' show hhmm;
import '../design/reading_kit.dart';
import '../design/sand_charts.dart' show AreaLine, AreaMark;
import '../design/sand_dashboard.dart' show DashLevel, DashStatus;
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../design/statistics.dart';
import '../design/trend_chart.dart';
import '../today/today_model.dart' show MethodNote;
import 'package:metrics/metrics.dart' show skinTempSeries;
import 'reading_data.dart';
import 'sleep_measured_screen.dart';
import '../data/database.dart';
import '../design/sand_motion_nav.dart' show SandRoute;

enum NightMetric { hrv, restingHr, breathing, skinTemp, hrDip }

/// One overnight measure across your nights: HRV, resting heart rate or
/// breathing rate, in the Readings layout.
class NightMetricScreen extends StatelessWidget {
  const NightMetricScreen({super.key, required this.metric, required this.nights});
  final NightMetric metric;

  /// Stored nights, oldest first.
  final List<StoredNight> nights;

  /// Skin temperature against your normal, per night.
  Map<StoredNight, double?> get _skinDeviation {
    final series = skinTempSeries([for (final n in nights) _day(n.wake)], [for (final n in nights) n.skinTemp]);
    return {for (var i = 0; i < nights.length; i++) nights[i]: series[i]?.deviation};
  }

  double? _v(StoredNight n) => switch (metric) {
        NightMetric.hrv => n.hrv,
        NightMetric.restingHr => n.rhr,
        NightMetric.breathing => n.breathing,
        NightMetric.skinTemp => n.skinTemp,
        NightMetric.hrDip => n.hrDip,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final (title, unit, decimals, color, better) = switch (metric) {
      NightMetric.hrv => ('HRV', 'ms', 0, c.recovery, Better.up),
      NightMetric.restingHr => ('Resting heart rate', 'bpm', 0, c.heart, Better.down),
      NightMetric.breathing => ('Breathing rate', '/min', 1, c.sleep, Better.neither),
      NightMetric.skinTemp => ('Skin temperature', '°C', 2, c.heart, Better.neither),
      NightMetric.hrDip => ('Night vs day heart rate', '%', 0, c.heart, Better.up),
    };
    String fmt(double v) => '${v.toStringAsFixed(decimals)} $unit';
    final last = nights.last;
    final value = _v(last);
    final earlier = nights.sublist(0, nights.length - 1);
    final measured = [for (final n in nights) if (_v(n) != null) n];
    final series = nightSeries(nights, _v);
    // One baseline for the verdict, the sentence, the chart band, the
    // findings and the comparison, the same one the card on the tab uses.
    final normal = baselineOf(nightsByDay(nights, _v)).normal;
    final stats = measured.isEmpty
        ? null
        : SeriesStats.of([for (final n in measured) _v(n)!],
            [for (final n in measured) DateTime.fromMillisecondsSinceEpoch(n.wake * 1000)]);

    return ReadingPage(
      children: [
        ReadingHero(
          eyebrow: title,
          value: value == null ? Quantity.none : Quantity.of(value.toStringAsFixed(decimals), unit),
          color: color,
          verdict: value == null ? null : Verdict.compare(value, earlier.map(_v), better: better, unit: ' $unit', decimals: decimals),
          story: _story(value, stats, normal, fmt),
        ),
        const SizedBox(height: Gap.s32),
        if (series.where((p) => p.value != null).length >= 2)
          ChartFrame(
            title: 'Last ${series.length} nights',
            legend: [LegendItem(title, color), if (normal != null) LegendItem('Your normal', color, LegendMark.band)],
            builder: (onReadout) => TrendChart(
              points: series,
              color: color,
              normal: normal,
              decimals: decimals,
              unit: ' $unit',
              onReadout: onReadout,
            ),
          )
        else
          Text('The trend appears with the second night.', style: SandType.subhead.copyWith(color: c.textSecondary)),

        if (metric == NightMetric.hrv)
          _WithNightHalves(night: last, builder: (halves) => Findings([..._findings(normal), halves], color: color))
        else
          Findings(_findings(normal), color: color),
        if (normal != null && _weekMean != null)
          CompareDots(now: _weekMean!, normal: normal, color: color, format: fmt, nowLabel: 'Last 7 nights'),
        if (_action(normal) case final a?) ActionLine(a),

        DetailLink(children: () => [
        SandSectionTitle('$title: every night', top: 0),
        if (metric == NightMetric.hrv)
          FutureBuilder<NightDetail>(
            future: loadNightDetail(AppScope.dbOf(context), nights.last),
            builder: (context, snap) {
              final d = snap.data;
              if (d == null) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (d.windows.where((w) => w.rmssd != null).length >= 3) ...[
                    const SandSectionTitle('Last night, window by window'),
                    AreaLine(
                      points: [for (final w in d.windows) (w.start, w.rmssd)],
                      color: c.recovery,
                      unit: 'ms',
                      mark: AreaMark.highest,
                      smoothing: 1,
                    ),
                  ],
                  if (d.windows.isNotEmpty) ...[
                    const SandSectionTitle('Every HRV window'),
                    DataTableView(
                      columns: const [('Start', false), ('RMSSD', true), ('Mean HR', true), ('Coverage', true), ('Used', true)],
                      rows: [
                        for (final w in d.windows)
                          [
                            hhmm(DateTime.fromMillisecondsSinceEpoch(w.start * 1000)),
                            w.rmssd == null ? '–' : '${w.rmssd!.round()} ms',
                            w.meanHr == null ? '–' : '${w.meanHr!.round()}',
                            '${(w.coverage * 100).round()} %',
                            w.valid ? 'yes' : 'no',
                          ],
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        if (stats != null) ...[
          const SandSectionTitle('Statistics'),
          StatsTable(stats, format: fmt, show: switch (metric) {
            NightMetric.hrv => const [StatKey.n, StatKey.latest, StatKey.mean7, StatKey.mean, StatKey.sd, StatKey.z, StatKey.trend],
            NightMetric.restingHr => const [StatKey.n, StatKey.latest, StatKey.mean7, StatKey.mean, StatKey.latestVsMean, StatKey.sd, StatKey.trend],
            NightMetric.breathing => const [StatKey.n, StatKey.latest, StatKey.mean, StatKey.latestVsMean, StatKey.sd, StatKey.minMax],
            NightMetric.skinTemp => const [StatKey.n, StatKey.latest, StatKey.median, StatKey.latestVsMean, StatKey.sd, StatKey.minMax],
            NightMetric.hrDip => const [StatKey.n, StatKey.latest, StatKey.mean, StatKey.latestVsMean, StatKey.sd, StatKey.minMax],
          }, labels: const {StatKey.mean7: '7-night rolling mean', StatKey.mean: 'Mean, all nights'}),
          if (metric == NightMetric.hrv) ..._hrvExtras(c, measured),
        ],

        const SandSectionTitle('Every night'),
        DataTableView(
          columns: switch (metric) {
            NightMetric.hrv => const [('Night to', false), ('RMSSD', true), ('ln', true), ('Windows', true), ('Beats kept', true)],
            NightMetric.restingHr => const [('Night to', false), ('Lowest 30 min', true), ('Lowest 5 min', true), ('Sleep mean', true)],
            NightMetric.breathing => const [('Night to', false), ('Rate', true), ('Confidence', true)],
            NightMetric.skinTemp => const [('Night to', false), ('°C', true), ('Against your normal', true)],
            NightMetric.hrDip => const [('Night to', false), ('Dip', true), ('Band', true)],
          },
          rows: [
            for (final n in nights.reversed)
              [
                _date(n.wake),
                ...switch (metric) {
                  NightMetric.hrv => [
                      n.hrv == null ? '–' : '${n.hrv!.round()} ms',
                      n.lnHrv == null ? '–' : n.lnHrv!.toStringAsFixed(2),
                      '${n.hrvWindows}',
                      '${(n.beatsKept * 100).round()} %',
                    ],
                  NightMetric.restingHr => [
                      n.rhr == null ? '–' : n.rhr!.toStringAsFixed(1),
                      n.p['rhr5'] == null ? '–' : (n.p['rhr5'] as num).toStringAsFixed(1),
                      n.sleepHrMean == null ? '–' : n.sleepHrMean!.toStringAsFixed(1),
                    ],
                  NightMetric.breathing => [
                      n.breathing == null ? '–' : n.breathing!.toStringAsFixed(1),
                      '${(n.breathingConfidence * 100).round()} %',
                    ],
                  NightMetric.skinTemp => [
                      n.skinTemp == null ? '–' : n.skinTemp!.toStringAsFixed(2),
                      () {
                        final dev = _skinDeviation[n];
                        return dev == null ? '–' : '${dev >= 0 ? '+' : '−'}${dev.abs().toStringAsFixed(2)}';
                      }(),
                    ],
                  NightMetric.hrDip => [
                      n.hrDip == null ? '–' : '${n.hrDip!.round()} %',
                      n.hrDipBand?.replaceAll('_', '-') ?? '–',
                    ],
                },
              ],
          ],
          highlight: 0,
          onRowTap: (i) async {
            final night = nights.reversed.elementAt(i);
            final pic = await loadSleepPicture(AppScope.dbOf(context), upToWake: night.wake);
            if (pic != null && context.mounted) {
              Navigator.of(context).push(SandRoute(builder: (_) => MeasuredSleepScreen(picture: pic)));
            }
          },
        ),

        MethodDisclosure(switch (metric) {
          NightMetric.hrv => const MethodNote(
              summary: 'RMSSD over clean beat intervals in each 5-minute window of sleep (artefacts removed: outside '
                  '300–2000 ms or more than max(200 ms, 20 %) from the local median); the night is the median of '
                  'windows with enough clean beats. The 7-night rolling mean and the CV of ln RMSSD are the two '
                  'numbers sports science tracks for adaptation and fatigue.',
              citation: 'Task Force 1996; Miller 2021; Plews et al. 2012, 2013; Buchheit 2014',
              confidence: 'WHOOP 4.0 RMSSD vs ECG: CCC 0.94 (Dial 2025)',
              version: 'hrv-v1',
            ),
          NightMetric.restingHr => const MethodNote(
              summary: 'The lowest 30-minute average heart rate during sleep (windows need 80 % valid seconds). The '
                  'lowest 5 minutes and the sleep mean are shown for reference.',
              citation: 'docs/metrics/10-beats-hrv-rhr.md',
              confidence: 'Measured from your strap',
              version: 'hrv-v1',
            ),
          NightMetric.skinTemp => const MethodNote(
              summary: 'The median of settled skin-temperature readings during sleep, after the first 30 minutes '
                  'while the sensor warms. What matters is the change against your own normal (the median of up to 30 '
                  'earlier nights); two warm nights in a row beyond your normal are flagged as a possible sign of illness.',
              citation: 'Smarr et al. 2020; docs/metrics/23-skin-temperature.md',
              confidence: 'Straps that measure it (WHOOP 5.0); not a fever thermometer',
              version: kNightAlgorithm,
            ),
          NightMetric.hrDip => const MethodNote(
              summary: 'How far your average heart rate asleep sits below your average awake, as a percentage of the '
                  'awake value. A dip of 10 % or more is the usual healthy pattern ("dipper"); under 10 % is a '
                  '"non-dipper", and a night above the day is a "reverse dipper".',
              citation: 'Ben-Dov et al. 2007, Arch Intern Med 167:2116 (blunted night heart-rate dip); docs/metrics/21-sleep-details.md',
              confidence: 'Solid when the strap was worn all day and all night',
              version: 'hr-dip-v1',
            ),
          NightMetric.breathing => const MethodNote(
              summary: 'Breathing modulates the interval between heartbeats (respiratory sinus arrhythmia). The '
                  'breathing rate is the peak of that rhythm in a Lomb–Scargle spectrum of the beat series, from '
                  '5-minute sub-windows that must agree.',
              citation: 'Charlton et al. 2016; Lomb 1976; docs/metrics/21-sleep-details.md',
              confidence: 'Confidence per night in the table',
              version: 'sleep-v2',
            ),
        }),
        ]),
      ],
    );
  }

  List<double?> get _values => [for (final n in nights) _v(n)];

  /// The precision values are shown at, matching the card.
  double get decimalsStep => switch (metric) {
        NightMetric.breathing || NightMetric.skinTemp => 0.1,
        _ => 1,
      };

  /// Mean of the last 7 nights' values (from 4 of them).
  double? get _weekMean {
    final v = _values;
    final w = (v.length > 7 ? v.sublist(v.length - 7) : v).whereType<double>().toList();
    return w.length < 4 ? null : w.reduce((a, b) => a + b) / w.length;
  }

  /// What stands out, per metric (rules and thresholds in data/findings.dart).
  List<Finding?> _findings((double, double)? normal) {
    final v = _values;
    switch (metric) {
      case NightMetric.hrv:
        return [
          averageAgainstNormal(v, normal, what: 'HRV'),
          extremeIn(v, what: 'HRV'),
          swingier([for (final n in nights) n.lnHrv]),
        ];
      case NightMetric.restingHr:
        return [
          risenFor(v, by: 3, text: 'Up 3 bpm or more for 3 nights: a common early sign of illness or too little recovery.'),
          averageAgainstNormal(v, normal, what: 'resting heart rate', lowIsBad: false),
          extremeIn(v, what: 'resting heart rate', lowest: false, lowIsBad: false),
        ];
      case NightMetric.breathing:
        return [
          risenFor(v, by: 1, k: 2, text: 'Breathing 1 /min or more above usual for 2 nights: worth watching for illness.'),
        ];
      case NightMetric.skinTemp:
        final dev = [for (final n in nights) _skinDeviation[n]];
        final series = skinTempSeries([for (final n in nights) _day(n.wake)], [for (final n in nights) n.skinTemp]);
        final raised = series.isNotEmpty && (series.last?.elevated ?? false);
        return [
          if (raised)
            Finding('Raised two nights running: a possible early sign of illness.', FindingTone.attention,
                SeriesProof(dev.length > 21 ? dev.sublist(dev.length - 21) : dev, highlight: 2, threshold: 0)),
        ];
      case NightMetric.hrDip:
        return [smallDips(v)];
    }
  }

  /// What to do, only when a finding calls for it.
  String? _action((double, double)? normal) {
    final v = _values;
    switch (metric) {
      case NightMetric.hrv:
        final f = averageAgainstNormal(v, normal, what: 'HRV');
        return f != null && f.tone == FindingTone.attention
            ? 'Two easier days usually bring your average back into your normal.'
            : null;
      case NightMetric.restingHr:
        return risenFor(v, by: 3, text: '') != null ? 'If you feel run down, make today an easy one.' : null;
      default:
        return null;
    }
  }

  /// HRV: Plews' coefficient of variation of ln RMSSD over the last 7 nights,
  /// and the ln value itself.
  List<Widget> _hrvExtras(SignalColors c, List<StoredNight> measured) {
    final ln = [for (final n in measured) if (n.lnHrv != null) n.lnHrv!];
    final last7 = ln.length >= 3 ? ln.sublist(math.max(0, ln.length - 7)) : null;
    final cv = last7 == null ? null : SeriesStats.of(last7).cv;
    return [
      const SizedBox(height: Gap.s8),
      KeyValueTable([
        if (ln.isNotEmpty) ('ln RMSSD, latest', ln.last.toStringAsFixed(2)),
        if (cv != null) ('CV of ln RMSSD, ${last7!.length} nights', '${cv.toStringAsFixed(1)} %'),
      ]),
    ];
  }

  String? _story(double? value, SeriesStats? s, (double, double)? normal, String Function(double) fmt) {
    if (value == null) return 'Not enough clean heartbeats last night to measure this.';
    if (metric == NightMetric.hrDip) {
      final band = nights.last.hrDipBand?.replaceAll('_', '-');
      final lead = '${fmt(value)} lower asleep than awake last night${band == null ? '' : ', a $band pattern'}.';
      return lead;
    }
    if (normal == null) {
      return '${fmt(value)} last night. SAND learns your normal over your first 7 nights.';
    }
    final range = '${fmt(normal.$1)} to ${fmt(normal.$2)}';
    // The same rule as the card's status word (DashStatus.of).
    final st = DashStatus.of(value, normal, step: decimalsStep);
    switch (st.level) {
      case DashLevel.above:
        return 'Above your normal of $range last night.';
      case DashLevel.below:
        return 'Below your normal of $range last night.';
      case DashLevel.littleAbove:
        return 'A little above your normal of $range: within ordinary night-to-night change.';
      case DashLevel.littleBelow:
        return 'A little below your normal of $range: within ordinary night-to-night change.';
      default:
        break;
    }
    final third = (normal.$2 - normal.$1) / 3;
    final where = value < normal.$1 + third ? 'the low end of' : (value > normal.$2 - third ? 'the high end of' : 'the middle of');
    return 'In $where your normal of $range.';
  }

  static String _day(int epoch) {
    final d = DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static String _date(int epoch) {
    final d = DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
    const w = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${w[d.weekday - 1]} ${d.day}/${d.month}  ${hhmm(d)}';
  }
}

/// Last night's HRV through the night, split at the middle of the night, for
/// the "first half low" finding. Loads the night once.
class _WithNightHalves extends StatefulWidget {
  const _WithNightHalves({required this.night, required this.builder});
  final StoredNight night;
  final Widget Function(Finding? halves) builder;

  @override
  State<_WithNightHalves> createState() => _WithNightHalvesState();
}

class _WithNightHalvesState extends State<_WithNightHalves> {
  Future<NightDetail>? _detail;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _detail ??= loadNightDetail(AppScope.dbOf(context), widget.night);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<NightDetail>(
        future: _detail,
        builder: (context, snap) {
          final d = snap.data;
          if (d == null) return widget.builder(null);
          final mid = (widget.night.onset + widget.night.wake) ~/ 2;
          double? mean(Iterable<double?> v) {
            final x = v.whereType<double>().toList();
            return x.length < 3 ? null : x.reduce((a, b) => a + b) / x.length;
          }
          return widget.builder(firstHalfLow(
            firstHalf: mean([for (final w in d.windows) if (w.start < mid) w.rmssd]),
            secondHalf: mean([for (final w in d.windows) if (w.start >= mid) w.rmssd]),
          ));
        },
      );
}
