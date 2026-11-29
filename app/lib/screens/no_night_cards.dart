import 'package:flutter/material.dart';
import '../data/findings.dart' show hm;
import '../data/tank.dart';
import '../design/analytics.dart';
import '../design/charts.dart' show hhmm;
import '../design/components.dart' show SectionLabel;
import '../design/sand_gaps.dart' show gapTime;
import '../design/sand_ui.dart';
import '../design/signal.dart';
import 'tab_common.dart' show openPage;
import 'training/training_section.dart' show sessionPage;

/// "So far today" with no night (design spec data-gaps §3.2): Load from what
/// was measured, never 0; steps always; the rest only when something was.
class SoFarNoNightCard extends StatelessWidget {
  const SoFarNoNightCard({super.key, required this.day, required this.now, required this.flat});
  final DayToday day;
  final DateTime now;

  /// The strap ran flat: "Not measured today: strap flat", else "yet".
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final load = day.loadSoFar;
    final steps = day.day.steps;
    final energy = day.measured ? day.day.energy : null;
    final lines = <String>[
      if (load == null) flat ? 'Not measured today: strap flat' : 'Not measured yet today'
      else '${day.loadIsFloor ? 'At least ' : ''}${load.toStringAsFixed(0)} pts so far',
      if (steps != null) '${_thousands(steps)} steps',
      if (day.measured && day.day.whoMinutes > 0) 'Active ${hm(day.day.whoMinutes * 60)}',
      if (energy != null) '${_thousands(energy.totalKcal.round())} kcal burned',
    ];
    final left = day.notCounted;
    return SandCard(
      onTap: () => openPage(context, NoNightReading(day: day, now: now)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('So far today', style: SandType.headline.copyWith(color: c.text)),
          const SizedBox(height: Gap.s4),
          for (final l in lines) Text(l, style: SandType.subhead.copyWith(color: c.textSecondary)),
          if (load != null && left.isNotEmpty) ...[
            const SizedBox(height: Gap.s4),
            Text(
              'Not counted: ${[for (final n in left.take(2)) '${gapTime(n.start, now: now)} to ${hhmm(n.end)}'].join(', ')}${left.length > 2 ? ' and ${left.length - 2} more' : ''}',
              style: SandType.footnote.copyWith(color: c.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}

/// The Activity card with no night: what you logged, then what SAND found.
class ActivityNoNightCard extends StatelessWidget {
  const ActivityNoNightCard({super.key, required this.day});
  final DayToday day;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final found = [for (final b in day.bouts) if (b.session == null) b];
    if (day.sessions.isEmpty && found.isEmpty) return const SizedBox.shrink();
    Widget row(String title, String detail, {VoidCallback? onTap}) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.s4),
            child: Row(
              children: [
                Expanded(child: Text(title, style: SandType.body.copyWith(color: c.text))),
                Text(detail, style: SandType.subhead.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
        );
    return SandCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Activity', style: SandType.headline.copyWith(color: c.text)),
          const SizedBox(height: Gap.s4),
          for (final s in day.sessions)
            row(
              s.session.title,
              s.load == null ? 'cost not measured' : '${s.partial ? 'at least ' : ''}${s.load!.toStringAsFixed(1)} pts',
              onTap: () => openPage(context, sessionPage(s.session)),
            ),
          for (final b in found) row(b.label, '${hhmm(b.start)} · ${b.points.toStringAsFixed(1)} pts'),
        ],
      ),
    );
  }
}

/// How sure the no-night Load is.
class NoNightReading extends StatelessWidget {
  const NoNightReading({super.key, required this.day, required this.now});
  final DayToday day;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final load = day.loadSoFar;
    return ReadingPage(
      estimate: true,
      children: [
        ReadingHero(
          eyebrow: 'LOAD SO FAR',
          value: load == null ? Quantity.of('Not measured') : Quantity.of(load.toStringAsFixed(0), 'pts'),
          color: context.signal.strain,
          detail: load == null ? null : (day.loadIsFloor ? 'At least this much: part of today has no data' : null),
        ),
        const SectionLabel('How sure'),
        MethodDisclosure(DayToday.method),
      ],
    );
  }
}

String _thousands(int n) => n < 1000 ? '$n' : '${n ~/ 1000},${(n % 1000).toString().padLeft(3, '0')}';
