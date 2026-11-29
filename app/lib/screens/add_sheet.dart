import 'package:flutter/material.dart';
import 'package:store/store.dart';

import '../data/add_suggestion.dart';
import '../data/clock.dart';
import '../data/database.dart';
import '../data/plan_cost.dart';
import '../data/profile.dart';
import '../data/today_data.dart';
import '../data/tonight.dart';
import '../data/training.dart';
import '../design/sand_add.dart';
import '../design/sand_icons.dart';
import '../design/sand_motion_nav.dart';
import '../design/sand_parts.dart' show CompactRow;
import '../design/sand_ui.dart';
import '../design/signal.dart';
import 'activity_sheet.dart';
import 'add_earlier.dart';
import 'add_note.dart';
import 'add_weight.dart';
import 'places_screen.dart';
import 'profile_screen.dart';
import 'tab_common.dart';
import 'training/common.dart' show sportIcon;
import 'training/library_screen.dart';
import 'training/programs_screen.dart';
import 'training/start_flow.dart';
import 'training/training_section.dart' show sessionPage, startPlanned;

/// The + (docs/design/add-sheet.md): one sheet above the tab bar, opened from
/// any tab. [context] is the current tab's Navigator, so everything it
/// closes into and pushes onto is that tab. Note and Done earlier join as
/// their flows are built; nothing here is a placeholder.
Future<void> showAddSheet(BuildContext context, {AppTab? from}) =>
    showSandSheetRoute<void>(context, (sheet) => _AddSheet(tab: context, from: from));

enum _Page { home, session, weight, note, earlier }

class _Inputs {
  const _Inputs({required this.suggestion, required this.weight, required this.due, required this.costs, required this.dayNote, required this.day, required this.gapLine, required this.gap});
  final AddSuggestion? suggestion;
  final WeightRow? weight;

  /// The day's note (the shown day's, from Today) and that day when it is past.
  final DayNoteRow? dayNote;
  final DateTime? day;

  /// Done earlier's tile line on a gap day (rule 5's first line), and that gap.
  final String? gapLine;
  final StrapGap? gap;
  final List<DueSession> due;
  final Map<int, double?> costs;
}

class _AddSheet extends StatefulWidget {
  const _AddSheet({required this.tab, required this.from});
  final BuildContext tab;
  final AppTab? from;

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  _Page _page = _Page.home;
  NoteFor? _noteFor;
  StrapGap? _earlierGap;
  bool _back = false;
  Future<_Inputs>? _inputs;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _inputs ??= _load();
  }

  Future<_Inputs> _load() async {
    final db = AppScope.dbOf(context);
    final today = TodayScope.of(context);
    final now = appNow();
    final start = DateTime(now.year, now.month, now.day);
    final due = await dueSessions(db, now);
    final costs = {
      for (final d in due) d.session.id: await usualCost(db, plannedId: d.session.id, sport: d.session.sport),
    };
    final sessions = [
      for (final s in await db.allTrainingSessions())
        if (!DateTime.fromMillisecondsSinceEpoch(s.startUtc * 1000).isBefore(start)) s,
    ];
    final open = sessions.where((s) => s.endUtc == null).lastOrNull;
    final items = {for (final d in due) d.session.id: (await db.itemsOf(d.session.id)).length};
    final pic = today.picture;
    final weights = await db.weightsSince(now.subtract(const Duration(days: 14)));
    // Today's header sets addDay; it means nothing for a sheet from another tab.
    final shown = widget.from == AppTab.today ? addDay.value : null;
    final noteToday = await db.dayNote(dayKey(now), NoteFor.day);
    final noteNight = await db.dayNote(dayKey(now), NoteFor.night);
    final gaps = await db.gapsBetween(start, now);
    final gapRule = addSuggestion(now: now, from: AppTab.activity, gaps: gaps, sessions: sessions);
    final suggestion = addSuggestion(
      now: now,
      from: widget.from,
      open: open,
      bouts: today.tank?.bouts ?? const [],
      due: due,
      wake: pic == null ? null : DateTime.fromMillisecondsSinceEpoch(pic.last.wake * 1000),
      weights: weights,
      gaps: gaps,
      sessions: sessions,
      noteToday: noteToday != null,
      noteLastNight: noteNight != null,
      windDown: pic == null ? null : TonightPlan.of(pic, tank: today.tank).windDown,
      detailOf: (d) {
        final n = items[d.session.id] ?? 0;
        final cost = costs[d.session.id];
        final parts = [if (n > 0) '$n ${n == 1 ? 'exercise' : 'exercises'}', if (cost != null) 'about ${ptsWord(cost.round())}'];
        return parts.isEmpty ? null : parts.join(' · ');
      },
    );
    final shownNote = shown == null ? noteToday : await db.dayNote(dayKey(shown), NoteFor.day);
    return _Inputs(suggestion: suggestion, weight: await db.latestWeight(), due: due, costs: costs, dayNote: shownNote, day: shown, gapLine: gapRule?.title, gap: gapRule?.gap);
  }

  void _step(_Page to) => setState(() {
        _back = to == _Page.home;
        _page = to;
      });

  /// Closes the sheet, then runs [then] on the tab it was opened from.
  void _close(void Function(BuildContext tab) then) {
    Navigator.of(context).pop();
    if (widget.tab.mounted) then(widget.tab);
  }

  void _act(AddSuggestion s) {
    if (s.rule == AddRule.morningWeight) return _step(_Page.weight);
    if (s.rule == AddRule.flatGap) {
      _earlierGap = s.gap;
      return _step(_Page.earlier);
    }
    if (s.rule == AddRule.dayNote) {
      _noteFor = s.noteFor;
      return _step(_Page.note);
    }
    _close((tab) {
        switch (s.rule) {
          case AddRule.openSession:
            openPage(tab, sessionPage(s.session!));
          case AddRule.confirmActivity:
            showActivitySheet(tab, s.bout!);
          case AddRule.plannedDue:
            Feel.start();
            startPlanned(tab, s.due!);
          case AddRule.morningWeight || AddRule.flatGap || AddRule.dayNote:
            break;
        }
      });
  }

  /// Note done: the sheet closes and a toast on the tab offers the undo.
  void _noted(String words, Future<void> Function() undo) => _close((tab) {
        SandToast.show(tab, words, actions: [('Undo', undo)]);
      });

  /// Added earlier: the sheet closes and a toast offers Undo, and for a lift
  /// or a BJJ session its sets or rounds.
  void _added(AppDatabase db, EarlierAdded a) => _close((tab) {
        final more = switch (a.sport) { 'lift' => 'Add sets', 'bjj' => 'Add rounds', _ => null };
        SandToast.show(tab, a.words, actions: [
          ('Undo', a.undo),
          if (more != null)
            (
              more,
              () async {
                final row = (await db.allTrainingSessions()).where((x) => x.id == a.sessionId).firstOrNull;
                if (row != null && tab.mounted) openPage(tab, sessionPage(row));
              },
            ),
        ]);
      });

  /// Weight saved: the sheet closes and a toast on the tab offers the undo.
  void _weighed(AppDatabase db, int id, double kg) => _close((tab) {
        SandToast.show(tab, 'Saved ${kg.toStringAsFixed(1)} kg', actions: [('Undo', () => db.deleteWeight(id))]);
      });

  @override
  Widget build(BuildContext context) => SandStep(
        step: _page,
        back: _back,
        child: KeyedSubtree(
          key: ValueKey(_page),
          child: FutureBuilder<_Inputs>(
            future: _inputs,
            builder: (context, snap) => switch (_page) {
              _Page.home => _home(context, snap.data),
              _Page.session => _session(context, snap.data),
              _Page.earlier => AddEarlierFlow(
                db: AppScope.dbOf(context),
                bouts: TodayScope.of(context).tank?.bouts ?? const [],
                hasStrap: TodayScope.of(context).hasStrap,
                day: snap.data?.day,
                gap: _earlierGap,
                onBack: () => _step(_Page.home),
                onAdded: (a) => _added(AppScope.dbOf(context), a),
              ),
              _Page.note => AddNotePage(
                db: AppScope.dbOf(context),
                day: snap.data?.day,
                initial: _noteFor,
                onBack: () => _step(_Page.home),
                onDone: _noted,
              ),
              _Page.weight => AddWeightPage(
                db: AppScope.dbOf(context),
                onBack: () => _step(_Page.home),
                onSaved: (id, kg) => _weighed(AppScope.dbOf(context), id, kg),
              ),
            },
          ),
        ),
      );

  Widget _home(BuildContext context, _Inputs? d) {
    final c = context.signal;
    final s = d?.suggestion;
    final w = d?.weight;
    final planned = d?.due.where((x) => x.doneToday == null).firstOrNull;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Add', style: SandType.title.copyWith(color: c.text)),
        const SizedBox(height: Gap.s16),
        if (s != null) ...[
          SuggestionCard(
            icon: switch (s.rule) {
              AddRule.confirmActivity => SandIcons.activity,
              AddRule.dayNote => SandIcons.edit,
              _ => SandIcons.start,
            },
            tint: c.strain,
            title: s.title,
            detail: s.detail,
            action: s.action,
            onAction: () => _act(s),
            rim: s.rule == AddRule.openSession,
          ),
          const SizedBox(height: Gap.s12),
        ],
        Row(
          children: [
            Expanded(
              child: AddTile(
                icon: SandIcons.start,
                hue: c.strain,
                title: 'Session',
                line: planned == null ? 'Any sport' : '${planned.session.name} planned',
                onTap: () => _step(_Page.session),
              ),
            ),
            const SizedBox(width: Gap.s12),
            Expanded(
              child: AddTile(
                icon: SandIcons.bodyWeight,
                hue: c.recovery,
                title: 'Weight',
                line: d == null ? ' ' : (w == null ? 'Not yet' : weightLine(w)),
                onTap: () => _step(_Page.weight),
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.s12),
        Row(
          children: [
            Expanded(
              child: AddTile(
                icon: SandIcons.edit,
                hue: c.sand,
                title: 'Note',
                line: d == null ? ' ' : (noteLine(d.dayNote?.tags ?? const {}, d.dayNote?.note ?? '') ?? 'How today went'),
                onTap: () => _step(_Page.note),
              ),
            ),
            const SizedBox(width: Gap.s12),
            Expanded(
              child: AddTile(
                icon: SandIcons.earlier,
                hue: c.strain,
                title: 'Done earlier',
                line: d == null ? ' ' : (d.gapLine ?? 'Strap off?'),
                onTap: () {
                  _earlierGap = null;
                  _step(_Page.earlier);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.s24),
        Text('Set up', style: SandType.footnote.copyWith(color: c.textSecondary)),
        const SizedBox(height: Gap.s8),
        Wrap(
          spacing: Gap.s16,
          runSpacing: Gap.s8,
          children: [
            _link(c, 'Programs', const ProgramsScreen()),
            _link(c, 'Places', const PlacesScreen()),
            _link(c, 'Library', const LibraryScreen()),
            ValueListenableBuilder<ProfileData>(
              valueListenable: profile,
              builder: (context, p, _) => p.complete ? const SizedBox.shrink() : _link(c, 'Your body', const ProfileScreen()),
            ),
          ],
        ),
      ],
    );
  }

  Widget _link(SignalColors c, String label, Widget page) => SandPress(
        onTap: () => _close((tab) => openPage(tab, page)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.s8),
          child: Text(label, style: SandType.subhead.copyWith(color: c.sand, fontWeight: FontWeight.w500)),
        ),
      );

  Widget _session(BuildContext context, _Inputs? d) {
    final c = context.signal;
    final due = d?.due ?? const <DueSession>[];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Semantics(
              button: true,
              label: 'Back',
              child: SandPress(
                onTap: () => _step(_Page.home),
                child: SizedBox(width: 44, height: 44, child: SandIcon(SandIcons.back, size: 22, color: c.textSecondary)),
              ),
            ),
            Text('Session', style: SandType.title.copyWith(color: c.text)),
          ],
        ),
        if (due.isNotEmpty) ...[
          const SizedBox(height: Gap.s8),
          Text('Planned today', style: SandType.footnote.copyWith(color: c.textSecondary)),
          const SizedBox(height: Gap.s8),
          for (final x in due) ...[
            CompactRow(
              icon: sportIcon(x.session.sport),
              tint: c.strain,
              title: x.session.name,
              detail: [
                if (!x.later && scheduleOf(x.session).at != null) scheduleOf(x.session).at!,
                if (d?.costs[x.session.id] != null) 'about ${ptsWord(d!.costs[x.session.id]!.round())}',
                if (x.doneToday != null) 'done',
              ].join(' · '),
              trailing: x.doneToday != null ? SandIcon(SandIcons.check, size: 18, color: c.recovery) : null,
              onTap: () => _close((tab) => startPlanned(tab, x)),
            ),
            const SizedBox(height: Gap.s8),
          ],
        ],
        const SizedBox(height: Gap.s8),
        Text('Any sport', style: SandType.footnote.copyWith(color: c.textSecondary)),
        const SizedBox(height: Gap.s8),
        SportGrid(onPick: (sport) => _close((tab) => startSport(tab, sport))),
      ],
    );
  }

}
