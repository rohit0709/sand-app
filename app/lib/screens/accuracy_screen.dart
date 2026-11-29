import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show ActivityLabel, Stage, kForecastHalfWidth50;
import 'package:store/store.dart';

import '../data/database.dart';
import '../data/days.dart';
import '../data/nightly.dart';
import '../design/analytics.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../design/statistics.dart';
import '../today/today_model.dart' show MethodNote;

/// How accurate SAND is: each estimate checked against what actually
/// happened, as your answers and days accumulate. Nothing here is assumed.
class AccuracyScreen extends StatefulWidget {
  const AccuracyScreen({super.key});

  @override
  State<AccuracyScreen> createState() => _AccuracyScreenState();
}

class _AccuracyScreenState extends State<AccuracyScreen> {
  List<ActivityLabelRow>? _labels;
  List<StoredDay> _days = const [];
  List<StoredNight> _nights = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final db = AppScope.dbOf(context);
    final labels = await db.allActivityLabels();
    final days = [for (final r in await db.allDays()) StoredDay(r)];
    final nights = [for (final r in await db.nightsSince(0)) StoredNight(r)];
    if (!mounted) return;
    setState(() {
      _labels = labels;
      _days = days;
      _nights = nights;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final labels = _labels;
    return ReadingPage(
      children: [
        ReadingHero(
          eyebrow: 'How accurate SAND is',
          value: Quantity.of('${labels?.length ?? 0}', 'answers'),
          color: c.sand,
          story: 'Every estimate here is checked against what actually happened: your answers about activities, the next '
              'morning against the forecast, and your nights against your history. It fills in as you use SAND.',
        ),
        if (labels != null) ..._activities(c, labels),
        ..._forecast(c),
        ..._stages(c),
        const SandSectionTitle('Not checked yet'),
        Text(
          'Calories: checked once food and weight are logged for 2–3 weeks, from the change in weight against what you '
          'ate. Stress: against your own notes once the journal exists.',
          style: SandType.body.copyWith(color: c.textSecondary),
        ),
        const MethodDisclosure(MethodNote(
          summary: 'Activity: each answer is compared with what SAND had guessed at the time. Forecast: each day\'s '
              'prediction for the next morning, stored before that morning existed. Stages: your stage shares against '
              'the range your WHOOP history put them in.',
          citation: 'docs/metrics/22, 30, 42',
          confidence: 'Grows with your data',
          version: kDayAlgorithm,
        )),
      ],
    );
  }

  List<Widget> _activities(SignalColors c, List<ActivityLabelRow> rows) {
    final judged = [for (final r in rows) if (r.guessed != null) r];
    if (judged.isEmpty) {
      return [
        const SandSectionTitle('Recognising activities'),
        Text('No answers yet. Tap an activity on the timeline and say what it was.',
            style: SandType.body.copyWith(color: c.textSecondary)),
      ];
    }
    final right = judged.where((r) => r.guessed == r.label).length;
    final sure = [for (final r in judged) if ((r.guessedConfidence ?? 0) >= 0.8) r];
    final sureWrong = sure.where((r) => r.guessed != r.label).length;
    final perLabel = <String, (int, int)>{};
    for (final r in judged) {
      final (n, ok) = perLabel[r.label] ?? (0, 0);
      perLabel[r.label] = (n + 1, ok + (r.guessed == r.label ? 1 : 0));
    }
    String title(String n) => ActivityLabel.byName(n)?.title ?? n;
    return [
      const SandSectionTitle('Recognising activities'),
      StatGrid([
        Stat('Guessed right', Quantity.of('${(right / judged.length * 100).round()}', '%'), c.recovery,
            note: '$right of ${judged.length} answers'),
        Stat('Sure, and wrong', Quantity.of('${sure.isEmpty ? 0 : (sureWrong / sure.length * 100).round()}', '%'),
            sureWrong == 0 ? c.recovery : c.heart,
            note: '$sureWrong of ${sure.length} labelled silently; target under 5 %'),
      ]),
      const SizedBox(height: Gap.s8),
      DataTableView(
        columns: const [('You said', false), ('Answers', true), ('Guessed right', true)],
        rows: [
          for (final e in perLabel.entries)
            [title(e.key), '${e.value.$1}', '${(e.value.$2 / e.value.$1 * 100).round()} %'],
        ],
      ),
    ];
  }

  List<Widget> _forecast(SignalColors c) {
    // Pair each day's forecast with the next stored morning.
    final pairs = <(double, double, double, double)>[]; // expected, low, high, actual
    for (var i = 0; i + 1 < _days.length; i++) {
      final f = _days[i].forecast;
      final next = _days[i + 1].morning;
      if (f == null || next == null) continue;
      if (_days[i + 1].date.difference(_days[i].date).inDays != 1) continue;
      pairs.add((f.expected, f.low, f.high, next));
    }
    if (pairs.isEmpty) {
      return [
        const SandSectionTitle('Tomorrow\'s forecast'),
        Text('Checked from the second day with a forecast and a following morning.',
            style: SandType.body.copyWith(color: c.textSecondary)),
      ];
    }
    final errs = [for (final p in pairs) (p.$4 - p.$1).abs()];
    final mae = errs.reduce((a, b) => a + b) / errs.length;
    final inRange = pairs.where((p) => p.$4 >= p.$1 - kForecastHalfWidth50 && p.$4 <= p.$1 + kForecastHalfWidth50).length;
    return [
      const SandSectionTitle('Tomorrow\'s forecast'),
      StatGrid([
        Stat('Average miss', Quantity.of(mae.toStringAsFixed(1), 'points'), mae <= 17.5 ? c.recovery : c.load,
            note: 'on your WHOOP history: 17.5 points'),
        Stat('Inside the likely range', Quantity.of('${(inRange / pairs.length * 100).round()}', '%'), c.sand,
            note: '$inRange of ${pairs.length} mornings; should be about 50 %'),
      ]),
    ];
  }

  List<Widget> _stages(SignalColors c) {
    final staged = [for (final n in _nights) if (n.stages != null) n.stages!];
    if (staged.isEmpty) return const [];
    double mean(Stage s) => staged.map((x) => x.shareOfSleep(s)).reduce((a, b) => a + b) / staged.length * 100;
    final deep = mean(Stage.deep), rem = mean(Stage.rem), light = mean(Stage.light);
    String verdict(double v, double lo, double hi) => v < lo ? 'below' : v > hi ? 'above' : 'inside';
    return [
      const SandSectionTitle('Sleep stages'),
      DataTableView(
        columns: const [('Stage', false), ('SAND, mean', true), ('Your WHOOP years', true), ('', false)],
        rows: [
          ['Deep', '${deep.round()} %', '16.5–25.6 %', verdict(deep, 16.5, 25.6)],
          ['REM', '${rem.round()} %', '23.4–33.0 %', verdict(rem, 23.4, 33.0)],
          ['Light', '${light.round()} %', '43.2–56.2 %', verdict(light, 43.2, 56.2)],
        ],
      ),
      const SizedBox(height: Gap.s8),
      Text(
        'Over ${staged.length} ${staged.length == 1 ? 'night' : 'nights'}. The WHOOP range is the middle half of 804 '
        'nights of your history. It shows whether the shares are plausible for you, not whether each 30 seconds is '
        'right. The benchmark against sleep-lab recordings is in docs/metrics/22.',
        style: SandType.footnote.copyWith(color: c.textSecondary),
      ),
    ];
  }
}
