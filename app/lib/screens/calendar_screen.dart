import 'package:flutter/material.dart';

import '../data/clock.dart';
import '../data/database.dart';
import '../data/days.dart';
import '../data/history.dart';
import '../design/components.dart' show BackLink;
import '../design/sand_ui.dart';
import '../design/sand_icons.dart';
import '../design/signal.dart';
import 'today_screen.dart';
import '../design/sand_motion_nav.dart' show SandRoute;

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

/// Every day you have, a month at a time: tinted by the morning level, a dot
/// for training. Tap a day to open it as it was.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  Map<DateTime, StoredDay> _days = const {};
  Set<DateTime> _nights = const {};
  Set<DateTime> _logged = const {};
  DateTime _month = DateTime(appNow().year, appNow().month);
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final db = AppScope.dbOf(context);
    final days = {for (final r in await db.allDays()) StoredDay(r).date: StoredDay(r)};
    final nights = (await daysWithNights(db)).toSet();
    final logged = {
      for (final s in await db.allTrainingSessions()) dateOnly(DateTime.fromMillisecondsSinceEpoch(s.startUtc * 1000)),
    };
    if (!mounted) return;
    setState(() {
      _logged = logged;
      _days = days;
      _nights = nights;
      _loaded = true;
      if (nights.isNotEmpty) {
        final last = nights.reduce((a, b) => a.isAfter(b) ? a : b);
        _month = DateTime(last.year, last.month);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final first = DateTime(_month.year, _month.month);
    final lead = first.weekday - 1;
    final count = DateTime(_month.year, _month.month + 1, 0).day;
    final earliest = _nights.isEmpty ? null : _nights.reduce((a, b) => a.isBefore(b) ? a : b);
    final canBack = earliest != null && first.isAfter(DateTime(earliest.year, earliest.month));
    final canForward = DateTime(_month.year, _month.month + 1).isBefore(appNow().add(const Duration(days: 1)));
    final today = dateOnly(appNow());

    Widget step(IconData icon, String label, bool can, VoidCallback go) => Semantics(
          button: true,
          enabled: can,
          label: label,
          child: Opacity(opacity: can ? 1 : 0.3, child: SandHeaderButton(icon, onTap: can ? go : null)),
        );

    return SandPage(
      title: 'Calendar',
      tone: Tone.data,
      quietSky: true,
      leading: const BackLink('Data'),
      children: [
        Row(
          children: [
            Expanded(child: Text('${_months[_month.month - 1]} ${_month.year}', style: SandType.title.copyWith(color: c.text))),
            step(SandIcons.back, 'Previous month', canBack, () => setState(() => _month = DateTime(_month.year, _month.month - 1))),
            step(SandIcons.forward, 'Next month', canForward, () => setState(() => _month = DateTime(_month.year, _month.month + 1))),
          ],
        ),
        const SizedBox(height: Gap.s8),
        Row(
          children: [
            for (final d in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(child: Center(child: Text(d, style: SandType.footnote.copyWith(color: c.textTertiary)))),
          ],
        ),
        const SizedBox(height: Gap.s4),
        if (!_loaded)
          const SizedBox(height: 240)
        else
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: [
              for (var i = 0; i < lead; i++) const SizedBox.shrink(),
              for (var d = 1; d <= count; d++)
                () {
                  final date = DateTime(_month.year, _month.month, d);
                  final has = _nights.contains(date);
                  final day = _days[date];
                  final level = day?.morning;
                  final trained = _logged.contains(date) || (day?.activities.any((a) => a['training'] == true) ?? false);
                  return SandPress(
                    onTap: has ? () => Navigator.of(context).push(SandRoute(builder: (_) => TodayScreen(day: date))) : null,
                    child: Container(
                      decoration: BoxDecoration(
                        color: level != null ? c.reserve(level).withValues(alpha: 0.28) : (has ? c.surface : null),
                        borderRadius: BorderRadius.circular(Gap.s12),
                        border: date == today ? Border.all(color: c.sand, width: 1.2) : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('$d', style: SandType.subhead.copyWith(color: has ? c.text : c.textTertiary)),
                          const SizedBox(height: 3),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(color: trained ? c.strain : null, shape: BoxShape.circle),
                          ),
                        ],
                      ),
                    ),
                  );
                }(),
            ],
          ),
        const SizedBox(height: Gap.s16),
        Text('Tint: the morning level that day. Dot: training. Tap any day with data to open it as it was.',
            style: SandType.footnote.copyWith(color: c.textSecondary)),
      ],
    );
  }
}
