import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show ActivityKind, ActivityLabel, LoggedSet, TrackPoint, cleanTrack, isPr;
import 'package:store/store.dart';

import '../data/clock.dart';
import '../data/database.dart';
import '../data/days.dart';
import '../data/plan_cost.dart';
import '../data/tank.dart';
import '../data/today_data.dart';
import '../data/training.dart';
import '../data/verdict.dart';
import '../data/gaps.dart' show DayCoverage, dayCoverage;
import '../design/charts.dart' show hhmm;
import '../design/components.dart' show SignalPage, BackLink;
import '../design/sand_gaps.dart' show DayMarkKind;
import '../design/sand_dashboard.dart';
import '../design/sand_day.dart';
import '../design/sand_icons.dart';
import '../design/sand_parts.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import 'activity_screen.dart';
import 'activity_sheet.dart';
import 'detail_screens.dart';
import 'tab_common.dart';
import 'training/common.dart' show Choice, showSandSheet, sportIcon;
import 'training/programs_screen.dart';
import 'strap_entry.dart' show strapSync;
import 'training/training_section.dart' show sessionPage, startPlanned;
part 'activity_week_data.dart';
part 'activity_plan_card.dart';
part 'activity_cards.dart';

const _dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _short(DateTime d) => '${d.day} ${_monthNames[d.month - 1]}';

/// "Mon 19 – Sun 25 Oct", or across a month "Mon 28 Sep – Sun 4 Oct".
String _range(DateTime monday) {
  final sun = DateTime(monday.year, monday.month, monday.day + 6);
  final a = monday.month == sun.month ? '${monday.day}' : _short(monday);
  return 'Mon $a – Sun ${_short(sun)}';
}

/// Activity: the week's shape, each sport against its plan, the plan itself,
/// and what you did (docs/design/redesign-2026-10.md §4).
class ActivityTab extends StatefulWidget {
  const ActivityTab({super.key});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  /// Weeks before this one; 0 is this week.
  int _back = 0;
  Future<_WeekData>? _week;
  String? _weekKey;

  // Days of the shown week the strap did not measure (spec §3.5), by weekday
  // index; empty until loaded.
  List<DayCoverage> _coverage = const [];
  String? _coverageKey;

  void _loadCoverage(AppDatabase db, DateTime monday, DateTime now) {
    final key = '${monday.toIso8601String()}|${now.day}|${now.hour}';
    if (_coverageKey == key) return;
    _coverageKey = key;
    () async {
      final byHour = await db.coverageByHour(monday, monday.add(const Duration(days: 7)));
      final span = await db.recordedSpan();
      final syncedTo = span == null ? null : DateTime.fromMillisecondsSinceEpoch(span.end * 1000);
      final out = <DayCoverage>[];
      for (var i = 0; i < 7; i++) {
        final day = DateTime(monday.year, monday.month, monday.day + i);
        out.add(day.isAfter(now) ? DayCoverage.measured : dayCoverage(day, byHour: byHour, now: now, syncedTo: syncedTo));
      }
      if (mounted && _coverageKey == key) setState(() => _coverage = out);
    }();
  }

  @override
  void initState() {
    super.initState();
    planVersion.addListener(_planChanged);
  }

  @override
  void dispose() {
    planVersion.removeListener(_planChanged);
    super.dispose();
  }

  void _planChanged() {
    if (mounted) setState(() {});
  }

  Future<_WeekData> _load(AppDatabase db, DateTime now, int sessions, double? todayLoad) {
    final key = '${dayString(now)}|$_back|$sessions|${todayLoad?.round()}|${planVersion.value}';
    if (_weekKey != key) {
      _weekKey = key;
      _week = _WeekData.load(db, now, _back, todayLoad);
    }
    return _week!;
  }

  /// The planned columns: a session with no known cost yet still shows,
  /// drawn at your usual day (or, before that is known, a third of the
  /// tallest day so far), so the plan's shape is never blank.
  static List<double?> _plannedShown(WeekPlan wp, double? usualWeek) {
    final known = wp.done.whereType<double>();
    final fallback = usualWeek != null
        ? usualWeek / 7
        : known.isEmpty
        ? 1.0
        : known.reduce((a, b) => a > b ? a : b) / 3;
    return [
      for (var i = 0; i < 7; i++)
        wp.plannedCost[i] ?? (i > wp.todayIndex && wp.sessions[i].isNotEmpty ? fallback : null),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    final t = TodayScope.of(context).tank;
    final day = TodayScope.of(context).day;
    final now = appNow();
    return StreamBuilder<List<DailySummaryRow>>(
      stream: db.watchDays(),
      builder: (context, daySnap) => StreamBuilder<List<TrainingSessionRow>>(
        stream: db.watchTrainingSessions(),
        builder: (context, snap) {
          final sessions = snap.data ?? const <TrainingSessionRow>[];
          final days = [for (final r in daySnap.data ?? const <DailySummaryRow>[]) StoredDay(r)];
          return FutureBuilder<_WeekData>(
            future: _load(db, now, sessions.length, t?.loadSoFar ?? day?.loadSoFar),
            builder: (context, wk) {
              final w = wk.data;
              final past = _back > 0;
              final today = DateTime(now.year, now.month, now.day);
              final thisMonday = today.subtract(Duration(days: today.weekday - 1));
              final shownMonday = DateTime(thisMonday.year, thisMonday.month, thisMonday.day - 7 * _back);
              _loadCoverage(db, shownMonday, now);
              final unsure = past
                  ? const <LoadBout>[]
                  : [
                      for (final b in t?.bouts ?? day?.bouts ?? const <LoadBout>[])
                        if (b.needsAnswer && b.session == null) b,
                    ];
              return SandPage(
                title: '',
                onRefresh: strapSync,
                tone: Tone.activity,
                header: PullSyncHeader(builder: (sync) => PeriodHeader(
 syncLine: sync,
                  title: past ? 'Week of ${_short(shownMonday)}' : 'This week',
                  line: [_range(shownMonday), ?w?.programLine].join(' · '),
                  actions: [
                    SandButton(
                      'Programs',
                      icon: SandIcons.program,
                      color: c.strain,
                      kind: SandButtonKind.tinted,
                      height: 36,
                      expand: false,
                      onTap: () => openPage(context, const ProgramsScreen()),
                    ),
                  ],
                  dropDown: Builder(
                    builder: (context) => Wrap(
                      spacing: Gap.s8,
                      runSpacing: Gap.s8,
                      children: [
                        for (var k = 0; k < 8; k++)
                          _WeekChip(
                            k == 0 ? 'This week' : _short(DateTime(thisMonday.year, thisMonday.month, thisMonday.day - 7 * k)),
                            selected: k == _back,
                            onTap: () {
                              setState(() => _back = k);
                              PeriodHeader.closeOf(context);
                            },
                          ),
                      ],
                    ),
                  ),
                )),
                children: [
                  if (w != null) _verdict(context, w, t),
                  if (w != null && !past && (w.next != null || w.missed != null)) ...[
                    const SizedBox(height: Gap.s24),
                    nextCardFor(context, next: w.next, missed: w.missed, usualCost: w.nextCost, tank: t),
                  ],
                  if (w != null) ..._bySport(context, w),
                  if (w != null) ..._plan(context, w),
                  ..._recentSection(context, sessions, t, days, unsure),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _verdict(BuildContext context, _WeekData w, TankToday? t) {
    final c = context.signal;
    final past = _back > 0;
    final wp = w.plan;
    final total = wp.done.fold<double>(0, (a, b) => a + (b ?? 0));
    final fmt = total.toStringAsFixed(total >= 10 ? 0 : 1);
    final usual = w.usual;
    final expected = past ? total : (wp.plannedTotal ?? total);
    String? word;
    Color? wordColor;
    if (usual != null) {
      if (expected > usual * 1.15) {
        word = '↑ Above your usual ${usual.round()}';
        wordColor = c.strain;
      } else if (expected < usual * 0.85) {
        word = '↓ Below your usual ${usual.round()}';
      } else {
        word = 'About your usual';
      }
    }
    final sentence = past
        ? '${wp.doneCount} ${wp.doneCount == 1 ? 'session' : 'sessions'}, $fmt pts.'
        : activitySentence(
            hardPlanned: wp.hardPlanned,
            usualHard: wp.usualHard,
            done: wp.doneCount,
            planned: wp.plannedCount,
            soFar: total,
            usualWeek: usual,
            backToBack: wp.backToBack,
          );
    final planned = w.plannedTotal;
    final missing = _coverage.where((x) => x == DayCoverage.notMeasured).length;
    // Nothing measured is not a quiet week: never a zero for a gap (§3).
    final nothing = total < 0.05 && _coverage.isNotEmpty && !_coverage.take(past ? 7 : wp.todayIndex + 1).contains(DayCoverage.measured);
    return VerdictBlock(
      sentence: nothing ? 'Nothing measured ${past ? 'that' : 'this'} week${past ? '' : ' yet'}.' : sentence,
      value: nothing ? '–' : fmt,
      label: [
        if (!nothing)
          past
              ? 'pts that week'
              : planned == null
              ? 'pts so far'
              : 'pts so far, about ${planned.round()} planned',
        if (missing > 0) '$missing ${missing == 1 ? 'day' : 'days'} not measured',
      ].join(', '),
      word: word,
      wordColor: wordColor,
      below: WeekChart(
        done: wp.done,
        planned: past ? List.filled(7, null) : _plannedShown(wp, usual),
        todayIndex: wp.todayIndex,
        usualDay: usual == null ? null : (usual / 7 * 0.8, usual / 7 * 1.2),
        semanticLabel: 'Load per day this week',
        marks: {
          for (final (i, cov) in _coverage.indexed)
            if (past || i <= wp.todayIndex)
              i: switch (cov) {
                DayCoverage.measured => DayMarkKind.full,
                DayCoverage.partial => DayMarkKind.half,
                DayCoverage.notMeasured => DayMarkKind.none,
              },
        },
      ),
      onTap: past || t == null ? null : () => openPage(context, LiveReading((d) => LoadScreen(tank: d.tank ?? t))),
    );
  }

  List<Widget> _bySport(BuildContext context, _WeekData w) {
    final cards = <Widget>[];
    for (final (sport, name) in const [('lift', 'Lifting'), ('bjj', 'BJJ'), ('run', 'Running'), ('swim', 'Swimming')]) {
      final done = w.done.where((s) => s.sport == sport).toList();
      final plannedN = w.plannedBySport[sport] ?? 0;
      if (plannedN == 0 && done.isEmpty) continue;
      final distance = sport == 'run' || sport == 'swim';
      final plannedKm = (w.plannedMeters[sport] ?? 0) / 1000;
      final doneKm = done.fold<double>(0, (a, s) => a + (w.meters[s.id] ?? 0)) / 1000;
      final byKm = distance && plannedKm > 0;
      DueSession? nextDue;
      int? nextDay;
      for (var i = w.plan.todayIndex; i < 7 && nextDue == null; i++) {
        for (final d in w.sessions[i]) {
          if (d.session.sport == sport && d.doneToday == null) {
            nextDue = d;
            nextDay = i;
            break;
          }
        }
      }
      final record = w.records[sport];
      final c = context.signal;
      final String line;
      Color? lineColor;
      if (_back == 0 && nextDue != null) {
        line = '${nextDue.session.name} ${nextDay == w.plan.todayIndex ? 'today' : 'on ${_dayNames[nextDay!]}'}';
      } else if (record != null) {
        line = record;
        lineColor = c.positive;
      } else {
        line = plannedN > 0 && done.length >= plannedN ? 'Done for the week' : '${done.length} this week';
      }
      cards.add(
        SportCard(
          icon: sportIcon(sport),
          sport: name,
          value: byKm ? doneKm.toStringAsFixed(doneKm >= 10 ? 0 : 1) : '${done.length}',
          unit: byKm
              ? 'of ${plannedKm.toStringAsFixed(plannedKm >= 10 ? 0 : 1)} km'
              : plannedN > 0
              ? 'of $plannedN'
              : null,
          progress: byKm
              ? doneKm / plannedKm
              : plannedN > 0
              ? done.length / plannedN
              : null,
          segments: !byKm && plannedN > 0 && plannedN <= 8 ? plannedN : null,
          line: line,
          lineColor: lineColor,
        ),
      );
    }
    if (cards.isEmpty) return const [];
    return [const SandSectionTitle('By sport', tone: Tone.activity), DashGrid(cards)];
  }

  List<Widget> _plan(BuildContext context, _WeekData w) {
    // No plan: Programs sits in the header; nothing to show here.
    if (w.sessions.every((d) => d.isEmpty)) return const [];
    return [
      const SandSectionTitle('The plan', tone: Tone.activity),
      _PlanCard(week: w, past: _back > 0),
    ];
  }

  List<Widget> _recentSection(
    BuildContext context,
    List<TrainingSessionRow> sessions,
    TankToday? t,
    List<StoredDay> days,
    List<LoadBout> unsure,
  ) {
    if (sessions.isEmpty && unsure.isEmpty && !(t?.bouts.isNotEmpty ?? false)) return const [];
    final c = context.signal;
    final items = _recent(context, sessions, t, days, limit: 4);
    return [
      SandSectionTitle(
        'Recent',
        link: 'All',
        tone: Tone.activity,
        onLink: () => openPage(context, _AllActivities(items: _recent(context, sessions, t, days, rich: 4))),
      ),
      for (final b in unsure) ...[
        AgendaQuestion(
          time: hhmm(b.start),
          icon: activityIcon(b.activity, b.kind),
          tint: c.textSecondary,
          title: '${b.activity?.title ?? 'Exercise'} at ${hhmm(b.start)}?',
          detail: '${b.end.difference(b.start).inMinutes} min, raised heart rate',
          chip: '−${b.points.toStringAsFixed(1)}',
          chipKind: AgendaChip.cost,
          onYes: () {
            final g = b.activity;
            if (g != null) {
              labelBout(AppScope.dbOf(context), b, g);
            } else {
              _answer(context, b, t!);
            }
          },
          onOther: () => _answer(context, b, t!),
        ),
        const SizedBox(height: Gap.s8),
      ],
      ...items,
    ];
  }

  void _answer(BuildContext context, LoadBout b, TankToday t) => showActivitySheet(context, b);

  static bool _pastWanted(Map<String, Object?> a) {
    final l = ActivityLabel.byName(a['label'] as String?);
    return a['training'] == true ||
        l == ActivityLabel.walk ||
        l == ActivityLabel.run ||
        l == ActivityLabel.ride ||
        l == ActivityLabel.chores;
  }

  /// Logged sessions and detected activities, newest first; a detected bout
  /// under a logged session is the same activity, shown once. The first
  /// [rich] logged sessions get their sport's own picture.
  List<Widget> _recent(
    BuildContext context,
    List<TrainingSessionRow> sessions,
    TankToday? t,
    List<StoredDay> days, {
    int limit = 50,
    int? rich,
  }) {
    final today = dayString(appNow());
    final since = appNow().subtract(const Duration(days: 14));
    final spans = [
      for (final s in sessions) (s.startUtc, s.endUtc ?? s.startUtc + 60),
    ];
    bool shown(int a, int b) {
      for (final (ss, se) in spans) {
        if ((math.min(b, se) - math.max(a, ss)) * 2 > b - a) return true;
      }
      return false;
    }

    final past = <(DateTime, Widget)>[
      for (final d in days)
        if (d.day != today)
          for (final a in d.activities)
            if (_pastWanted(a) &&
                !DateTime.fromMillisecondsSinceEpoch((a['start'] as int) * 1000).isBefore(since) &&
                !shown(a['start'] as int, a['end'] as int))
              (DateTime.fromMillisecondsSinceEpoch((a['start'] as int) * 1000), _PastActivityCard(activity: a)),
    ];
    final items = <(DateTime, Widget)>[
      for (final s in sessions.take(limit))
        (DateTime.fromMillisecondsSinceEpoch(s.startUtc * 1000), _SessionCard(key: ValueKey(s.id), session: s)),
      for (final b in t?.bouts ?? const <LoadBout>[])
        if (b.session == null && !b.needsAnswer) (b.start, _BoutCard(bout: b, tank: t!)),
      ...past,
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    return [
      for (final (i, (_, w)) in items.take(limit).indexed) ...[
        if (i > 0) const SizedBox(height: Gap.s8),
        rich != null && i >= rich && w is _SessionCard ? _SessionCard(key: w.key, session: w.session, plain: true) : w,
      ],
    ];
  }
}

class _WeekChip extends StatelessWidget {
  const _WeekChip(this.label, {required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandPress(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: selected ? c.text : c.surface, borderRadius: BorderRadius.circular(18)),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: SandType.subhead.copyWith(color: selected ? c.surface : c.text, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}
