import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart';

import '../data/clock.dart';
import '../data/database.dart';
import '../data/days.dart' show StoredDay;
import '../data/eating.dart';
import '../data/history.dart' show dateOnly;
import '../data/profile.dart';
import '../data/today_data.dart';
import '../design/components.dart';
import '../design/sand_days.dart';
import '../design/sand_icons.dart';
import '../design/sand_parts.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import 'profile_screen.dart';
import 'day_marks.dart';
import 'tab_common.dart';
import 'strap_entry.dart' show strapSync;

/// Nutrition: energy out from the strap, and what to eat for your goal
/// (docs/metrics/60-nutrition-targets.md). Food logging and supplements are
/// next (docs/design/app-structure.md).
class NutritionTab extends StatefulWidget {
  const NutritionTab({super.key});

  @override
  State<NutritionTab> createState() => _NutritionTabState();
}

class _NutritionTabState extends State<NutritionTab> {
  static const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _short = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  Map<DateTime, StoredDay> _stored = const {};
  bool _loaded = false;

  /// The past day shown; null is today.
  DateTime? _picked;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    AppScope.dbOf(context).allDays().then((rows) {
      if (!mounted) return;
      final all = [for (final r in rows) StoredDay(r)];
      setState(() => _stored = {for (final d in all) dateOnly(d.date): d});
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final d = TodayScope.of(context);
    final t = d.tank;
    return ValueListenableBuilder<ProfileData>(
      valueListenable: profile,
      builder: (context, p, _) {
        final now = appNow();
        final today = dateOnly(now);
        final body = p.toBody(now);
        final shown = _picked ?? today;
        final past = _picked != null;
        final energy = t?.day.energy;
        final stored = past ? _stored[shown] : null;

        // Today: burned so far plus resting burn to midnight. A past day: what it burned.
        final double? burned = past ? stored?.kcal : energy?.totalKcal;
        // A stored day can hold partial strap data, so its burn never counts below resting burn.
        final double? dayBurn = past
            ? (stored?.kcal == null || body == null ? null : math.max(stored!.kcal!, bmrKcalPerDay(body)))
            : dayTargets(p, t, now)?.dayBurn;
        final targets = dayBurn == null || body == null
            ? null
            : macroTargets(expenditureKcal: dayBurn, weightKg: body.weightKg, goal: p.goal);

        final days = _stored.keys.toList()..sort();
        if (days.isEmpty || days.last != today) days.add(today);
        final dateLine = '${_weekdays[shown.weekday - 1]} ${shown.day}';
        final dark = c.brightness == Brightness.dark;

        return SandPage(
          title: '',
          onRefresh: strapSync,
          tone: Tone.nutrition,
          header: PullSyncHeader(builder: (sync) => PeriodHeader(
 syncLine: sync,
            title: past ? 'Eating on ${_short[shown.weekday - 1]} ${shown.day}' : 'Eating today',
            line: past ? '$dateLine · what that day burned' : '$dateLine · target follows what you burn',
            latestLabel: past ? 'Today' : null,
            onLatest: () => setState(() => _picked = null),
            dropDown: DayMarksBuilder(
              since: days.first,
              builder: (context, marks) => DaySwitcher(
                inCard: true,
                selected: shown,
                days: days,
                today: now,
                tone: Tone.nutrition,
                marks: marks,
                onSelect: (x) => setState(() => _picked = x == today ? null : x),
              ),
            ),
          )),
          children: [
            if (body == null) ...[
              const VerdictBlock(sentence: 'Targets need your body.'),
              const SizedBox(height: Gap.s24),
              SandCard(
                onTap: () => openPage(context, const ProfileScreen()),
                child: Row(children: [
                  SandIconDot(SandIcons.you, color: c.recovery),
                  const SizedBox(width: Gap.s12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Add your body', style: SandType.body.copyWith(color: c.text)),
                      Text('Height, weight, birth year and sex set your resting burn.',
                          style: SandType.footnote.copyWith(color: c.textSecondary)),
                    ]),
                  ),
                  SandIcon(SandIcons.forward, size: 18, color: c.textTertiary),
                ]),
              ),
            ] else if (targets == null || burned == null || dayBurn == null)
              VerdictBlock(sentence: past ? 'No energy was stored for this day.' : 'Targets appear soon.')
            else ...[
              VerdictBlock(
                sentence: 'Eat about ${thousands(targets.kcal.round())} ${past ? 'that day' : 'today'}. '
                    'Protein first: ${targets.proteinG.round()} g.',
                value: thousands(targets.kcal.round()),
                valueColor: Color.lerp(c.text, c.recovery, dark ? 0.4 : 0.6),
                label: 'kcal to eat',
                word: p.goal.title,
                below: _BurnBar(burned: burned, expected: past ? burned : dayBurn, past: past),
              ),
              const SizedBox(height: Gap.s32),
              _MacroBars(targets: targets),
            ],
            const SandSectionTitle('Your goal'),
            Segmented(
              expand: true,
              options: [for (final g in NutritionGoal.values) g.title],
              index: p.goal.index,
              onChanged: (i) => saveProfile(p.copyWith(goal: NutritionGoal.values[i])),
            ),
            if (t != null && body != null && !past) ...[
              const SandSectionTitle('Energy out'),
              SandGroup(children: [
                if (energy != null)
                  SandRow(title: 'Burned so far', value: '${thousands(energy.totalKcal.round())} kcal', valueNote: 'measured by the strap'),
                SandRow(
                  title: 'Resting burn',
                  value: '${thousands(bmrKcalPerDay(body).round())} kcal',
                  valueNote: 'a day, Mifflin–St Jeor',
                ),
              ]),
            ],
            const SizedBox(height: Gap.s48),
            Text(
              'Calories: what you burn today, measured so far plus resting burn to midnight. Lose fat takes 0.5 % of '
              'your weight a week (Helms 2014); build muscle adds 10 % (Iraki 2019). Protein: 1.6 g per kg '
              '(Morton 2018), 2.2 g per kg while losing fat (Helms 2014). Fat: a quarter of calories, at least '
              '0.6 g per kg. Carbs: the rest.',
              style: SandType.footnote.copyWith(color: c.textTertiary),
            ),
          ],
        );
      },
    );
  }
}

/// Burned so far against the day's expected burn.
class _BurnBar extends StatelessWidget {
  const _BurnBar({required this.burned, required this.expected, required this.past});
  final double burned, expected;
  final bool past;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Track(fraction: expected <= 0 ? 0 : burned / expected, color: c.recovery, height: 10),
      const SizedBox(height: Gap.s8),
      Text(
        past
            ? '${thousands(burned.round())} kcal burned'
            : '${thousands(burned.round())} kcal burned so far of about ${thousands(expected.round())}',
        style: SandType.footnote.copyWith(color: c.textSecondary),
      ),
    ]);
  }
}

class _Track extends StatelessWidget {
  const _Track({required this.fraction, required this.color, required this.height});
  final double fraction, height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: Stack(children: [
          Positioned.fill(child: ColoredBox(color: c.text.withValues(alpha: 0.08))),
          FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: fraction.clamp(0.0, 1.0), heightFactor: 1, child: ColoredBox(color: color)),
        ]),
      ),
    );
  }
}

/// Protein, carbs and fat as three bars (each one's share of the day's calories) with their grams.
class _MacroBars extends StatelessWidget {
  const _MacroBars({required this.targets});
  final MacroTargets targets;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final total = targets.proteinG * 4 + targets.fatG * 9 + targets.carbG * 4;
    Widget row(String name, double grams, double kcal, Color color) => Padding(
          padding: const EdgeInsets.only(bottom: Gap.s16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(name, style: SandType.subhead.copyWith(color: c.text))),
              Text('${grams.round()} g', style: SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500)),
            ]),
            const SizedBox(height: Gap.s8),
            _Track(fraction: total <= 0 ? 0 : kcal / total, color: color, height: 8),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      row('Protein', targets.proteinG, targets.proteinG * 4, c.heart),
      row('Carbs', targets.carbG, targets.carbG * 4, c.sleep),
      row('Fat', targets.fatG, targets.fatG * 9, c.sand),
    ]);
  }
}
