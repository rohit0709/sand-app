import 'package:flutter/material.dart';
import 'package:store/store.dart';

import '../../data/database.dart';
import '../../data/training.dart' show DueSession;
import 'bjj_screen.dart';
import 'run_screen.dart';
import 'session_screen.dart';
import 'start_flow.dart';
import '../../design/sand_motion_nav.dart' show SandRoute;

/// Opens a planned session: its summary when done today, the run screen for
/// GPS sports, otherwise a new live session.
Future<void> startPlanned(BuildContext context, DueSession d) async {
  void open(Widget w, {bool live = false}) => Navigator.of(context).push(SandRoute(
        settings: live ? const RouteSettings(name: 'session') : null,
        builder: (_) => w,
      ));
  if (d.doneToday != null) {
    open(sessionPage(d.doneToday!));
    return;
  }
  if (d.session.sport == 'run' || d.session.sport == 'walk' || d.session.sport == 'ride') {
    open(RunScreen(sport: d.session.sport, planned: d.session), live: true);
    return;
  }
  open(StartingSession(db: AppScope.dbOf(context), sport: d.session.sport, planned: d.session), live: true);
}

/// The right page for a logged session: still going, or its summary by sport.
Widget sessionPage(TrainingSessionRow s) {
  final live = s.endUtc == null;
  return switch (s.sport) {
    'run' || 'walk' || 'ride' when s.extra.contains('track') => RunSummaryScreen(sessionId: s.id),
    'bjj' => live ? BjjScreen(sessionId: s.id) : BjjSummaryScreen(sessionId: s.id),
    _ => live ? SessionScreen(sessionId: s.id) : SessionSummaryScreen(sessionId: s.id),
  };
}
