import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show StressBands, StressDay, StressLevel, kStressWindowSec, stressBands, stressLearned;

import '../data/database.dart';
import '../data/days.dart';
import '../data/findings.dart';
import '../design/analytics.dart';
import '../design/reading_kit.dart';
import '../design/sand_charts.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../design/statistics.dart' show KeyValueTable;
import '../design/trend_chart.dart' show TrendPoint;
import '../today/today_model.dart' show MethodNote;

Color stressColor(SignalColors c, StressLevel l) => switch (l) {
      StressLevel.calm => c.recovery,
      StressLevel.normal => c.textTertiary,
      StressLevel.stressed => c.strain,
      StressLevel.high => c.heart,
    };

const kStressNames = {
  StressLevel.calm: 'Calm',
  StressLevel.normal: 'Normal',
  StressLevel.stressed: 'Stressed',
  StressLevel.high: 'High',
};

/// Back-to-back windows of one level as one run (start, end, level), so a
/// still hour draws as one bar rather than twelve; moving leaves a gap.
List<(int, int, StressLevel)> stressRuns(StressDay day) {
  final out = <(int, int, StressLevel)>[];
  for (final w in day.windows) {
    final end = w.start + kStressWindowSec;
    if (out.isNotEmpty && out.last.$3 == w.level && w.start <= out.last.$2) {
      out[out.length - 1] = (out.last.$1, end, w.level);
    } else {
      out.add((w.start, end, w.level));
    }
  }
  return out;
}

String _min(int m) => m >= 60 ? '${m ~/ 60} h ${(m % 60).toString().padLeft(2, '0')}' : '$m min';

/// [StressScreen] fed with the stored days.
class StressReading extends StatelessWidget {
  const StressReading({super.key, required this.today, required this.wake, required this.now});
  final StressDay today;
  final DateTime wake;
  final DateTime now;

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: AppScope.dbOf(context).watchDays(),
        builder: (context, snap) => StressScreen(
          today: today,
          wake: wake,
          now: now,
          days: [for (final r in snap.data ?? const []) StoredDay(r)],
        ),
      );
}

/// Stress while still and awake, today and over your stored days
/// (docs/metrics/50-stress.md).
class StressScreen extends StatelessWidget {
  const StressScreen({super.key, required this.today, required this.wake, required this.now, this.days = const []});
  final StressDay today;
  final DateTime wake;
  final DateTime now;
  final List<StoredDay> days;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final scored = today.scoredMinutes;
    final todayDate = DateTime(now.year, now.month, now.day);
    final pts = [
      for (final d in days)
        if (d.date != todayDate) TrendPoint(d.date, d.stress.windows.isEmpty ? null : d.stress.stressedMinutes.toDouble()),
      TrendPoint(todayDate, scored == 0 ? null : today.stressedMinutes.toDouble()),
    ];
    return ReadingPage(
      estimate: true,
      children: [
        ReadingHero(
          eyebrow: 'Stress today',
          value: scored == 0 || !stressLearned ? Quantity.none : Quantity.of('${today.stressedMinutes}', 'min stressed'),
          color: c.strain,
          detail: stressLearned
              ? 'Estimate, against your own range'
              : 'Learning your range, ${stressBands.windows} of ${StressBands.minWindows} still windows',
          story: !stressLearned
              ? 'Stress is judged against your own range, not a population one: wrist pulse timing reads lower than '
                  'the ECG the published bands come from. SAND learns your range from 5-minute stretches when you sit '
                  'still, about six hours of them in all; ${_min(scored)} scored today. Until then nothing is called '
                  'calm or stressed.'
              : scored == 0
              ? 'Stress is scored only in 5-minute stretches when you sit still and are not exercising. None yet today.'
              : 'Of ${_min(scored)} scored while still, ${_min(today.minutes(StressLevel.calm))} calm and '
                  '${_min(today.stressedMinutes)} stressed, against your own range. Caffeine, heat, digestion and '
                  'illness raise it as well as pressure.',
        ),
        const SizedBox(height: Gap.s32),
        if (scored > 0)
          ...[
            const ChartLabel('Your day, while still', callout: 'gaps: moving or training', top: 0),
            TimeStrip(
              from: wake.millisecondsSinceEpoch ~/ 1000,
              to: math.max(wake.millisecondsSinceEpoch ~/ 1000 + 3600, now.millisecondsSinceEpoch ~/ 1000),
              segments: [for (final (a, b, l) in stressRuns(today)) (a, b, stressColor(c, l))],
              height: 52,
            ),
            const SizedBox(height: Gap.s12),
            Wrap(spacing: Gap.s16, runSpacing: Gap.s8, children: [
              for (final l in StressLevel.values)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: stressColor(c, l), borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 6),
                  Text(kStressNames[l]!, style: SandType.footnote.copyWith(color: c.textSecondary)),
                ]),
            ]),
          ],
        if (scored > 0 && stressLearned)
          Findings([
            tenseStretch([for (final (a, b, l) in stressRuns(today)) if (l == StressLevel.stressed || l == StressLevel.high) (a, b)],
                from: wake.millisecondsSinceEpoch ~/ 1000, to: now.millisecondsSinceEpoch ~/ 1000),
            stressRank(today.stressedMinutes.toDouble(), [for (final p in pts.sublist(0, pts.length - 1)) if (p.value != null) p.value!]),
          ], color: c.strain),
        if (stressLearned && pts.where((p) => p.value != null).length >= 2) ...[
          const SandSectionTitle('Compared with the last 14 days'),
          DayColumns(
            days: [for (final p in pts.length > 14 ? pts.sublist(pts.length - 14) : pts) (p.day, p.value)],
            color: c.strain,
            format: (v) => '${v.round()} min',
          ),
        ],
        DetailLink(
          title: 'Every minute and how it\'s measured',
          estimate: true,
          children: () => [
            const SandSectionTitle('Stress: every number', top: 0),
            KeyValueTable([
              for (final l in StressLevel.values) (kStressNames[l]!, _min(today.minutes(l))),
              ('Scored while still', _min(scored)),
              if (today.medianSi != null) ('Median Baevsky index', today.medianSi!.round().toString()),
            ]),
            const MethodDisclosure(MethodNote(
              summary: 'Each 5-minute window of waking time is scored only when the wrist is still for 80 % of it, outside '
                  'activities, and heart rate is under 30 % of reserve, because movement makes wrist heart-rate variability '
                  'unreadable. The score is the Baevsky Stress Index of the beat intervals: narrow, regular beats mean '
                  'sympathetic tension. Bands: Baevsky\'s (under 50 calm, 50 to 150 normal, 150 to 500 stressed, over 500 high) '
                  'until two weeks of your own still windows exist, then your own: median ± 1 and + 2 robust standard '
                  'deviations on the log scale.',
              citation: 'Baevsky & Chernikova 2017; Firstbeat stillness rule; docs/metrics/50-stress.md',
              confidence: 'An estimate. The WHOOP 4.0 has no beat timestamps, which limits precision',
              version: 'stress-v2',
            )),
          ],
        ),
      ],
    );
  }
}
