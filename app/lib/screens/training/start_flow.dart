import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show ActivityLabel;
import 'package:store/store.dart';

import '../../data/clock.dart';
import '../../data/database.dart';
import '../../data/tank.dart';
import '../../data/training.dart';
import '../../design/components.dart';
import '../../design/sand_icons.dart';
import '../../design/signal.dart';
import 'bjj_screen.dart';
import 'common.dart';
import 'run_screen.dart';
import 'session_screen.dart';
import '../../design/sand_motion_nav.dart' show SandRoute;

/// What a sport is called as a recognised activity, so logging a session
/// also teaches recognition (docs/metrics/42).
ActivityLabel labelForSport(String sport) => switch (sport) {
      'lift' => ActivityLabel.lift,
      'bjj' => ActivityLabel.bjj,
      'run' => ActivityLabel.run,
      'walk' => ActivityLabel.walk,
      'ride' => ActivityLabel.ride,
      'swim' => ActivityLabel.swim,
      'football' => ActivityLabel.football,
      _ => ActivityLabel.other,
    };

/// Start a session now, or log one for a detected activity ([bout]): today's
/// planned sessions first, then any sport.
Future<void> showStartSheet(BuildContext context, {LoadBout? bout}) async {
  final db = AppScope.dbOf(context);
  final day = bout?.start ?? appNow();
  // The sheet opens at once; today's plan fills in when loaded.
  final dueFuture = dueSessions(db, day);
  final c = context.signal;
  final picked = await showSandSheet<(PlannedSessionRow?, String)>(
    context,
    (sheet) => SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(bout == null ? 'Start a session' : 'Log what you did', style: SignalType.title.copyWith(color: c.text)),
          if (bout != null)
            Text('The strap\'s heart rate and Load for that time are attached.',
                style: SignalType.caption.copyWith(color: c.textSecondary)),
          const SizedBox(height: Space.md),
          FutureBuilder<List<DueSession>>(
            future: dueFuture,
            builder: (context, snap) {
              final due = snap.data ?? const <DueSession>[];
              if (due.isEmpty) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Planned', style: SignalType.caption.copyWith(color: c.textSecondary)),
                const SizedBox(height: Space.xs),
                for (final d in due)
                  LinkRow(
                    icon: sportIcon(d.session.sport),
                    title: d.session.name,
                    note: d.doneToday != null ? 'already logged today' : d.program.name,
                    onTap: () => Navigator.of(sheet).pop((d.session, d.session.sport)),
                  ),
                const SizedBox(height: Space.sm),
              ]);
            },
          ),
          Text('Any sport', style: SignalType.caption.copyWith(color: c.textSecondary)),
          const SizedBox(height: Space.sm),
          Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
            for (final e in kSports.entries)
              Choice(e.value, icon: sportIcon(e.key), selected: false, onTap: () => Navigator.of(sheet).pop((null, e.key))),
          ]),
        ],
      ),
    ),
  );
  if (picked == null || !context.mounted) return;
  final (planned, sport) = picked;
  if (bout == null) return startSport(context, sport, planned: planned);
  await labelBout(db, bout, labelForSport(sport));
  final id = await startSession(db, planned: planned, sport: sport, start: bout.start, end: bout.end);
  if (!context.mounted) return;
  Navigator.of(context).push(SandRoute(builder: (_) => SessionScreen(sessionId: id)));
}

/// Starts [sport] now, or [planned]'s session: live runs, walks and rides use
/// GPS, live BJJ the round timer, the rest a timed session. Pushes on the
/// Navigator of [context] (the + sheet and the start sheet both end here).
Future<void> startSport(BuildContext context, String sport, {PlannedSessionRow? planned}) async {
  final nav = Navigator.of(context);
  const live = RouteSettings(name: 'session');
  if (planned == null && (sport == 'run' || sport == 'walk' || sport == 'ride')) {
    nav.push(SandRoute(settings: live, builder: (_) => RunScreen(sport: sport)));
    return;
  }
  nav.push(SandRoute(settings: live, builder: (_) => StartingSession(db: AppScope.dbOf(context), sport: sport, planned: planned)));
}

/// A session's page from the moment it is tapped. Writing the new session
/// waits its turn behind anything else on the database, which on a first
/// start can be minutes of repairs, so the page comes first and fills in.
class StartingSession extends StatefulWidget {
  const StartingSession({super.key, required this.db, required this.sport, this.planned});
  final AppDatabase db;
  final String sport;
  final PlannedSessionRow? planned;

  @override
  State<StartingSession> createState() => _StartingSessionState();
}

class _StartingSessionState extends State<StartingSession> {
  int? _id;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    startSession(widget.db, planned: widget.planned, sport: widget.sport).then((id) {
      if (mounted) {
        setState(() => _id = id);
      } else {
        // Left before it began: nothing was logged, so nothing stays open.
        widget.db.deleteTrainingSession(id);
      }
    }, onError: (Object e) {
      debugPrint('session did not start: $e');
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final id = _id;
    if (id != null) return widget.sport == 'bjj' ? BjjScreen(sessionId: id) : SessionScreen(sessionId: id);
    final c = context.signal;
    return SignalPage(
      leading: const BackLink(),
      title: widget.planned?.name ?? kSports[widget.sport] ?? 'Session',
      children: [
        Text(_failed ? 'This session did not start. Go back and try again.' : 'Starting', style: SignalType.caption.copyWith(color: c.textSecondary)),
      ],
    );
  }
}

/// Icon for the start button.
const kStartIcon = SandIcons.start;
