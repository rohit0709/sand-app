import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart'
    show kForecastHalfWidth50, kForecastHalfWidth80, kSleepPointsPerHour, kLoadPointsPerImpulse, kZoneFloors, kZoneNames, kHrMaxSeed, kMorningMinNights;

import '../data/findings.dart';
import '../data/gaps.dart' show kMinScoredSleepSeconds;
import '../data/tank.dart';
import '../design/analytics.dart';
import '../design/charts.dart';
import '../design/components.dart';
import '../design/reading_kit.dart';
import '../design/sand_charts.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../design/sleep_windows_chart.dart' show ZoneBars;
import '../design/statistics.dart';
import '../design/trend_chart.dart';
import '../today/today_model.dart';
import 'reading_data.dart';

// Readings for Reserve, the overnight refill and Load, in the shared
// analytics language (docs/design/analytics-language.md).

String _date(DateTime d) {
  const w = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${w[d.weekday - 1]} ${d.day}/${d.month}';
}

DateTime _wakeDay(int epoch) {
  final d = DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
  return DateTime(d.year, d.month, d.day);
}

List<TrendPoint> _morningSeries(TankToday t) => [
      for (var i = 0; i < t.morningNights.length && i < t.mornings.length; i++)
        TrendPoint(_wakeDay(t.morningNights[i].wake), t.mornings[i]),
    ];

/// The mornings before today by calendar day (S1), the same last 30 as
/// [baselineOf], so a verdict and its band never disagree.
List<double?> _earlierMornings(TankToday t) {
  final v = t.morningsByDay;
  return v.length < 2 ? const [] : v.sublist(math.max(0, v.length - 31), v.length - 1);
}

// ---------------------------------------------------------------------------
// Reserve.
// ---------------------------------------------------------------------------

class ReserveScreen extends StatelessWidget {
  const ReserveScreen({super.key, required this.tank, required this.now});
  final TankToday tank;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final t = tank;
    final r = t.reserve!;
    final color = c.reserve(r.nowValue);
    final awakeUsed = -(r.ledger.where((e) => e.label == 'Being awake').fold(0.0, (a, e) => a + e.amount));
    final loadUsed = t.loadSoFar;
    final f = r.tomorrow!;
    final mornings = _morningSeries(t);
    final normal = baselineOf(t.morningsByDay).normal;

    final story = 'You woke with ${r.wakeValue.round()} after ${hoursMinutesLong(t.lastSleepHours * 60)} asleep. '
        'Being awake has used ${awakeUsed.round()} so far and activity ${loadUsed.toStringAsFixed(1)}; '
        'at this pace you reach ${r.bedtimeValue.round()} by ${hhmm(r.bedtime)}. '
        'Tomorrow likely ${f.low.round()}–${f.high.round()}'
        '${r.extraSleepHours >= 0.25 ? ', or back to your usual with about ${(r.extraSleepHours * 60).round()} min more sleep than usual tonight' : ''}.';

    return ReadingPage(
      children: [
        ReadingHero(
          eyebrow: 'Reserve now',
          value: Quantity.of('${r.nowValue.round()}'),
          shared: 'reserve-now',
          color: color,
          detail: 'Refilled to ${r.wakeValue.round()} this morning; about ${r.bedtimeValue.round()} by ${hhmm(r.bedtime)}',
          story: story,
        ),
        const SizedBox(height: Gap.s32),
        ChartFrame(
          title: 'Today',
          legend: [LegendItem('Reserve', color), LegendItem('Projected', color, LegendMark.dashed)],
          builder: (onReadout) => DayLineChart(reserve: r, height: 170, onReadout: onReadout),
        ),

        const SandSectionTitle('In numbers'),
        StatGrid([
          Stat('Refilled to', Quantity.of('${r.wakeValue.round()}'), c.recovery,
              verdict: Verdict.compare(r.wakeValue, _earlierMornings(t), better: Better.up)),
          Stat('By bedtime', Quantity.of('${r.bedtimeValue.round()}'), c.reserve(r.bedtimeValue), note: 'at ${hhmm(r.bedtime)}, if the rest stays easy'),
          Stat('Used by being awake', Quantity.of('${awakeUsed.round()}'), c.sleep, note: 'sleep pressure since ${hhmm(r.wake)}'),
          Stat('Used by Load', Quantity.of(loadUsed.toStringAsFixed(1)), c.strain, note: '${t.bouts.length} activities'),
          Stat('Tomorrow', Quantity([('${f.low.round()}–${f.high.round()}', null)]), c.reserveMid, note: 'expected ${f.expected.round()}'),
          Stat('Extra sleep tonight', Quantity.of('${(r.extraSleepHours * 60).round()}', 'min'), c.sleep,
              note: r.extraSleepHours < 0.25 ? 'none needed' : 'to be back to your usual'),
        ]),

        const SandSectionTitle('Where it went'),
        LedgerChart(reserve: r),
        const SizedBox(height: Gap.s16),
        SandGroup(children: [
          _ledgerRow(c.textTertiary, 'Last night, at bedtime', 'where yesterday ended', '${r.yesterdayEnd.round()}'),
          for (final e in r.ledger)
            _ledgerRow(
              e.amount >= 0 ? c.sleep : (e.label == 'Being awake' ? c.sleep : c.strain),
              e.label,
              '${e.detail}, ${hhmm(e.start)}–${hhmm(e.end)}',
              signed(e.amount),
              amountColor: e.amount >= 0 ? c.recovery : c.textSecondary,
            ),
          _ledgerRow(color, 'Now', hhmm(now), '${r.nowValue.round()}'),
        ]),

        const SandSectionTitle('Forecast statistics'),
        KeyValueTable([
          ('Expected', '${f.expected.round()}'),
          ('50 % range', '± ${kForecastHalfWidth50.toStringAsFixed(1)}'),
          ('80 % range', '± ${kForecastHalfWidth80.toStringAsFixed(1)}'),
          ('Back-test error (MAE)', '17.5 vs 20.4 naive'),
          ('Sleep effect', '+${kSleepPointsPerHour.toStringAsFixed(1)} / h, to +1 h'),
          ('Load cost', '${kLoadPointsPerImpulse.toStringAsFixed(3)} / impulse'),
          ('Your usual', Verdict.usualOf(_earlierMornings(t))?.round().toString() ?? 'learning'),
          ('Fitted on', '753 day pairs'),
        ]),

        if (mornings.where((p) => p.value != null).length >= 2) ...[
          const SandSectionTitle('History'),
          ChartFrame(
            title: 'Morning levels',
            legend: [LegendItem('Refilled to', c.recovery), if (normal != null) LegendItem('Your normal', c.recovery, LegendMark.band)],
            builder: (onReadout) => TrendChart(points: mornings, color: c.recovery, normal: normal, onReadout: onReadout),
          ),
        ],

        const SandSectionTitle('Hour by hour'),
        DataTableView(
          columns: const [('Time', false), ('Reserve', true), ('Load so far', true)],
          rows: [
            for (final (ts, _, load) in t.day.minutes.where((m) => DateTime.fromMillisecondsSinceEpoch(m.$1 * 1000).minute == 0))
              () {
                final at = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
                final p = r.past.lastWhere((p) => !p.time.isAfter(at), orElse: () => r.past.first);
                return [hhmm(at), '${p.value.round()}', load.toStringAsFixed(1)];
              }(),
          ],
        ),
        MethodDisclosure(r.method),
      ],
    );
  }
}

/// One line of where Reserve went: a dot in its colour, what, when, how much.
SandRow _ledgerRow(Color color, String label, String detail, String amount, {Color? amountColor}) => SandRow(
      leading: SizedBox(
        width: 7,
        height: 7,
        child: DecoratedBox(decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      ),
      title: label,
      subtitle: detail,
      value: amount,
      valueColor: amountColor,
    );

// ---------------------------------------------------------------------------
// Overnight refill.
// ---------------------------------------------------------------------------

const _reserveMethod = MethodDisclosure(MethodNote(
  summary: 'Composite = 0.6 × z(ln RMSSD) − 0.3 × z(resting HR) − 0.1 × max(0, z(breathing)), each against '
      'your previous 30 nights (mean and sample SD; at least 7), then placed on your own historical 0–100 '
      'scale. Breathing never raises it. Sleep length is not added directly.',
  citation: 'Plews 2013; Buchheit 2014; docs/metrics/30-sleep-load-reserve.md',
  confidence: 'Rank 0.84 vs WHOOP recovery, 826 nights',
  version: 'morning-v1',
));

class RecoveryScreen extends StatelessWidget {
  const RecoveryScreen({super.key, required this.tank});
  final TankToday tank;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final t = tank;
    final m = t.morning;
    final n = t.night;
    final score = m.score;
    if (score == null) {
      final more = kMorningMinNights - m.baselineNights;
      final short = n.asleep < kMinScoredSleepSeconds;
      return ReadingPage(
        children: [
          ReadingHero(
            eyebrow: 'Overnight refill',
            value: Quantity.none,
            color: c.recovery,
            // A night under 3 h has no refill but is not "learning" (S2).
            detail: short ? 'Under 3 h asleep' : '${t.relearnNightsToGo != null ? 'Re-learning' : 'Learning'} your normal, ${m.baselineNights} of $kMorningMinNights nights',
            story: short
                ? 'A night under 3 h asleep gives no refill: there is too little sleep to compare with your normal.'
                : 'Reserve compares each morning\'s HRV, resting heart rate and breathing with your own normal. '
                    'It needs $more more ${more == 1 ? 'night' : 'nights'} before the first reading.',
          ),
          const SizedBox(height: Gap.s32),
          const SandSectionTitle('Last night'),
          KeyValueTable([
            ('HRV', n.hrv == null ? '–' : '${n.hrv!.round()} ms'),
            ('Resting heart rate', n.rhr == null ? '–' : '${n.rhr!.round()} bpm'),
            ('Breathing', n.breathing == null ? '–' : '${n.breathing!.toStringAsFixed(1)} /min'),
          ]),
          _reserveMethod,
        ],
      );
    }
    String sd(double? z) => z == null ? '–' : '${z >= 0 ? '+' : '−'}${z.abs().toStringAsFixed(2)}';
    String words(double? z, {bool lowerIsBetter = false}) {
      if (z == null) return 'not measured';
      final g = lowerIsBetter ? -z : z;
      if (g >= 1.5) return 'well above your normal';
      if (g >= 0.5) return 'above your normal';
      if (g > -0.5) return 'close to your normal';
      if (g > -1.5) return 'below your normal';
      return 'well below your normal';
    }

    Contributor part(String name, String reading, double? z, double weight, {bool lowerIsBetter = false, bool onlyLowers = false}) {
      final signed = z == null ? 0.0 : (lowerIsBetter ? -z : z) * weight;
      final effect = signed.abs() < 0.05 || (onlyLowers && signed > 0) ? Effect.neutral : (signed > 0 ? Effect.raises : Effect.lowers);
      return Contributor(
        name: name,
        reading: reading,
        effect: effect,
        weight: math.max(0.02, signed.abs()),
        explanation: '${words(z, lowerIsBetter: lowerIsBetter)[0].toUpperCase()}${words(z, lowerIsBetter: lowerIsBetter).substring(1)}'
            '${z == null ? '' : ' over your last ${m.baselineNights} nights'}.',
      );
    }

    final zb = m.zBreathing == null ? null : math.max(0.0, m.zBreathing!);
    final parts = [
      part('HRV', n.hrv == null ? '–' : '${n.hrv!.round()} ms', m.zHrv, 0.6),
      part('Resting heart rate', n.rhr == null ? '–' : '${n.rhr!.round()} bpm', m.zRestingHr, 0.3, lowerIsBetter: true),
      part('Breathing rate', n.breathing == null ? '–' : '${n.breathing!.toStringAsFixed(1)} /min', zb, 0.1, lowerIsBetter: true, onlyLowers: true),
    ];
    final maxW = parts.map((e) => e.weight).reduce(math.max);
    final series = _morningSeries(t);
    final earlier = _earlierMornings(t);
    final base = baselineOf(t.morningsByDay);

    return ReadingPage(
      // Seeded from an earlier app's nights: an estimate until SAND has its own.
      estimate: m.importedNights > 0,
      children: [
        ReadingHero(
          eyebrow: 'Overnight refill',
          value: Quantity.of('${score.round()}'),
          shared: 'overnight-refill',
          color: c.recovery,
          verdict: Verdict.compare(score, earlier, better: Better.up),
          story: 'Refilled to ${score.round()}${Verdict.usualOf(earlier) == null ? '' : ' (your usual ${Verdict.usualOf(earlier)!.round()})'}: '
              'HRV ${words(m.zHrv)}, resting heart rate ${words(m.zRestingHr, lowerIsBetter: true)}'
              '${zb != null && zb > 0.5 ? ', breathing raised' : ''}.'
              '${m.importedNights > 0 ? ' Your normal still includes ${m.importedNights} ${m.importedNights == 1 ? 'night' : 'nights'} from your earlier app, so this is an estimate until SAND has measured its own.' : ''}',
        ),
        const SizedBox(height: Gap.s32),
        const SandSectionTitle('What moved it', top: 0),
        for (final (i, k) in parts.indexed) DriverRow(driver: k, maxWeight: maxW, first: i == 0),
        Findings([
          extremeIn(t.mornings, what: 'refill'),
          streakOutside(t.mornings, base.normal, noun: 'mornings', low: 'low', high: 'high'),
        ], color: c.recovery),
        const SandSectionTitle('Compared with your normal'),
        if (series.where((p) => p.value != null).length >= 2)
          ChartFrame(
            title: 'Morning levels',
            legend: [LegendItem('Refilled to', c.recovery), if (base.normal != null) LegendItem('Your normal', c.recovery, LegendMark.band)],
            builder: (onReadout) => TrendChart(points: series, color: c.recovery, normal: base.normal, onReadout: onReadout),
          ),
        if (Verdict.compare(score, earlier, better: Better.up).tone == VerdictTone.notable)
          const ActionLine('An easier day suits: lighter training, an earlier night.'),
        DetailLink(
          title: 'Every morning and how it\'s worked out',
          children: () => [
            const SandSectionTitle('Overnight refill: every number', top: 0),
            const SandSectionTitle('How the score is built'),
            DataTableView(
              columns: const [('Input', false), ('Tonight', true), ('z', true), ('Weight', true), ('Adds', true)],
              rows: [
                ['ln RMSSD', n.lnHrv?.toStringAsFixed(2) ?? '–', sd(m.zHrv), '0.6', sd(m.zHrv == null ? null : 0.6 * m.zHrv!)],
                ['Resting HR', n.rhr?.toStringAsFixed(1) ?? '–', sd(m.zRestingHr), '−0.3', sd(m.zRestingHr == null ? null : -0.3 * m.zRestingHr!)],
                ['Breathing', n.breathing?.toStringAsFixed(1) ?? '–', sd(m.zBreathing), '−0.1', sd(zb == null ? null : -0.1 * zb)],
                ['Composite', '', '', '', sd(m.composite)],
              ],
            ),
            const SizedBox(height: Gap.s8),
            KeyValueTable([
              ('Baseline nights', '${m.baselineNights} (of 30)'),
              if (m.importedNights > 0) ('From your earlier app', '${m.importedNights} of ${m.baselineNights}'),
              ('Scale', 'your historical 0–100'),
              ('Composite', '${sd(m.composite)} SD'),
              ('Morning score', score.toStringAsFixed(1)),
              ('Usual (median, 30 mornings)', Verdict.usualOf(earlier)?.toStringAsFixed(1) ?? 'learning'),
            ]),

            const SandSectionTitle('Every morning'),
            DataTableView(
              columns: const [('Morning', false), ('Level', true), ('HRV', true), ('RHR', true), ('Breathing', true)],
              rows: [
                for (var i = t.morningNights.length - 1; i >= 0; i--)
                  [
                    _date(_wakeDay(t.morningNights[i].wake)),
                    i < t.mornings.length && t.mornings[i] != null ? '${t.mornings[i]!.round()}' : 'learning',
                    t.morningNights[i].hrv?.round().toString() ?? '–',
                    t.morningNights[i].rhr?.round().toString() ?? '–',
                    t.morningNights[i].breathing?.toStringAsFixed(1) ?? '–',
                  ],
              ],
              highlight: 0,
            ),
            _reserveMethod
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Load.
// ---------------------------------------------------------------------------

class LoadScreen extends StatelessWidget {
  const LoadScreen({super.key, required this.tank, this.past = false});
  final TankToday tank;

  /// The tank belongs to an earlier day: words say which.
  final bool past;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final t = tank;
    final value = t.loadSoFar;
    final training = t.bouts.where((b) => b.isTraining).fold(0.0, (a, b) => a + b.points);
    final other = t.bouts.where((b) => !b.isTraining).fold(0.0, (a, b) => a + b.points);
    final everyday = math.max(0.0, value - training - other);
    final hrs = [for (final m in t.day.minutes) if (m.$2 != null) m.$2!];
    final big = t.bouts.isEmpty ? null : t.bouts.reduce((a, b) => a.points >= b.points ? a : b);

    final story = '${value.toStringAsFixed(1)} points since ${hhmm(t.wake)}: '
        '${training.toStringAsFixed(1)} from training'
        '${other >= 0.1 ? ', ${other.toStringAsFixed(1)} from commutes or raised heart rate at rest' : ''}'
        ' and ${everyday.toStringAsFixed(1)} from everyday movement. '
        '${big != null ? 'The biggest was the ${big.label.toLowerCase()} at ${hhmm(big.start)} (${big.points.toStringAsFixed(1)}). ' : ''}'
        'For scale: an easy day costs 1–3, a hard training day 10–25.';

    return ReadingPage(
      children: [
        ReadingHero(
          eyebrow: past ? 'Load on ${longDate(t.wake).split(' ').first}' : 'Load today',
          value: Quantity.of(value.toStringAsFixed(1), 'pts'),
          shared: past ? null : 'load-today',
          color: c.strain,
          detail: 'Since ${hhmm(t.wake)}',
          story: story,
        ),
        const SizedBox(height: Gap.s32),
        if (t.day.minutes.length >= 3) ...[
          ChartLabel('Activities', callout: '${t.bouts.where((b) => b.isTraining).length} training, ${t.bouts.where((b) => !b.isTraining).length} other', top: 0),
          TimeStrip(
            from: t.day.minutes.first.$1,
            to: t.day.minutes.last.$1,
            segments: [
              for (final b in t.bouts)
                (
                  b.start.millisecondsSinceEpoch ~/ 1000,
                  b.end.millisecondsSinceEpoch ~/ 1000,
                  b.isTraining ? c.strain : c.strain.withValues(alpha: 0.35),
                ),
            ],
          ),
          const ChartLabel('Heart rate through the day'),
          AreaLine(
            points: [for (final m in t.day.minutes) (m.$1, m.$2)],
            color: c.heart,
            unit: 'bpm',
            mark: AreaMark.highest,
            smoothing: 3,
          ),
          ChartLabel('Load building up', callout: '${value.toStringAsFixed(1)} so far'),
          AreaLine(
            points: [for (final m in t.day.minutes) (m.$1, m.$3)],
            color: c.strain,
            unit: 'pts',
            decimals: 1,
            mark: AreaMark.latest,
            hint: 'Steep stretches are where the day cost most',
          ),
        ],

        const SandSectionTitle('In numbers'),
        StatGrid([
          Stat('Training', Quantity.of(training.toStringAsFixed(1), 'pts'), c.strain, note: '${t.bouts.where((b) => b.isTraining).length} activities'),
          Stat('Everyday + other', Quantity.of((everyday + other).toStringAsFixed(1), 'pts'), c.load, note: 'movement, commutes'),
          Stat('Active minutes', Quantity.of('${t.day.whoMinutes}'), c.strain, note: 'moderate-equivalent, WHO 150–300/wk'),
          Stat('Peak heart rate', hrs.isEmpty ? Quantity.none : Quantity.of('${hrs.reduce(math.max).round()}', 'bpm'), c.heart,
              note: '${hrs.isEmpty ? 0 : (hrs.reduce(math.max) / kHrMaxSeed * 100).round()} % of max $kHrMaxSeed'),
        ]),

        const SandSectionTitle('Heart-rate zones'),
        ZoneBars(
          seconds: t.day.zones,
          names: kZoneNames,
          ranges: [
            for (var i = 0; i < 5; i++)
              '${(t.restingHr + kZoneFloors[i] * (kHrMaxSeed - t.restingHr)).round()}–'
                  '${(i == 4 ? kHrMaxSeed.toDouble() : t.restingHr + kZoneFloors[i + 1] * (kHrMaxSeed - t.restingHr)).round()} bpm',
          ],
          color: c.strain,
        ),

        const SandSectionTitle('Every activity'),
        if (t.bouts.isEmpty)
          Text('Nothing of 10 minutes or more above a brisk walk yet today.', style: SandType.subhead.copyWith(color: c.textSecondary))
        else
          DataTableView(
            columns: const [('Activity', false), ('From', false), ('Min', true), ('Mean HR', true), ('Peak', true), ('Points', true), ('Labelled by', false)],
            rows: [
              for (final b in t.bouts)
                [
                  b.label,
                  hhmm(b.start),
                  '${b.a.minutes}',
                  '${b.a.meanHr.round()}',
                  '${b.a.peakHr}',
                  b.points.toStringAsFixed(1),
                  b.a.labelledByPhone ? 'phone' : 'heart rate',
                ],
            ],
          ),
        const MethodDisclosure(MethodNote(
          summary: 'Heart-rate impulse (Banister): each second weighted by how far heart rate is into your reserve, '
              'rising steeply with intensity, so hard minutes count far more than easy ones; 0.048 points per unit, '
              'fitted on 753 days of your history. Activities: 10+ minutes above 30 % of reserve or moving by the '
              'phone, merged across 6-minute pauses; labelled by the phone where confident. Zones: ACSM bands of '
              'heart-rate reserve.',
          citation: 'Banister 1991; Foster 2001; ACSM 11th ed.; docs/metrics/30, 41',
          confidence: 'Impulse vs WHOOP workout strain R² 0.78 (706 workouts)',
          version: 'load-v1',
        )),
      ],
    );
  }
}
