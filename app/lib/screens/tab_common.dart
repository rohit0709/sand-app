import 'dart:async';

import 'package:flutter/material.dart';

import '../data/clock.dart';
import '../data/database.dart';
import '../data/tank.dart';
import '../data/today_data.dart';
import '../data/training.dart';
import '../design/sand_day.dart';
import '../design/sand_motion_nav.dart' show SandPull, SandRoute, SandToast;
import '../design/sand_ui.dart' show PeriodHeader, SyncLine;
import '../design/signal.dart';
import 'training/bjj_screen.dart' show BjjScreen;
import 'training/run_screen.dart' show RunScreen;
import 'training/session_screen.dart' show SessionScreen;
import 'training/training_section.dart' show startPlanned;

/// The route name of a live session screen: the + hides while one is on top.
const kSessionRoute = 'session';

/// Pushes [page] on the current tab's stack; completes when it is popped.
/// A live session screen is named [kSessionRoute] unless [name] says otherwise.
Future<void> openPage(BuildContext context, Widget page, {String? name}) => Navigator.of(context).push<void>(SandRoute<void>(
      settings: RouteSettings(name: name ?? (page is SessionScreen || page is BjjScreen || page is RunScreen ? kSessionRoute : null)),
      builder: (_) => page,
    ));

/// The words a pull to sync puts in the header's second line (motion.md §5.9):
/// "Syncing" while it runs, "Synced just now" for a few seconds after, then
/// [builder] gets null and the header shows its own line again. There is no
/// figure until Platform's progress exists, so the bar has no fraction.
class PullSyncHeader extends StatefulWidget {
  const PullSyncHeader({super.key, required this.builder});

  final PeriodHeader Function(SyncLine? sync) builder;

  /// How long "Synced just now" stays.
  static const doneFor = Duration(seconds: 4);

  @override
  State<PullSyncHeader> createState() => _PullSyncHeaderState();
}

class _PullSyncHeaderState extends State<PullSyncHeader> {
  SyncLine? _line;
  Timer? _clear;

  @override
  void initState() {
    super.initState();
    SandPull.syncing.addListener(_changed);
  }

  void _changed() {
    _clear?.cancel();
    if (SandPull.syncing.value) {
      setState(() => _line = const SyncLine('Syncing', running: true));
    } else if (_line != null) {
      setState(() => _line = const SyncLine('Synced just now'));
      _clear = Timer(PullSyncHeader.doneFor, () {
        if (mounted) setState(() => _line = null);
      });
    }
  }

  @override
  void dispose() {
    SandPull.syncing.removeListener(_changed);
    _clear?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_line);
}

/// A Reading that follows today's data: rebuilt from the latest tank and
/// sleep picture whenever they change, so pull to sync on the Reading shows
/// what the sync brought. Use only for today; a past day stays as opened.
class LiveReading extends StatelessWidget {
  const LiveReading(this.page, {super.key});

  final Widget Function(TodayData today) page;

  @override
  Widget build(BuildContext context) => page(TodayScope.of(context));
}

/// What a tab says before there is a night and today's strap data.
class WaitingForData extends StatelessWidget {
  const WaitingForData(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: SignalType.body.copyWith(color: context.signal.textSecondary));
}

/// When a planned session is due today ("07:30" as a time), or null.
DateTime? plannedAt(DueSession d, DateTime now) {
  // Put off to later: no time holds it any more.
  if (d.later) return null;
  final at = scheduleOf(d.session).at;
  final p = at?.split(':');
  if (p == null || p.length != 2) return null;
  final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
  if (h == null || m == null) return null;
  return DateTime(now.year, now.month, now.day, h, m);
}

/// The first session not done that is still ahead (or has no time), and the
/// earliest not done whose time has passed.
({DueSession? next, DueSession? missed}) nextAndMissed(List<DueSession> due, DateTime now) {
  DueSession? next, missed;
  for (final d in due) {
    if (d.doneToday != null) continue;
    final at = plannedAt(d, now);
    if (at != null && at.isBefore(now)) {
      missed ??= d;
    } else {
      next ??= d;
    }
  }
  return (next: next, missed: missed);
}


/// The next session as a card, with a missed one under it; empty with neither.
/// The same card on Today and Activity.
Widget nextCardFor(
  BuildContext context, {
  required DueSession? next,
  required DueSession? missed,
  required double? usualCost,
  required TankToday? tank,
}) {
  final main = next ?? missed;
  if (main == null) return const SizedBox.shrink();
  final at = main.later ? null : scheduleOf(main.session).at;
  final db = AppScope.dbOf(context);
  final day = appNow();
  final m = missed;
  // Later keeps it today without a time; Skip drops it, with a moment to undo.
  Future<void> later() => changePlan(db, m!, day, PlanAction.later);
  Future<void> skip() async {
    await changePlan(db, m!, day, PlanAction.skip);
    if (!context.mounted) return;
    SandToast.show(context, 'Skipped ${m.session.name}.', actions: [('Undo', () => undoPlanChange(db, m, day))]);
  }

  return NextCard(
    when: next == null
        ? 'Not done yet'
        : main.later
        ? 'Next, later today'
        : (at == null ? 'Next, today' : 'Next · $at'),
    program: main.program.name,
    title: main.session.name,
    usualCost: usualCost,
    room: tank?.loadRoom,
    onStart: () => startPlanned(context, main),
    missed: m == null
        ? null
        : MissedSession(
            // Alone, the card already names it: the row just asks what to do.
            title: next == null ? 'Do it later, or skip it?' : m.session.name,
            planned: scheduleOf(m.session).at ?? '',
            onLater: later,
            onSkip: skip,
          ),
  );
}
