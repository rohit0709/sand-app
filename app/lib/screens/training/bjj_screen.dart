import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show classEffortDefault;
import 'package:store/store.dart';

import '../../data/bjj_live.dart';
import '../../data/clock.dart';
import '../../data/database.dart';
import '../../data/live_session.dart';
import '../../data/training.dart';
import '../../design/analytics.dart';
import '../../design/charts.dart' show hhmm;
import '../../design/components.dart';
import '../../design/sand_bjj.dart';
import '../../design/sand_charts.dart';
import '../../design/sand_icons.dart';
import '../../design/sand_live.dart';
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import '../../design/statistics.dart';
import '../../devices/session_clock.dart';
import '../strap_entry.dart';
import 'common.dart';
import 'session_heart.dart';
import '../../design/sand_motion_nav.dart' show SandRoute;

// BJJ (docs/design/bjj-session.md, docs/features/bjj-live-session.md): a class
// on SAND's own round timer. The recap, drilled moves and tweaks are B05.

const kBjjPhases = ['Warm-up', 'Drilling', 'Sparring', 'Open mat'];
const kBjjOutcomes = ['Submitted them', 'Got submitted', 'Sweep', 'Pass', 'Back take', 'Takedown', 'Escape', 'Mostly defending'];
const kBjjTags = ['Guard', 'Passing', 'Back', 'Mount', 'Side control', 'Leg locks', 'Takedowns', 'Escapes', 'Submissions'];
const kBelts = ['White', 'Blue', 'Purple', 'Brown', 'Black'];

Map<String, Object?> _extra(TrainingSessionRow s) {
  try {
    return (jsonDecode(s.extra) as Map).cast<String, Object?>();
  } catch (_) {
    return {};
  }
}

List<Map<String, Object?>> _list(Map<String, Object?> x, String k) =>
    [for (final e in (x[k] as List?) ?? const []) (e as Map).cast<String, Object?>()];

/// The class that is running. It outlives the screen, so leaving the page
/// mid-class does not stop the timer; Finish ends it.
BjjLive? _running;

BjjLive _openLive(AppDatabase db, int sessionId) {
  final open = _running;
  if (open != null && open.sessionId == sessionId) return open;
  _close();
  final clock = SessionClock(now: appNow)..onFired = (late) => debugPrint('BJJ deadline fired ${late.inMilliseconds} ms late');
  final live = BjjLive(
    db: db,
    sessionId: sessionId,
    clock: clock,
    heartRate: strapHeartRate,
    buzz: ({int times = 1}) {
      Feel.alert();
      return strapBuzz(times: times);
    },
  );
  strapOnPacket(clock.check);
  _running = live;
  _closeClock = clock.check;
  live.load();
  return live;
}

VoidCallback? _closeClock;

void _close() {
  final open = _running;
  if (open == null) return;
  if (_closeClock != null) strapOffPacket(_closeClock!);
  _closeClock = null;
  _running = null;
  liveSession.clear();
  open.dispose();
}

/// A live BJJ class: set the rounds, start on the gym's buzzer, log each round
/// in its rest.
class BjjScreen extends StatefulWidget {
  const BjjScreen({super.key, required this.sessionId});
  final int sessionId;

  @override
  State<BjjScreen> createState() => _BjjScreenState();
}

class _BjjScreenState extends State<BjjScreen> {
  BjjLive? _live;
  Timer? _redraw;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final live = _openLive(AppScope.dbOf(context), widget.sessionId);
      live.addListener(_changed);
      setState(() => _live = live);
    });
    // Only repaints the countdowns; the deadlines run on SessionClock.
    _redraw = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted && _live?.session != null) setState(() {});
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _redraw?.cancel();
    final live = _live;
    live?.removeListener(_changed);
    // Before round 1 nothing runs, so leaving ends it; a class in progress goes on.
    if (live != null && live.phase == BjjPhase.before && identical(live, _running)) _close();
    super.dispose();
  }

  Future<void> _finish() async {
    final live = _live;
    if (live == null) return;
    live.endRounds();
    final rolled = [
      for (final r in live.rounds)
        if (!r.satOut && r.end != null) (seconds: r.end! - r.start, effort: r.effort),
    ];
    final c = context.signal;
    final fromRounds = rolled.isEmpty
        ? 7
        : classEffortDefault(rounds: rolled, beforeRoundsSec: (live.x.roundsStart ?? live.startUtc) - live.startUtc).clamp(4, 10);
    double rpe = fromRounds.toDouble();
    final ok = await showSandSheet<bool>(
      context,
      (sheet) => StatefulBuilder(
        builder: (ctx, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How hard was the class?', style: SandType.title.copyWith(color: c.text)),
            if (rolled.isNotEmpty) Text('From your rounds: $fromRounds', style: SandType.footnote.copyWith(color: c.textSecondary)),
            const SizedBox(height: Gap.s16),
            EffortRow(from: 0, value: rpe.round(), onPick: (v) => set(() => rpe = v.toDouble())),
            const SizedBox(height: Gap.s16),
            SandButton('Save', color: c.sand, feel: Feel.commit, onTap: () => Navigator.of(sheet).pop(true)),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await live.settled();
    if (!mounted) return;
    final s = live.session!;
    await finishSession(AppScope.dbOf(context), widget.sessionId,
        rpe: rpe, end: s.endUtc == null ? appNow() : DateTime.fromMillisecondsSinceEpoch(s.endUtc! * 1000));
    _close();
    if (mounted) {
      Navigator.of(context).pushReplacement(SandRoute(fullscreenDialog: true, builder: (_) => BjjSummaryScreen(sessionId: widget.sessionId)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final live = _live;
    if (live == null || live.session == null) {
      return const SandLivePage(child: Align(alignment: Alignment.topLeft, child: BackLink()));
    }
    final sky = switch (live.phase) {
      BjjPhase.before || BjjPhase.ended => c.sand,
      BjjPhase.round => c.strain,
      BjjPhase.rest => c.recovery,
    };
    final Widget body = switch (live.phase) {
      BjjPhase.before => _Before(live: live, onFinish: _finish),
      BjjPhase.round => _Round(live: live, onFinish: _finish),
      BjjPhase.rest => _Rest(live: live, onFinish: _finish, onEndRounds: _finish),
      BjjPhase.ended => _Ended(live: live, onFinish: _finish, sessionId: widget.sessionId),
    };
    return SandLivePage(sky: sky, bottom: false, child: body);
  }
}

/// A page that fills the screen and scrolls only when it must; [bottom] sits
/// at the foot.
class _Frame extends StatelessWidget {
  const _Frame({required this.top, required this.children, this.bottom});
  final Widget top;
  final List<Widget> children;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            // The shell's floating tab bar stays up, so the foot clears it.
            padding: const EdgeInsets.fromLTRB(Gap.s16, 0, Gap.s16, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [top, ...children, if (bottom != null) ...[const Spacer(), const SizedBox(height: Gap.s12), bottom!]],
            ),
          ),
        ),
      ],
    );
  }
}

/// BJJ, "32 min on the mat · ● 124 bpm", and Finish.
class _TopLine extends StatelessWidget {
  const _TopLine({required this.live, required this.onFinish});
  final BjjLive live;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final nowSec = appNow().millisecondsSinceEpoch ~/ 1000;
    final mat = math.max(0, nowSec - live.startUtc) ~/ 60;
    final hr = live.hrNow;
    return SandLiveBar(
      title: 'BJJ',
      line: Text.rich(TextSpan(children: [
        TextSpan(text: '$mat min on the mat'),
        if (hr != null) ...[
          const TextSpan(text: ' · '),
          WidgetSpan(alignment: PlaceholderAlignment.middle, child: SandIcon(SandIcons.dot, size: 7, color: c.heart)),
          TextSpan(text: ' $hr bpm'),
        ],
      ])),
      trailing: SandButton('Finish', color: c.sand, kind: SandButtonKind.text, height: 44, expand: false, onTap: onFinish),
    );
  }
}

// ──────────────────────────────────────────────────────────── Before rounds

class _Before extends StatelessWidget {
  const _Before({required this.live, required this.onFinish});
  final BjjLive live;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final p = live.plan;
    final mins = planMinutes(p.count, p.roundSec, p.restSec);
    final ends = mins == null ? 'until you stop' : 'done about ${hhmm(appNow().add(Duration(minutes: mins)))}';
    return _Frame(
      top: _TopLine(live: live, onFinish: onFinish),
      bottom: StartRoundsButton(onTap: live.start),
      children: [
        RoundPlanHero(count: p.count, roundSec: p.roundSec, restSec: p.restSec),
        const SizedBox(height: 10),
        RoundTimeline(count: p.count, roundSec: p.roundSec, restSec: p.restSec, endsText: ends),
        const SizedBox(height: 10),
        PlanWheels(
          count: p.count,
          roundSec: p.roundSec,
          restSec: p.restSec,
          onChanged: (v) {
            if (v != live.plan) live.setPlan(v);
          },
        ),
        const SizedBox(height: 8),
        if (live.presets.isNotEmpty) PlanPresets(presets: live.presets, current: p, onPick: live.setPlan),
        const SizedBox(height: 8),
        GoalLine(text: live.goalLineText, onChange: live.cycleGoal),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────── Round

class _Round extends StatelessWidget {
  const _Round({required this.live, required this.onFinish});
  final BjjLive live;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final n = live.roundIndex;
    final of = live.plan.count == null ? '' : ' of ${live.plan.count}';
    final hr = live.hrNow;
    final points = live.hrLine();
    return _Frame(
      top: _TopLine(live: live, onFinish: onFinish),
      children: [
        RoundSegments(planned: live.segmentCount, done: live.doneCount, satOut: live.satOutParts, next: partIndex(n)),
        const SizedBox(height: 16),
        SandCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PhaseRing(secondsLeft: live.secondsLeft, secondsTotal: live.phaseTotal, rest: false, caption: 'left'),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Round $n$of', style: SandType.subhead.copyWith(color: c.strain)),
                        const SizedBox(height: 4),
                        Text.rich(
                          TextSpan(children: [
                            TextSpan(text: hr == null ? '–' : '$hr', style: SandType.display.copyWith(color: c.text, fontSize: 48)),
                            TextSpan(text: ' bpm', style: SandType.footnote.copyWith(color: c.textSecondary)),
                          ]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (points.where((p) => p.$2 != null).length >= 2)
                AreaLine(points: points, color: c.heart, height: 80, hint: '', unit: ' bpm')
              else
                const SizedBox(height: 80),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Button('End round early', onTap: live.endRoundEarly),
        const SizedBox(height: 12),
        _ClockRow(live: live),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────── Rest

class _Rest extends StatelessWidget {
  const _Rest({required this.live, required this.onFinish, required this.onEndRounds});
  final BjjLive live;
  final VoidCallback onFinish, onEndRounds;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final r = live.restRound;
    if (r == null) return const SizedBox.shrink();
    final n = r.n;
    final len = (r.end ?? r.start) - r.start;
    final peak = live.peakOf(r);
    final goal = live.goalTextFor(soFar: true);
    final next = live.nextText;
    final logged = r.logged;
    return _Frame(
      top: _TopLine(live: live, onFinish: onFinish),
      children: [
        RoundSegments(
          planned: live.segmentCount,
          done: live.doneCount,
          satOut: live.satOutParts,
          next: live.hasNext ? partIndex(live.rounds.last.n + 1) : null,
        ),
        const SizedBox(height: 16),
        SandCard(
          child: Row(
            children: [
              PhaseRing(secondsLeft: live.secondsLeft, secondsTotal: live.phaseTotal, rest: true, caption: 'rest left'),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Round $n done', style: SandType.subhead.copyWith(color: c.recovery)),
                    const SizedBox(height: 2),
                    Text('${len ~/ 60}:${(len % 60).toString().padLeft(2, '0')}${peak == null ? '' : ' · peak $peak'}',
                        style: SandType.footnote.copyWith(color: c.textSecondary)),
                    if (goal != null) ...[
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(children: _goalSpans(goal, c)),
                        style: SandType.footnote.copyWith(color: c.textSecondary),
                      ),
                    ],
                    if (next != null) ...[
                      const SizedBox(height: 2),
                      Text(next, style: SandType.footnote.copyWith(color: c.textSecondary)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        RestLog(
          round: n,
          usualGot: live.usualGot,
          usualCaught: live.usualCaught,
          got: r.counts('me'),
          caught: r.counts('them'),
          noSubs: r.subsLogged && r.subs.isEmpty,
          place: r.place,
          effort: r.effort,
          onSub: live.tapSub,
          onNoSubs: live.setNoSubs,
          onPlace: live.setPlace,
          onEffort: live.setEffort,
        ),
        const SizedBox(height: 12),
        if (live.hasNext || live.plan.count != null) ...[
          Row(
            children: [
              if (live.hasNext)
                Expanded(child: _Button(live.sitOutNext ? 'Sitting out' : 'Sit out next', on: live.sitOutNext, onTap: live.toggleSitOut)),
              if (live.hasNext && live.plan.count != null) const SizedBox(width: Gap.s8),
              if (live.plan.count != null) Expanded(child: _Button('+1 round', onTap: live.plusRound)),
            ],
          ),
          const SizedBox(height: Gap.s8),
        ],
        live.hasNext
            ? SandButton('Start now', color: c.strain, feel: Feel.choose, onTap: live.startNow)
            : SandButton('End rounds', color: c.strain, feel: Feel.choose, onTap: onEndRounds),
        const SizedBox(height: Gap.s8),
        _ClockRow(live: live, endRounds: live.hasNext ? onEndRounds : null, logged: logged),
      ],
    );
  }

  /// The part after "beat" in sand: "↓ 24 so far · beat 27".
  List<InlineSpan> _goalSpans(String text, SignalColors c) {
    final i = text.indexOf('beat');
    if (i < 0) return [TextSpan(text: text)];
    return [TextSpan(text: text.substring(0, i)), TextSpan(text: text.substring(i), style: SandType.footnote.copyWith(color: c.sand))];
  }
}

/// Clock −5 s · Clock +5 s · End rounds.
class _ClockRow extends StatelessWidget {
  const _ClockRow({required this.live, this.endRounds, this.logged = false});
  final BjjLive live;
  final VoidCallback? endRounds;
  final bool logged;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    Widget quiet(String t, VoidCallback? f) => Expanded(
      child: SandButton(t, color: c.textTertiary, kind: SandButtonKind.text, height: 40, onTap: f),
    );
    return Row(
      children: [
        quiet('Clock −5 s', () => live.shift(-5)),
        quiet('Clock +5 s', () => live.shift(5)),
        if (endRounds != null) quiet('End rounds', endRounds),
      ],
    );
  }
}

/// A secondary choice: tinted grey, or tinted sand when [on].
class _Button extends StatelessWidget {
  const _Button(this.label, {required this.onTap, this.on = false});
  final String label;
  final VoidCallback onTap;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandButton(
      label,
      color: on ? c.sand : c.text,
      kind: SandButtonKind.tinted,
      height: 48,
      feel: Feel.choose,
      onTap: onTap,
    );
  }
}

// ──────────────────────────────────────────────────────────── Ended

/// Until B05's recap: the rounds as they ran, and the way to finish.
class _Ended extends StatelessWidget {
  const _Ended({required this.live, required this.onFinish, required this.sessionId});
  final BjjLive live;
  final VoidCallback onFinish;
  final int sessionId;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final done = live.session?.endUtc != null;
    return _Frame(
      top: _TopLine(live: live, onFinish: onFinish),
      bottom: SandButton(
        done ? 'Open summary' : 'Finish class',
        color: c.sand,
        onTap: done
            ? () => Navigator.of(context).pushReplacement(SandRoute(fullscreenDialog: true, builder: (_) => BjjSummaryScreen(sessionId: sessionId)))
            : onFinish,
      ),
      children: [
        if (live.rounds.isNotEmpty)
          RoundSegments(planned: live.rounds.length, done: live.doneCount, satOut: live.satOutParts),
        const SizedBox(height: Gap.s24),
        Text('Rounds ended', style: SandType.title.copyWith(color: c.text)),
        const SizedBox(height: Gap.s4),
        Text('${live.rolledCount} rolled${live.satOutParts.isEmpty ? '' : ' · ${live.satOutParts.length} sat out'}',
            style: SandType.subhead.copyWith(color: c.textSecondary)),
      ],
    );
  }
}

/// A finished BJJ session: mat time, rounds with their heart rate, what
/// happened, techniques.
class BjjSummaryScreen extends StatelessWidget {
  const BjjSummaryScreen({super.key, required this.sessionId});
  final int sessionId;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    return FutureBuilder<(TrainingSessionRow?, Map<int, int>)>(
      future: () async {
        final s = await db.trainingSessionById(sessionId);
        final hr = <int, int>{};
        if (s?.endUtc != null) {
          for (final r in await db.strapSamplesBetween(s!.startUtc, s.endUtc! + 1)) {
            if (r.hr != null && r.hr! > 0) hr[r.tsEpoch] = r.hr!;
          }
        }
        return (s, hr);
      }(),
      builder: (context, snap) {
        final s = snap.data?.$1;
        if (s == null) return const ReadingPage(children: []);
        final hr = snap.data!.$2;
        final x = _extra(s);
        final rounds = _list(x, 'rounds');
        final techniques = _list(x, 'techniques');
        final mins = s.endUtc == null ? 0.0 : (s.endUtc! - s.startUtc) / 60;
        int count(String o) => rounds.where((r) => ((r['outcomes'] as List?) ?? const []).contains(o)).length;
        String roundHr(Map<String, Object?> r) {
          final v = [for (var t = r['start'] as int; t < (r['end'] as int); t++) if (hr[t] != null) hr[t]!];
          return v.isEmpty ? '–' : '${(v.reduce((a, b) => a + b) / v.length).round()} avg, ${v.reduce(math.max)} peak';
        }

        return ReadingPage(
          children: [
            ReadingHero(
              eyebrow: s.title,
              value: Quantity.of('${mins.round()}', 'min on the mat'),
              color: c.strain,
              story: '${rounds.length} rounds${s.rpe == null ? '' : ', effort ${s.rpe!.round()} of 10'}'
                  '${count('Submitted them') + count('Got submitted') == 0 ? '' : ', ${count('Submitted them')} submissions for, ${count('Got submitted')} against'}.',
            ),
            const SizedBox(height: Gap.s16),
            StatGrid([
              if (s.rpe != null) Stat('Session load', Quantity.of('${(s.rpe! * mins).round()}', 'AU'), c.strain, note: 'effort × minutes'),
              Stat('Rounds', Quantity.of('${rounds.length}'), c.strain),
              Stat('Submissions', Quantity.of('${count('Submitted them')}–${count('Got submitted')}'), c.sand, note: 'for–against'),
              Stat('Sweeps and passes', Quantity.of('${count('Sweep') + count('Pass')}'), c.sand),
            ]),
            if (s.endUtc != null) SessionHeart(start: s.startUtc, end: s.endUtc!, what: 'class'),
            if (rounds.isNotEmpty) ...[
              const SandSectionTitle('Rounds', top: Gap.s32),
              DataTableView(
                columns: [('Round', false), ('What happened', false), if (hr.isNotEmpty) ('Heart rate', true)],
                rows: [
                  for (final r in rounds)
                    [
                      '${r['n']}',
                      [...((r['outcomes'] as List?) ?? const []).cast<String>(), if ((r['submission'] as String?)?.isNotEmpty == true) r['submission'] as String].join(', '),
                      if (hr.isNotEmpty) roundHr(r),
                    ],
                ],
              ),
            ],
            if (techniques.isNotEmpty) ...[
              const SandSectionTitle('Techniques', top: Gap.s32),
              SandGroup(children: [
                for (final t in techniques)
                  SandRow(
                    title: t['name'] as String,
                    subtitle: [t['tag'], t['notes']].whereType<String>().where((x) => x.isNotEmpty).join(', '),
                    leading: SandIconDot(SandIcons.techniques, color: c.sand),
                  ),
              ]),
            ],
            const SizedBox(height: Gap.s32),
            sessionActions(
              context,
              onEdit: () => Navigator.of(context).push(SandRoute(settings: const RouteSettings(name: 'session'), builder: (_) => BjjScreen(sessionId: sessionId))),
              onDelete: () async {
                await db.deleteTrainingSession(sessionId);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}
