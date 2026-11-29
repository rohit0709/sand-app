// The gap parts on made-up data, one page: how each looks in both themes.
// Used by the parts' tests and for checking on the Simulator; no screen
// opens it.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show SleepStages, Stage;

import 'sand_charts.dart';
import 'sand_dashboard.dart';
import 'sand_day.dart';
import 'sand_days.dart';
import 'sand_gaps.dart';
import 'sand_parts.dart';
import 'sand_ui.dart';
import 'signal.dart';

/// Every gap part, with the strap flat from 08:24 Monday 26 Oct (the
/// owner's real week, with made-up numbers).
class GapPartsGallery extends StatelessWidget {
  const GapPartsGallery({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    Widget title(String s) => Padding(
          padding: const EdgeInsets.only(top: Gap.s32, bottom: Gap.s12),
          child: Text(s, style: SandType.headline.copyWith(color: c.text)),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.margin, Gap.s64, Gap.margin, Gap.s64),
      children: [
        Text('Gap parts', style: SandType.largeTitle.copyWith(color: c.text)),
        title('BackCard'),
        const BackCard.downloading(),
        const SizedBox(height: Gap.s12),
        const BackCard.downloading(progress: 0.4),
        const SizedBox(height: Gap.s12),
        BackCard.done(
          body: 'It was flat from 08:24 Monday to 14:10 today, so those 5 days have no data. Your normals leave them out.',
          onSeeGap: () {},
        ),
        title('LastSeen'),
        const SandCard(
          child: LastSeen(
            when: '08:24 Monday',
            state: 'At 3 %, on your wrist, not charging.',
            advice: 'Probably flat. Put the battery pack on; it reconnects by itself.',
            urgent: true,
          ),
        ),
        const SizedBox(height: Gap.s12),
        const SandCard(
          child: LastSeen(
            when: '14:10',
            state: 'At 64 %, on your wrist, not charging.',
            advice: 'Bring your phone near it. If SAND was closed, it reconnects now that it is open.',
          ),
        ),
        title('DayMark'),
        const _Week(),
        title('DaySwitcher and the calendar'),
        const _MarkedStrip(),
        title('WeekChart'),
        const _MarkedWeek(),
        title('TonightCard, late'),
        const TonightCard.late(need: '7 h 50 m of sleep'),
        title('GapBand and GapSlot'),
        const SizedBox(height: 40, child: GapBand(label: 'strap flat')),
        const SizedBox(height: Gap.s12),
        const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: GapSlot(label: 'strap flat')),
          SizedBox(width: Gap.s12),
          Expanded(child: GapSlot()),
        ]),
        title('StageChart, night cut short'),
        StageChart(stages: _night, gaps: [GapSpan(start: _t(26, 5, 10), end: _t(26, 7, 0), label: 'strap flat')]),
        title('AreaLine, overnight'),
        AreaLine(
          points: _heart,
          color: c.heart,
          unit: 'bpm',
          gaps: [GapSpan(start: _t(26, 2, 10), end: _t(26, 3, 20), label: 'off wrist')],
        ),
        title('TimeStrip'),
        TimeStrip(
          from: _s(_t(27, 7, 0)),
          to: _s(_t(27, 21, 0)),
          segments: [
            (_s(_t(27, 7, 30)), _s(_t(27, 8, 10)), c.strain),
            (_s(_t(27, 17, 0)), _s(_t(27, 18, 30)), c.strain.withValues(alpha: 0.45)),
          ],
          gaps: [GapSpan(start: _t(27, 9, 10), end: _t(27, 12, 40), label: 'strap off')],
        ),
        title('DayColumns, a week'),
        DayColumns(
          days: [
            (_t(20, 0, 0), 8.0),
            (_t(21, 0, 0), 11.0),
            (_t(22, 0, 0), 6.0),
            (_t(23, 0, 0), 9.5),
            (_t(24, 0, 0), 12.0),
            (_t(25, 0, 0), 7.0),
            (_t(26, 0, 0), 3.0),
            (_t(27, 0, 0), null),
          ],
          color: c.strain,
          target: 9,
          targetLabel: 'usual day',
          format: (v) => '${v.toStringAsFixed(0)} pts',
          gaps: [GapSpan(start: _t(26, 8, 24), end: _t(31, 14, 10), label: 'strap flat')],
        ),
        title('BulletStrip'),
        SizedBox(height: 24, child: BulletStrip(value: 4.2, target: 9, color: c.strain, gaps: [_flat])),
        const SizedBox(height: Gap.s8),
        SizedBox(height: 24, child: BulletStrip(value: 0, target: 9, color: c.strain, gaps: [_flat])),
        title('Dashboard cards'),
        DashGrid([
          DashCard(
            title: 'Reserve',
            color: c.recovery,
            value: '64',
            note: 'Average of 4 measured days',
            picture: TrendPicture(
              values: [58, 62, 55, 66, 61, 64, null, null, null, null, null, 64],
              dates: [for (var i = 0; i < 12; i++) _t(20 + i, 0, 0)],
              color: c.recovery,
              normal: (56, 68),
              gaps: [_flat],
            ),
          ),
          DashCard(
            title: 'When you sleep',
            color: c.sleep,
            value: '23:10',
            note: '5 of 7 nights',
            picture: WindowsPicture(
              windows: [
                for (final (d, on, off) in [(20, 23.0, 7.0), (21, 23.5, 7.2), (22, 22.8, 6.5), (23, 23.2, 7.0), (24, 0.3, 7.6)])
                  (_s(_at(d, on)), _s(_at(d, off))),
              ],
              color: c.sleep,
              gaps: [
                GapSpan(start: _t(25, 23, 0), end: _t(26, 7, 0), label: 'flat'),
                GapSpan(start: _t(26, 23, 0), end: _t(27, 7, 0), label: 'flat'),
              ],
            ),
          ),
          DashWide(DashCard(
            title: 'Stress while still',
            color: c.strain,
            value: '2 h 10 m',
            wide: true,
            picture: StripPicture(
              from: _s(_t(27, 7, 0)),
              to: _s(_t(27, 21, 0)),
              segments: [(_s(_t(27, 14, 0)), _s(_t(27, 15, 30)), c.strain)],
              gaps: [GapSpan(start: _t(27, 9, 10), end: _t(27, 12, 40), label: 'strap off')],
            ),
          )),
        ]),
      ],
    );
  }
}

DateTime _t(int day, int h, int m) => DateTime(2026, 10, day, h, m);
int _s(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

/// The night that starts on the evening of [day]: [hours] on the clock,
/// before noon meaning the next morning.
DateTime _at(int day, double hours) =>
    DateTime(2026, 10, day + (hours < 12 ? 1 : 0)).add(Duration(minutes: (hours * 60).round()));

final _flat = GapSpan(start: _t(26, 8, 24), end: _t(31, 14, 10), label: 'strap flat');

/// 23:10 to 05:10, then the strap ran flat.
final _night = () {
  final start = _s(_t(25, 23, 10));
  const pattern = [Stage.light, Stage.deep, Stage.light, Stage.rem, Stage.light, Stage.wake];
  final epochs = <Stage>[];
  for (var i = 0; i < 6 * 120; i++) {
    final cycle = (i ~/ 30) % pattern.length;
    epochs.add(pattern[cycle]);
  }
  return SleepStages(start: start, epochSec: 30, epochs: epochs, confidence: 0.9);
}();

/// Heart rate every 5 min, 23:10 to 06:50, as the strap would give it.
final _heart = [
  for (var i = 0; i < 93; i++)
    (_s(_t(25, 23, 10).add(Duration(minutes: 5 * i))), 58 - 8 * math.sin(i / 92 * math.pi) + 2 * math.sin(i / 3)),
];

/// A week strip of marks, as the day switcher will draw them.
class _Week extends StatelessWidget {
  const _Week();

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    const days = [
      (24, DayMarkKind.full, 'measured'),
      (25, DayMarkKind.half, 'cut short'),
      (26, DayMarkKind.none, 'flat'),
      (27, DayMarkKind.none, ''),
      (28, DayMarkKind.empty, 'on strap'),
      (29, DayMarkKind.empty, ''),
      (30, DayMarkKind.none, 'future'),
    ];
    return Row(children: [
      for (final (d, kind, note) in days)
        Expanded(
          child: Column(children: [
            Text('$d',
                style: SandType.subhead.copyWith(
                    color: kind == DayMarkKind.none ? c.textTertiary.withValues(alpha: d == 30 ? 0.35 : 0.7) : c.text)),
            const SizedBox(height: 3),
            DayMark(kind: kind, color: c.sleep.withValues(alpha: 0.6)),
            const SizedBox(height: Gap.s4),
            Text(note, style: gapLabelStyle(c)),
          ]),
        ),
    ]);
  }
}

/// A week with one of each mark, the strap flat on Tuesday.
class _MarkedStrip extends StatelessWidget {
  const _MarkedStrip();

  @override
  Widget build(BuildContext context) {
    final today = DateTime(2026, 10, 31);
    return DaySwitcher(
      inCard: true,
      selected: today,
      days: [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))],
      today: today,
      onSelect: (_) {},
      marks: {
        DateTime(2026, 10, 26): DayMarkKind.half,
        DateTime(2026, 10, 27): DayMarkKind.none,
        DateTime(2026, 10, 28): DayMarkKind.none,
        DateTime(2026, 10, 29): DayMarkKind.empty,
        DateTime(2026, 10, 30): DayMarkKind.full,
      },
    );
  }
}

/// Activity's week, with the strap flat from Monday to Thursday.
class _MarkedWeek extends StatelessWidget {
  const _MarkedWeek();

  @override
  Widget build(BuildContext context) => const WeekChart(
        done: [4.2, null, null, 6, 9, null, null],
        planned: [null, null, null, null, 3, 11, null],
        todayIndex: 4,
        usualDay: (5, 8),
        semanticLabel: 'Load per day this week',
        marks: {0: DayMarkKind.half, 1: DayMarkKind.none, 2: DayMarkKind.none, 3: DayMarkKind.half, 4: DayMarkKind.full},
      );
}
