import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show NightPhysiology;

import 'package:store/store.dart' show DayNoteRow, NoteFor, dayKey;

import '../data/add_suggestion.dart' show noteLine;
import '../data/clock.dart';
import '../data/database.dart';
import '../data/findings.dart' show hm;
import '../data/nightly.dart';
import '../data/tank.dart';
import '../data/tonight.dart';
import '../data/verdict.dart' show sleepSentence;
import '../data/today_data.dart';
import '../design/charts.dart' show hhmm;
import '../design/components.dart' show hoursMinutesLong;
import '../design/sand_charts.dart' show StageShares;
import '../design/sand_dashboard.dart';
import '../design/sand_day.dart' show TonightCard;
import '../design/sand_parts.dart' show VerdictBlock;
import '../design/sand_days.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../data/gaps.dart';
import 'add_note.dart' show DayNotesBuilder;
import 'detail_screens.dart' show RecoveryScreen;
import 'gap_cards.dart';
import 'gap_words.dart';
import 'night_metric_screen.dart';
import 'reading_data.dart' show baselineOf, normalOf;
import 'sleep_measured_screen.dart';
import 'sleep_pattern_screens.dart';
import 'strap_entry.dart';
import 'day_marks.dart';
import 'tab_common.dart';

/// Sleep: how did I sleep, how is my body, and what should I do tonight
/// (docs/design/sleep-tab.md). A dashboard: every card opens its own Reading,
/// and no Reading has two ways in. In the evening Tonight moves to the top.
class SleepTab extends StatefulWidget {
  const SleepTab({super.key});

  @override
  State<SleepTab> createState() => _SleepTabState();
}

class _SleepTabState extends State<SleepTab> {
  /// Wake times (unix s) of the stored nights, oldest first.
  List<int> _wakes = const [];

  /// A past night on screen (its wake), and its picture; null = the latest.
  int? _wake;
  SleepPicture? _past;

  static DateTime _dayOf(int wake) {
    final t = DateTime.fromMillisecondsSinceEpoch(wake * 1000);
    return DateTime(t.year, t.month, t.day);
  }

  void _go(int? wake) async {
    if (wake == null || wake == _wakes.lastOrNull) {
      setState(() {
        _wake = null;
        _past = null;
      });
      return;
    }
    final p = await loadSleepPicture(AppScope.dbOf(context), upToWake: wake);
    if (!mounted) return;
    setState(() {
      _wake = wake;
      _past = p;
    });
  }

  List<StrapGap> _gaps = const [];
  String? _gapsFor;

  void _loadGaps(GapState gap) {
    final now = appNow();
    final key = '${gap.runtimeType}|${now.day}|${now.hour}';
    if (_gapsFor == key) return;
    _gapsFor = key;
    AppScope.dbOf(context).gapsBetween(now.subtract(const Duration(days: 14)), now).then((g) {
      if (mounted && _gapsFor == key) setState(() => _gaps = g);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppScope.dbOf(context).watchRecentNights(limit: 60).first.then((rows) {
      if (mounted) setState(() => _wakes = [for (final r in rows.reversed) r.wake]);
    });
  }

  Widget _days(SleepPicture pic) {
    final byDay = {for (final w in _wakes) _dayOf(w): w};
    final days = byDay.keys.toList()..sort();
    return DayMarksBuilder(
      since: days.firstOrNull,
      builder: (context, marks) => DaySwitcher(
        selected: _dayOf(pic.last.wake),
        days: days,
        today: appNow(),
        tone: Tone.sleep,
        calendarTitle: 'Pick a night',
        marks: marks,
        // A day with no night stays marked but has nothing to open here.
        onSelect: (d) {
          final wake = byDay[d];
          if (wake != null) _go(wake);
        },
      ),
    );
  }

  /// The latest night's Readings follow new data, so pull to sync on them
  /// shows the sync; a past night's stay as opened.
  Widget _follow(SleepPicture pic, Widget Function(SleepPicture pic) page) =>
      _past != null ? page(pic) : LiveReading((d) => page(d.picture ?? pic));

  @override
  Widget build(BuildContext context) {
    final d = TodayScope.of(context);
    _loadGaps(d.gap);
    final pic = _past ?? d.picture;
    if (pic == null) {
      return SandPage(
        title: 'Sleep',
        tone: Tone.sleep,
        onRefresh: strapSync,
        children: [
          SandHero(
            lead: d.loaded ? 'No night yet.' : 'Reading your nights.',
            rest: d.loaded ? 'Your first night appears here after the strap syncs it.' : null,
          ),
        ],
      );
    }
    return DayNotesBuilder(
      db: AppScope.dbOf(context),
      // A night belongs to the day it ended on.
      day: dayKey(DateTime.fromMillisecondsSinceEpoch(pic.last.wake * 1000)),
      builder: (context, notes) => _content(context, d, pic, notes),
    );
  }

  static String? _nightNote(List<DayNoteRow> notes) {
    final n = notes.where((x) => x.forWhat == NoteFor.night).firstOrNull;
    return n == null ? null : noteLine(n.tags, n.note);
  }

  Widget _content(BuildContext context, TodayData d, SleepPicture pic, List<DayNoteRow> notes) {
    final latest = _wake == null;
    final plan = TonightPlan.of(pic, tank: latest ? d.tank : null);
    final evening = latest && plan.eveningNow(appNow());
    final cards = _SleepCards(context, pic, latest ? d.tank : null, plan, _follow, _gaps, _nightNote(notes));

    final lastNight = [
      const SizedBox(height: Gap.s24),
      DashGrid([DashWide(cards.night())]),
      const SandSectionTitle('Your body overnight'),
      DashGrid([...cards.body(), DashWide(cards.consistency())]),
    ];
    final tonight = cards.tonight();
    final tonightSection = [
      if (tonight != null) ...[
        SandSectionTitle('Tonight', top: evening ? Gap.s32 : Gap.s48),
        tonight,
      ],
    ];
    final sentence = sleepSentence(pic, plan, evening: evening, latest: latest);
    final stale = latest ? _stale(d.gap, pic.last) : null;
    return SandPage(
      title: 'Sleep',
      tone: Tone.sleep,
      onRefresh: strapSync,
      turn: pic.last.wake,
      header: PullSyncHeader(builder: (sync) => PeriodHeader(
 syncLine: sync,
        title: stale != null ? 'Night of ${_evening(pic.last).day} ${_mon[_evening(pic.last).month - 1]}' : _title(pic.last),
        line: stale != null ? 'No night since · ${stale.reason}' : _line(pic.last),
        lineColor: stale != null ? context.signal.load : null,
        dropDown: _days(pic),
        latestLabel: _wake != null ? 'Latest' : null,
        onLatest: _wake != null ? () => _go(null) : null,
      )),
      children: [
        cards.verdict(stale != null ? stale.sentence : '${sentence.lead} ${sentence.rest}'.trim()),
        if (evening) ...[...tonightSection, ...lastNight] else ...[...lastNight, if (latest) ...tonightSection],
      ],
    );
  }

  static const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _wdFull = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  /// The latest night is not last night and a gap says why (§3.4): the reason
  /// for the header and the sentence. Null while there is no such gap.
  ({String reason, String sentence})? _stale(GapState gap, StoredNight n) {
    final now = appNow();
    if (_dayOf(n.wake) == DateTime(now.year, now.month, now.day)) return null;
    final since = _wdFull[_evening(n).weekday - 1];
    final run = lastRun(_gaps);
    final flat = switch (gap) {
      ProbablyFlat() => run?.confirmed == true ? 'flat' : 'probably flat',
      DaysMissing(:final cause) => cause == GapCause.offWrist ? null : (run?.confirmed == false ? 'probably flat' : 'flat'),
      _ => null,
    };
    switch (gap) {
      case ProbablyFlat():
      case DaysMissing(cause: GapCause.flat || null):
        final hedge = flat == 'flat';
        return (
          reason: 'strap $flat',
          sentence: 'No night to read since $since: your strap ${hedge ? 'was flat' : 'probably ran flat'}.',
        );
      case DaysMissing(cause: GapCause.offWrist):
      case OffWristLastNight():
        return (reason: 'strap off your wrist', sentence: 'No night to read since $since: your strap was off your wrist.');
      case NotSeen():
        return (reason: 'strap not seen', sentence: 'No night to read since $since: your strap has not been seen.');
      default:
        return null;
    }
  }

  static const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// The evening the night began: the day before the wake.
  static DateTime _evening(StoredNight n) => _dayOf(n.wake).subtract(const Duration(days: 1));
  static String _dayName(DateTime t) => '${_wd[t.weekday - 1]} ${t.day}';

  String _title(StoredNight n) => _wake == null ? 'Last night' : 'Night of ${_dayName(_evening(n))}';

  static String _line(StoredNight n) {
    String at(int s) => hhmm(DateTime.fromMillisecondsSinceEpoch(s * 1000));
    final start = DateTime.fromMillisecondsSinceEpoch(n.onset * 1000);
    final from = DateTime(start.year, start.month, start.day).isBefore(_dayOf(n.wake)) ? _dayName(DateTime(start.year, start.month, start.day)) : _dayName(_evening(n));
    return '$from → ${_dayName(_dayOf(n.wake))} · in bed ${at(n.onset)} – ${at(n.wake)}';
  }
}

/// The Sleep tab's cards, each opening its own Reading.
class _SleepCards {
  _SleepCards(this.context, this.pic, this.tank, this.plan, this.follow, this.gaps, this.note);

  /// What you noted about this night, marked on its card.
  final String? note;
  final List<StrapGap> gaps;
  final BuildContext context;
  final SleepPicture pic;

  /// Today's tank; null on a past night.
  final TankToday? tank;
  final TonightPlan plan;
  final Widget Function(SleepPicture pic, Widget Function(SleepPicture pic) page) follow;

  SignalColors get c => context.signal;
  StoredNight get n => pic.last;
  List<StoredNight> get _earlier => pic.recent.length > 1 ? pic.recent.sublist(0, pic.recent.length - 1) : const [];
  List<StoredNight> get _last14 => pic.recent.length > 14 ? pic.recent.sublist(pic.recent.length - 14) : pic.recent;
  void _open(Widget Function(SleepPicture p) page) => openPage(context, follow(pic, page));

  // --- The answer at the top --------------------------------------------

  /// The sentence, asleep against need, and a bar of the two.
  Widget verdict(String sentence) {
    final need = pic.need.baselineNeedSeconds;
    final h = n.asleep ~/ 3600;
    final m = ((n.asleep % 3600) / 60).round();
    final share = need == null ? null : n.asleep / need;
    return VerdictBlock(
      sentence: sentence,
      value: '$h',
      unit: 'h ${m.toString().padLeft(2, '0')} m',
      label: 'asleep',
      word: need == null ? 'your need is still being learned' : 'of ${hm(need)} needed',
      wordColor: c.sleep,
      below: share == null
          ? null
          : _NeedBar(share: share, fill: c.sleep, track: c.surfaceRaised, tick: c.text, label: '${(share * 100).round()} % of need'),
    );
  }

  // --- Last night -----------------------------------------------------------

  /// The night's line with a mark for what you noted about it.
  String? _marked(String? line) => note == null ? line : [?line, 'Noted: $note'].join(' · ');

  Widget night() {
    final need = pic.need.tonightNeedSeconds == null ? null : pic.need.baselineNeedSeconds;
    final perf = pic.need.lastNightPerformance;
    final cut = nightCut(n, gaps);
    return DashCard(
      wide: true,
      title: 'The night',
      color: c.sleep,
      // The hero already says how long; the card says when.
      value: '${hhmm(DateTime.fromMillisecondsSinceEpoch(n.onset * 1000))} – ${hhmm(DateTime.fromMillisecondsSinceEpoch(n.wake * 1000))}',
      aside: [
        ('efficient', '${(n.efficiency * 100).round()} %'),
        ('wake-ups', '${n.awakenings}'),
      ],
      // The night's make-up at a glance; the timeline is one tap away.
      picture: n.stages != null
          ? StageShares(stages: n.stages!)
          : AsleepShares(asleep: n.asleep.toDouble(), awake: math.max(0, n.window - n.asleep).toDouble()),
      pictureHeight: 0,
      note: _marked(cut != null
          ? 'Cut short: shares are of the ${hm(cut.until.difference(DateTime.fromMillisecondsSinceEpoch(n.onset * 1000)).inSeconds)} measured'
          : perf == null
          ? (n.stages == null ? null : 'Stages are an estimate')
          : '${(perf * 100).round()} % of the ${hoursMinutesLong((need ?? n.asleep) / 60)} you needed'
              '${n.stages == null ? '' : ', stages estimated'}'),
      onTap: () => _open((p) => MeasuredSleepScreen(picture: p)),
    );
  }

  /// Overnight refill: today only, since it comes from today's tank.
  Widget? refill() {
    final t = tank;
    if (t == null) return null;
    final score = t.morning.score;
    final byDay = t.morningsByDay;
    final earlier = byDay.length > 1 ? byDay.sublist(0, byDay.length - 1) : const <double?>[];
    // Seeded from an earlier app before SAND has refills of its own to
    // compare with: say it's an estimate, not "learning".
    final seeded = score != null && normalOf(earlier) == null && t.morning.importedNights > 0;
    return DashCard(
      title: 'Overnight refill',
      color: c.recovery,
      value: score == null ? '—' : '${score.round()}',
      shared: score == null ? null : 'overnight-refill',
      picture: TrendPicture(values: t.mornings, color: c.recovery, normal: normalOf(earlier)),
      // The band is of earlier refills, so it counts those (not Reserve's baseline nights,
      // which an imported export fills from day one).
      status: seeded ? null : DashStatus.of(score, normalOf(earlier), have: earlier.whereType<double>().length, better: DashBetter.up),
      note: seeded ? 'Estimate from your earlier app' : null,
      // A night under 3 h has no refill but is not "learning" (S2).
      learning: score == null && t.night.asleep >= kMinScoredSleepSeconds ? (t.morning.baselineNights, 7) : null,
      onTap: () => openPage(context, LiveReading((d) => RecoveryScreen(tank: d.tank ?? t))),
    );
  }

  Widget consistency() {
    final reg = pic.regularity;
    final last7 = pic.recent.length > 7 ? pic.recent.sublist(pic.recent.length - 7) : pic.recent;
    return DashCard(
      title: 'When you sleep',
      color: c.sleep,
      value: reg.sri != null ? '${reg.sri!.round()}' : (reg.onsetSdMin == null ? '—' : '±${reg.onsetSdMin!.round()}'),
      unit: reg.sri != null ? null : 'min',
      picture: WindowsPicture(windows: [for (final x in last7) (x.onset, x.wake)], color: c.sleep, gaps: gapSpans(gaps, min: kNightGapMin)),
      note: reg.onsetSdMin != null
          ? 'bedtime moves about ${reg.onsetSdMin!.round()} min'
          : reg.sri != null
              ? 'regularity, ${last7.length} nights'
              : null,
      learning: reg.sri == null && reg.onsetSdMin == null ? (last7.length, 7) : null,
      onTap: () => _open((p) => ConsistencyScreen(picture: p)),
    );
  }

  // --- Tonight --------------------------------------------------------------

  Widget? tonight() {
    final p = plan;
    final inBed = p.inBedBy, wind = p.windDown, asleep = p.asleepBy, wake = p.wake;
    if (inBed == null || wind == null || asleep == null || wake == null) return null;
    if (p.late) {
      final late = TonightCard.late(need: '${hm(p.need)} of sleep', onTap: openNeed);
      if (p.learned) return late;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        late,
        Padding(padding: const EdgeInsets.only(top: Gap.s8), child: Text(usingDefaultNeed, style: SandType.footnote.copyWith(color: c.textTertiary))),
      ]);
    }
    final f = tank?.tomorrow;
    final tomorrow = f != null ? '${f.low.round()}–${f.high.round()}' : p.tomorrow?.round().toString();
    final card = TonightCard(
      inBed: inBed,
      windDown: wind,
      asleep: asleep,
      wake: wake,
      need: '${hm(p.need)} of sleep',
      parts: [
        (p.learned ? 'Your usual' : 'Default need', hm(p.usualNeed)),
        ('A seventh of this week\'s debt', '+ ${hm(p.repay)}'),
        ('Today\'s Load, so far', '+ ${hm(p.training)}'),
        if (p.napCredit > 0) ('Today\'s naps', '− ${hm(p.napCredit)}'),
      ],
      tomorrow: tomorrow,
      onTap: openNeed,
    );
    if (p.learned) return card;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      card,
      Padding(padding: const EdgeInsets.only(top: Gap.s8), child: Text(usingDefaultNeed, style: SandType.footnote.copyWith(color: c.textTertiary))),
    ]);
  }

  void openNeed() => openPage(
      context,
      tank == null
          ? SleepNeedScreen(picture: pic)
          : LiveReading((d) => SleepNeedScreen(picture: d.picture ?? pic, tank: d.tank ?? tank)));

  /// Sleep debt: the shortfall of each of the last 7 nights.
  Widget debt() {
    final need = pic.need.baselineNeedSeconds ?? kDefaultNeedSeconds;
    final last7 = pic.recent.length > 7 ? pic.recent.sublist(pic.recent.length - 7) : pic.recent;
    return DashCard(
      title: 'Sleep debt',
      color: c.sleep,
      value: hm(plan.debt),
      picture: _DebtBars(
        shortfalls: [for (final x in last7) math.max(0.0, need - x.asleep)],
        color: c.sleep,
      ),
      // The need opens from Tonight only; debt is one of its parts.
      note: 'over 7 nights',
    );
  }

  // --- Your body overnight ------------------------------------------------

  static double? _v(StoredNight x, NightMetric m) => switch (m) {
        NightMetric.hrv => x.hrv,
        NightMetric.restingHr => x.rhr,
        NightMetric.breathing => x.breathing,
        NightMetric.skinTemp => x.skinTemp,
        NightMetric.hrDip => x.hrDip,
      };

  /// An imported night's value for [m], already at SAND's level.
  static double? _s(NightPhysiology x, NightMetric m) => switch (m) {
        NightMetric.hrv => x.lnRmssd == null ? null : math.exp(x.lnRmssd!),
        NightMetric.restingHr => x.restingHr,
        NightMetric.breathing => x.breathing,
        _ => null,
      };

  static List<double?> _tail(List<double?> v) => v.length > 14 ? v.sublist(v.length - 14) : v;

  static double _step(int dp) => dp == 0 ? 1 : 0.1;

  List<Widget> body() {
    Widget card(NightMetric m, String title, Color color, String unit, int dp, {DashBetter better = DashBetter.neither}) {
      final v = _v(n, m);
      // Before SAND has its own nights, the nights Reserve took from an
      // earlier app's export fill the normal, labelled as such
      // (docs/features/switching-from-whoop-noop.md, "Imported history").
      final seeded = n.wake == pic.last.wake
          ? [for (final s in tank?.morning.seed ?? const <NightPhysiology>[]) _s(s, m)].whereType<double>().toList()
          : const <double>[];
      // With history, the empty calendar days before SAND's first night
      // would push it out of the 30-value window: count measured nights only.
      final own = pic.byDay((x) => _v(x, m));
      final base = baselineOf(seeded.isEmpty ? own : [...seeded, ...own.whereType<double>()]);
      final normal = base.normal;
      final mid = base.usual;
      final skin = m == NightMetric.skinTemp;
      String fmt(double x) => x.toStringAsFixed(dp);
      final value = v == null
          ? '—'
          : skin && mid != null
              ? '${v - mid >= 0 ? '+' : '−'}${(v - mid).abs().toStringAsFixed(1)}'
              : fmt(v);
      final delta = v == null || mid == null || skin
          ? null
          : (v - mid).abs() < 0.5 * _step(dp)
              ? null
              : '${(v - mid).abs().toStringAsFixed(dp)} $unit ${v > mid ? 'above' : 'below'} usual';
      return DashCard(
        title: title,
        color: color,
        value: value,
        unit: unit,
        picture: TrendPicture(values: _tail([...seeded, for (final x in _last14) _v(x, m)]), color: color, normal: normal),
        status: DashStatus.of(v, normal, have: seeded.length + _earlier.where((x) => _v(x, m) != null).length, better: better, step: _step(dp)),
        note: seeded.isEmpty ? delta : '${seeded.length} from your earlier app',
        onTap: () => _open((p) => NightMetricScreen(metric: m, nights: p.recent)),
      );
    }

    return [
      card(NightMetric.hrv, 'HRV', c.recovery, 'ms', 0, better: DashBetter.up),
      card(NightMetric.restingHr, 'Resting heart rate', c.heart, 'bpm', 0, better: DashBetter.down),
      card(NightMetric.breathing, 'Breathing', c.sleep, '/min', 1),
      if (n.skinTemp != null) card(NightMetric.skinTemp, 'Skin temperature', c.heart, '°C', 1),
      ?refill(),
      debt(),
    ];
  }
}

/// Asleep against need: a 10 pt bar with a tick at 100 %.
class _NeedBar extends StatelessWidget {
  const _NeedBar({required this.share, required this.fill, required this.track, required this.tick, required this.label});
  final double share;
  final Color fill;
  final Color track;
  final Color tick;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    // Over need the bar is squeezed so the 100 % tick stays on it.
    final top = math.max(1.0, share);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 10,
          child: LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth;
            return Stack(children: [
              Positioned.fill(
                child: DecoratedBox(decoration: BoxDecoration(color: track, borderRadius: BorderRadius.circular(5))),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: w * (share.clamp(0.0, 1.0) / top),
                child: DecoratedBox(decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(5))),
              ),
              Positioned(left: w / top - 2, top: 0, bottom: 0, width: 2, child: ColoredBox(color: tick)),
            ]);
          }),
        ),
        const SizedBox(height: Gap.s4),
        Text(label, textAlign: TextAlign.right, style: SandType.footnote.copyWith(color: c.textSecondary)),
      ],
    );
  }
}

/// Seven small bars, one per night: the shortfall against need, the latest
/// solid, a 2 pt stub where there is none.
class _DebtBars extends StatelessWidget {
  const _DebtBars({required this.shortfalls, required this.color});
  final List<double> shortfalls;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final top = shortfalls.fold<double>(0, math.max);
    return SizedBox(
      height: 52,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, v) in shortfalls.indexed) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: v <= 0 || top <= 0 ? 2 : math.max(2.0, 52 * v / top),
                decoration: BoxDecoration(
                  color: i == shortfalls.length - 1 ? color : color.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
