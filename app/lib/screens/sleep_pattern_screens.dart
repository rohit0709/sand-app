import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show kMinFreeNights;

import '../data/findings.dart';
import '../data/nightly.dart';
import '../data/tank.dart';
import '../data/tonight.dart';
import '../design/analytics.dart';
import '../design/charts.dart' show hhmm;
import '../design/components.dart';
import '../design/reading_kit.dart';
import '../design/sand_dashboard.dart' show TonightLine;
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../design/statistics.dart';
import '../design/sleep_windows_chart.dart';
import '../today/today_model.dart' show MethodNote;
import 'gap_cards.dart' show usingDefaultNeed;

String _hm(double seconds) => hoursMinutesLong(seconds / 60);

/// Sleep need: your usual need, the debt of the last 7 nights, and tonight's
/// need with the time to be asleep by (docs/metrics/21-sleep-details.md §3).
class SleepNeedScreen extends StatelessWidget {
  const SleepNeedScreen({super.key, required this.picture, this.tank});
  final SleepPicture picture;

  /// Today's tank, for the Load extra, naps and tomorrow; null on a past day.
  final TankToday? tank;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final need = picture.need;
    final plan = TonightPlan.of(picture, tank: tank);
    final wake = plan.wake;
    final inBedBy = plan.inBedBy;
    final base = need.baselineNeedSeconds;
    final last7 = picture.recent.length > 7 ? picture.recent.sublist(picture.recent.length - 7) : picture.recent;
    return ReadingPage(
      estimate: true,
      children: [
        ReadingHero(
          eyebrow: 'Tonight',
          value: inBedBy == null || plan.late ? Quantity.none : Quantity.of(hhmm(inBedBy)),
          color: c.sleep,
          story: inBedBy == null
              ? 'Tonight appears after your first night.'
              : plan.late
              ? 'Sleep as soon as you can: ${hoursMinutesLong(plan.need / 60)} of sleep before your usual ${hhmm(wake!)} wake.'
              : 'In bed by ${hhmm(inBedBy)} for ${hoursMinutesLong(plan.need / 60)} of sleep before your usual ${hhmm(wake!)} wake.'
                  '${plan.learned ? '' : ' $usingDefaultNeed: it takes $kMinFreeNights free nights (weekends), ${need.fromFreeNights} so far. 8 h is the middle of the 7–9 h adults need.'}',
        ),
        if (inBedBy != null) ...[
          const SizedBox(height: Gap.s32),
          const ChartLabel('Your evening', top: 0),
          TonightLine(windDown: plan.windDown!, inBed: inBedBy, asleep: plan.asleepBy!, wake: wake!),
          const SizedBox(height: Gap.s8),
          Text(
            'In bed ${(plan.fallAsleep / 60).round()} min before sleep, your usual time to fall asleep'
            '${(1 - plan.efficiency) >= 0.01 ? ', with room for the ${((1 - plan.efficiency) * 100).round()} % of the night you usually spend awake' : ''}.',
            style: SandType.footnote.copyWith(color: c.textTertiary),
          ),
        ],
        if (inBedBy != null)
          Findings([
            needWhy(
              usualSeconds: plan.usualNeed,
              repay: plan.repay,
              training: plan.training,
              napCredit: plan.napCredit,
              learned: plan.learned,
            ),
            debtBehind(
              debtSeconds: plan.debt,
              asleepSeconds: [for (final n in picture.recent) n.asleep.toDouble()],
              usualSeconds: plan.usualNeed,
            ),
          ], color: c.sleep),
        if (inBedBy != null && plan.tomorrow != null)
          ActionLine('In bed by ${hhmm(inBedBy)}, tomorrow should start near ${plan.tomorrow!.round()} Reserve.'),
        DetailLink(
          title: 'Every night and how it\'s worked out',
          children: () => [
            const SandSectionTitle('Sleep need: every night', top: 0),
            if (base != null) ...[
              const SandSectionTitle('The last 7 nights'),
              DataTableView(
                columns: const [('Night to', false), ('Asleep', true), ('Against need', true)],
                rows: [
                  for (final n in last7.reversed)
                    [
                      () {
                        final d = DateTime.fromMillisecondsSinceEpoch(n.wake * 1000);
                        const w = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                        return '${w[d.weekday - 1]} ${d.day}/${d.month}${n.free ? ', free' : ''}';
                      }(),
                      _hm(n.asleep.toDouble()),
                      () {
                        final diff = n.asleep - base;
                        return '${diff >= 0 ? '+' : '−'}${_hm(diff.abs())}';
                      }(),
                    ],
                ],
                highlight: 0,
              ),
              const SizedBox(height: Gap.s8),
              KeyValueTable([
                ('Usual need', _hm(base)),
                ('Learned from', '${need.fromFreeNights} free nights'),
                ('Debt, net of the last 7 nights', _hm(need.debtSeconds!)),
              ]),
            ],
            const MethodDisclosure(MethodNote(
              summary: 'Your need is the 75th percentile of time asleep on free nights (no alarm; weekends for now). Debt '
                  'is the net shortfall over the last 7 nights, since restriction accumulates; tonight adds back a seventh '
                  'of it, so it is repaid over about a week.',
              citation: 'Van Dongen et al. 2003; docs/metrics/21-sleep-details.md',
              confidence: 'An estimate; improves as free nights accumulate',
              version: kNightAlgorithm,
            )),
          ],
        ),
      ],
    );
  }
}

/// Consistency: how regular your sleep timing is.
class ConsistencyScreen extends StatelessWidget {
  const ConsistencyScreen({super.key, required this.picture});
  final SleepPicture picture;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final reg = picture.regularity;
    final sri = reg.sri;
    final windows = [for (final n in picture.recent) (afterNoon(n.onset), afterNoon(n.wake))];
    final loose = looseEnd(windows, onsetSdMin: reg.onsetSdMin, wakeSdMin: reg.wakeSdMin);
    return ReadingPage(
      children: [
        ReadingHero(
          eyebrow: 'Sleep consistency',
          value: sri == null ? Quantity.none : Quantity.of('${sri.round()}', 'SRI'),
          color: c.sleep,
          story: sri == null
              ? 'The Sleep Regularity Index needs 7 nights in a row. Meanwhile: bedtime varies by '
                  '${reg.onsetSdMin == null ? '–' : '± ${reg.onsetSdMin!.round()} min'}, waking by '
                  '${reg.wakeSdMin == null ? '–' : '± ${reg.wakeSdMin!.round()} min'}.'
              : 'The chance you are in the same state, asleep or awake, at the same time on consecutive days: 100 is '
                  'perfectly regular. Regular sleepers in large cohorts score around 80; below 70 has been linked to '
                  'worse health outcomes.',
        ),
        const SizedBox(height: Gap.s32),
        if (picture.recent.length >= 2)
          ChartFrame(
            title: 'When you sleep',
            hint: 'One bar per night; dashed lines are your usual times',
            builder: (_) => SleepWindowsChart(nights: picture.recent),
          ),
        Findings([loose, bedtimeDrift(windows)], color: c.sleep),
        if (loose != null && loose.text.startsWith('Bedtime'))
          ActionLine('A bedtime within 30 min of ${_clock(median([for (final w in windows) w.$1])!.round())} is the biggest gain.'),
        DetailLink(
          children: () => [
            const SandSectionTitle('Consistency: every number', top: 0),
            KeyValueTable([
              ('Sleep Regularity Index', sri == null ? 'needs 7 nights in a row' : sri.round().toString()),
              ('Bedtime spread (SD)', reg.onsetSdMin == null ? '–' : '± ${reg.onsetSdMin!.round()} min'),
              ('Wake time spread (SD)', reg.wakeSdMin == null ? '–' : '± ${reg.wakeSdMin!.round()} min'),
              ('Nights', '${reg.nights}'),
            ]),
            const MethodDisclosure(MethodNote(
              summary: 'Sleep Regularity Index over the last 7 days, minute by minute, from the detected sleep and wake '
                  'bouts; spreads are standard deviations of bedtime and wake time.',
              citation: 'Phillips et al. 2017; Windred et al. 2024; docs/metrics/21-sleep-details.md',
              confidence: 'Measured from your strap',
              version: kNightAlgorithm,
            )),
          ],
        ),
      ],
    );
  }
}

/// Minutes after noon as HH:MM.
String _clock(int afterNoon) {
  final m = (afterNoon + 12 * 60) % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}
