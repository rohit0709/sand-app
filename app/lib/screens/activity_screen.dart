import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show kZoneFloors;

import '../data/tank.dart';
import '../design/charts.dart' show hhmm;
import '../design/components.dart' show SignalPage, BackLink, MeasuredTag;
import '../design/sand_charts.dart';
import '../design/sand_icons.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import 'activity_sheet.dart';
import 'tab_common.dart' show openPage;
import 'training/training_section.dart' show sessionPage;

/// A detected activity in full (docs/backlog.md #11): what it was, heart
/// rate through it, time in zones, the numbers that matter, and why SAND
/// thinks it was what it says. "What was this?" relabels it.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, required this.bout, required this.tank});
  final LoadBout bout;
  final TankToday tank;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final b = bout;
    final a = b.start.millisecondsSinceEpoch ~/ 1000, z = b.end.millisecondsSinceEpoch ~/ 1000;
    final minutes = ((z - a) / 60).round();
    // Heart rate by minute, from a few minutes before to a few after.
    final around = [
      for (final m in tank.day.minutes)
        if (m.$1 >= a - 300 && m.$1 <= z + 300) (m.$1, m.$2),
    ];
    final inside = [for (final m in around) if (m.$1 >= a && m.$1 < z && m.$2 != null) m.$2!];
    final mean = inside.isEmpty ? null : inside.reduce((x, y) => x + y) / inside.length;
    final peak = inside.isEmpty ? null : inside.reduce(math.max);
    final zones = List<int>.filled(5, 0);
    for (final hr in inside) {
      final x = (hr - tank.restingHr) / math.max(1, tank.hrMax - tank.restingHr);
      var zi = 0;
      for (var i = kZoneFloors.length - 1; i >= 0; i--) {
        if (x >= kZoneFloors[i]) {
          zi = i;
          break;
        }
      }
      zones[zi]++;
    }
    final guess = b.activity;
    final label = b.session == null && b.needsAnswer ? 'Was this ${guess?.title ?? 'exercise'}?' : b.label;
    final where = b.features?.placeName;
    return SignalPage(
      leading: const BackLink(),
      trailing: const MeasuredTag(),
      children: [
        SandHero(
          lead: label.endsWith('?') ? label : '$label.',
          rest: '${hhmm(b.start)} to ${hhmm(b.end)}${where == null ? '' : ', $where'}.',
          value: '$minutes',
          valueColor: b.isTraining ? Color.lerp(c.text, c.strain, 0.45) : c.text,
          label: 'minutes',
          context: 'Load ${b.points.toStringAsFixed(1)}, ${b.isTraining ? 'counts as training' : 'adds to Load only'}',
        ),
        const SizedBox(height: Gap.s32),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: _Stat('Average', mean == null ? '—' : '${mean.round()}', 'bpm')),
            const SizedBox(width: Gap.s8),
            Expanded(child: _Stat('Peak', peak == null ? '—' : '${peak.round()}', 'bpm')),
            const SizedBox(width: Gap.s8),
            Expanded(
              child: _Stat('Recovery', b.hrr == null ? '—' : '−${b.hrr!.round()}', 'bpm in 1 min',
                  note: b.hrr == null ? 'needs a clear stop' : null),
            ),
          ]),
        ),
        if (b.hrCeiling != null) ...[
          const SizedBox(height: Gap.s8),
          Row(children: [
            Expanded(child: _Stat('Highest held', '${b.hrCeiling}', 'bpm for 5 min')),
            const SizedBox(width: Gap.s8),
            const Expanded(child: SizedBox()),
            const SizedBox(width: Gap.s8),
            const Expanded(child: SizedBox()),
          ]),
        ],
        if (around.where((m) => m.$2 != null).length >= 3) ...[
          const ChartLabel('Heart rate'),
          AreaLine(
            points: around,
            color: c.heart,
            unit: 'bpm',
            mark: AreaMark.highest,
            height: 170,
          ),
        ],
        if (inside.isNotEmpty) ...[
          ChartLabel('Time in zones', callout: '${(zones[2] + zones[3] + zones[4])} min moderate or harder'),
          ZoneMinutes(minutes: zones, rest: tank.restingHr, max: tank.hrMax),
        ],
        const SandSectionTitle('Why SAND thinks so'),
        SandGroup(children: [
          for (final e in b.recognition?.evidence ?? const <String>[])
            SandRow(title: '${e[0].toUpperCase()}${e.substring(1)}'),
          if (b.features?.stepsPerMin != null)
            SandRow(title: 'Steps', value: '${b.features!.stepsPerMin!.round()} a minute'),
          if ((b.recognition?.evidence ?? const []).isEmpty && b.features?.stepsPerMin == null)
            const SandRow(title: 'Heart rate raised above your daytime resting'),
        ]),
        const SizedBox(height: Gap.s32),
        SandButton(
          b.confirmed == null ? 'What was this?' : 'Change what it was',
          icon: SandIcons.edit,
          color: c.strain,
          kind: SandButtonKind.tinted,
          onTap: () => showActivitySheet(context, b),
        ),
        if (b.session != null) ...[
          const SizedBox(height: Gap.s12),
          SandButton(
            'Open the session',
            icon: SandIcons.next,
            color: c.strain,
            kind: SandButtonKind.text,
            onTap: () => openPage(context, sessionPage(b.session!)),
          ),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.unit, {this.note});
  final String label;
  final String value;
  final String unit;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandCard(
      padding: Gap.s12,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: SandType.footnote.copyWith(color: c.textSecondary)),
        const SizedBox(height: Gap.s4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: SandType.title.copyWith(color: c.text)),
        ),
        Text(note ?? unit, maxLines: 2, style: SandType.footnote.copyWith(color: c.textTertiary)),
      ]),
    );
  }
}
