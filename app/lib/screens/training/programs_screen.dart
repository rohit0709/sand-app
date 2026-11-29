import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import '../../data/clock.dart';
import '../../data/database.dart';
import '../../data/exercises.dart';
import '../../data/training.dart';
import '../../data/program_import.dart';
import '../../design/components.dart' show BackLink, Segmented;
import '../../design/sand_icons.dart';
import '../../design/sand_motion_nav.dart' show SandRoute, SandToast;
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import 'common.dart' show showSandSheet, sportIcon;
import 'library_screen.dart';
import 'package:file_picker/file_picker.dart';
import '../../design/sand_live.dart' show SandField;

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Your programs, and the week ahead across all of them
/// (docs/areas/program-builder.md).
class ProgramsScreen extends StatelessWidget {
  const ProgramsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    return StreamBuilder<List<ProgramRow>>(
      stream: db.watchPrograms(),
      builder: (context, snap) {
        final programs = snap.data ?? const <ProgramRow>[];
        return SandPage(
          title: 'Programs',
          tone: Tone.activity,
          quietSky: true,
          leading: const BackLink(),
          children: [
            if (programs.isNotEmpty) ...[
              const SandSectionTitle('The week ahead', top: Gap.s16),
              const _WeekAhead(),
            ],
            SandSectionTitle('Your programs', top: programs.isEmpty ? Gap.s16 : Gap.s32),
            if (programs.isEmpty)
              Text(
                'A program is a goal with its sessions on a schedule: a strength block, a mobility routine, your BJJ '
                'classes. Several can run at once, and they share one week.',
                style: SandType.body.copyWith(color: c.textSecondary),
              )
            else
              SandGroup(children: [
                for (final p in programs)
                  SandRow(
                    leading: SandIconDot(p.fixed ? SandIcons.fixedProgram : SandIcons.program, color: c.strain, muted: !p.active),
                    title: p.name,
                    subtitle: [
                      if (p.goal.isNotEmpty) p.goal,
                      p.weeks == null ? 'open-ended' : '${p.weeks} weeks',
                      if (!p.active) 'paused',
                    ].join(', '),
                    onTap: () => Navigator.of(context).push(SandRoute(builder: (_) => ProgramEditor(programId: p.id))),
                  ),
              ]),
            const SizedBox(height: Gap.s16),
            SandButton('New program', color: c.sand, icon: SandIcons.add, feel: Feel.commit, onTap: () async {
              final id = await db.addProgram(name: 'New program', startDay: dayString(appNow()));
              if (context.mounted) {
                Navigator.of(context).push(SandRoute(builder: (_) => ProgramEditor(programId: id, fresh: true)));
              }
            }),
            const _ReadyToAdd(),
          ],
        );
      },
    );
  }
}

/// Programs ready to add in one tap (your own plans, built into the app),
/// and importing one from a file.
class _ReadyToAdd extends StatelessWidget {
  const _ReadyToAdd();

  Future<void> _add(BuildContext context, ProgramSpec spec) async {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    var start = spec.startDay == null ? DateTime(appNow().year, appNow().month, appNow().day) : parseDay(spec.startDay!);
    final ok = await showSandSheet<bool>(
      context,
      (sheet) => StatefulBuilder(
        builder: (ctx, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(spec.title, style: SandType.title.copyWith(color: c.text)),
            const SizedBox(height: Gap.s4),
            Text('${spec.sessionCount} sessions. Everything stays editable after adding.',
                style: SandType.subhead.copyWith(color: c.textSecondary)),
            const SizedBox(height: Gap.s8),
            SandRow(
              title: 'Week 1 starts',
              value: dayString(start),
              onTap: () async {
                final d = await showDatePicker(context: ctx, initialDate: start, firstDate: DateTime(2020), lastDate: DateTime(2100));
                if (d != null) set(() => start = d);
              },
            ),
            const SizedBox(height: Gap.s16),
            SandButton('Add', color: c.sand, icon: SandIcons.add, feel: Feel.commit, onTap: () => Navigator.of(sheet).pop(true)),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final ids = await importProgram(db, spec, startDay: dayString(start));
    if (context.mounted && ids.isNotEmpty) {
      SandToast.show(context, 'Added ${spec.title}');
    }
  }

  Future<void> _fromFile(BuildContext context) async {
    final picked = await FilePicker.pickFiles(dialogTitle: 'Choose a SAND program file', type: FileType.any);
    if (picked.isEmpty || !context.mounted) return;
    final bytes = await picked.first.xFile.readAsBytes();
    if (!context.mounted) return;
    final spec = ProgramSpec.parse(utf8.decode(bytes));
    if (spec == null) {
      SandToast.show(context, 'That file is not a SAND program.');
      return;
    }
    await _add(context, spec);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return FutureBuilder<List<ProgramSpec>>(
      future: bundledPrograms(),
      builder: (context, snap) {
        final specs = snap.data ?? const <ProgramSpec>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SandSectionTitle('Ready to add', top: Gap.s32),
            SandGroup(children: [
              for (final s in specs)
                // A plus instead of a chevron: the tap adds, it does not open a page.
                SandPress(
                  onTap: () => _add(context, s),
                  child: SandRow(
                    leading: SandIconDot(SandIcons.spreadsheet, color: c.sand),
                    title: s.title,
                    subtitle: '${s.sessionCount} sessions${s.startDay == null ? '' : ', from ${s.startDay}'}',
                    trailing: SandIcon(SandIcons.add, size: 18, color: c.sand),
                  ),
                ),
              SandRow(
                leading: SandIconDot(SandIcons.importFile, color: c.sand),
                title: 'Import from a file',
                subtitle: 'A SAND program file, e.g. made from your spreadsheet',
                onTap: () => _fromFile(context),
              ),
            ]),
          ],
        );
      },
    );
  }
}

class _WeekAhead extends StatelessWidget {
  const _WeekAhead();

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    final today = DateTime(appNow().year, appNow().month, appNow().day);
    return StreamBuilder(
      stream: db.watchAllPlannedSessions(),
      builder: (context, _) => FutureBuilder<List<(DateTime, List<DueSession>)>>(
        future: Future.wait([
          for (var k = 0; k < 7; k++)
            dueSessions(db, today.add(Duration(days: k))).then((d) => (today.add(Duration(days: k)), d)),
        ]),
        builder: (context, snap) {
          final days = snap.data ?? const [];
          return SandGroup(
            children: [
              for (final (d, due) in days)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gap.s12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 72,
                        child: Text(d == today ? 'Today' : '${_weekdays[d.weekday - 1]} ${d.day}',
                            style: SandType.subhead.copyWith(color: d == today ? c.text : c.textSecondary)),
                      ),
                      Expanded(
                        child: due.isEmpty
                            ? Text('Rest', style: SandType.subhead.copyWith(color: c.textTertiary))
                            : Wrap(spacing: Gap.s12, runSpacing: Gap.s4, children: [
                                for (final s in due)
                                  SandPress(
                                    onTap: () => Navigator.of(context)
                                        .push(SandRoute(builder: (_) => SessionEditor(sessionId: s.session.id))),
                                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                                      SandIcon(sportIcon(s.session.sport), size: 15, color: s.doneToday != null ? c.recovery : c.strain),
                                      const SizedBox(width: 6),
                                      Text(s.session.name, style: SandType.subhead.copyWith(color: c.text)),
                                    ]),
                                  ),
                              ]),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// A program: name, goal, start, length, and its sessions.
class ProgramEditor extends StatefulWidget {
  const ProgramEditor({super.key, required this.programId, this.fresh = false});
  final int programId;
  final bool fresh;

  @override
  State<ProgramEditor> createState() => _ProgramEditorState();
}

class _ProgramEditorState extends State<ProgramEditor> {
  final _name = TextEditingController();
  final _goal = TextEditingController();
  final _notes = TextEditingController();
  ProgramRow? _p;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final p = await AppScope.dbOf(context).programById(widget.programId);
    if (!mounted || p == null) return;
    setState(() {
      _p = p;
      if (_p == null || _name.text.isEmpty && !widget.fresh) _name.text = widget.fresh ? '' : p.name;
      if (_goal.text.isEmpty) _goal.text = p.goal;
      if (_notes.text.isEmpty) _notes.text = p.notes;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _goal.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save(ProgramsCompanion change) async {
    await AppScope.dbOf(context).updateProgram(change.copyWith(id: Value(widget.programId)));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    final p = _p;
    return SandPage(
      title: 'Program',
      tone: Tone.activity,
      quietSky: true,
      leading: const BackLink('Programs'),
      children: [
        if (p != null) ...[
          const SizedBox(height: Gap.s16),
          SandGroup(children: [
            _TextRow(
              controller: _name,
              label: 'Name',
              hint: 'e.g. Strength block, Shoulder mobility',
              onChanged: (v) => _save(ProgramsCompanion(name: Value(v.trim().isEmpty ? 'Program' : v.trim()))),
            ),
            _TextRow(
              controller: _goal,
              label: 'Goal',
              hint: 'e.g. more explosive, stronger squat',
              onChanged: (v) => _save(ProgramsCompanion(goal: Value(v.trim()))),
            ),
          ]),
          const SandSectionTitle('Schedule', top: Gap.s32),
          SandGroup(children: [
            SandRow(
              title: 'Starts',
              value: p.startDay,
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: parseDay(p.startDay),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (d != null) await _save(ProgramsCompanion(startDay: Value(dayString(d))));
              },
            ),
            SandRow(
              title: 'Length',
              trailing: _Stepper(
                value: p.weeks?.toDouble(),
                min: 0,
                width: 96,
                empty: 'Open',
                format: (v) => '${v.round()} wk',
                onChanged: (v) => _save(ProgramsCompanion(weeks: Value(v <= 0 ? null : v.round()))),
              ),
            ),
            _Toggle(
              title: 'A fixed commitment',
              note: 'Classes or matches you attend: planned around, counted in Load',
              value: p.fixed,
              onChanged: (v) => _save(ProgramsCompanion(fixed: Value(v))),
            ),
            _Toggle(
              title: 'Active',
              note: 'Paused programs leave your week',
              value: p.active,
              onChanged: (v) => _save(ProgramsCompanion(active: Value(v))),
            ),
          ]),
          const SandSectionTitle('Rules and notes', top: Gap.s32),
          SandGroup(children: [
            _TextRow(
              controller: _notes,
              hint: 'How the program works: rest times, RPE, what to do on a bad day',
              lines: 2,
              onChanged: (v) => _save(ProgramsCompanion(notes: Value(v))),
            ),
          ]),
          const SandSectionTitle('Sessions', top: Gap.s32),
          StreamBuilder<List<PlannedSessionRow>>(
            stream: db.watchSessionsOf(p.id),
            builder: (context, snap) {
              final sessions = snap.data ?? const <PlannedSessionRow>[];
              if (sessions.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: Gap.s16),
                child: SandGroup(children: [
                  for (final s in sessions)
                    SandRow(
                      leading: SandIconDot(sportIcon(s.sport), color: c.strain),
                      title: s.name,
                      subtitle: '${kSports[s.sport] ?? s.sport}, ${scheduleOf(s).describe()}',
                      onTap: () => Navigator.of(context).push(SandRoute(builder: (_) => SessionEditor(sessionId: s.id))),
                    ),
                ]),
              );
            },
          ),
          SandButton('Add a session', color: c.sand, kind: SandButtonKind.tinted, icon: SandIcons.add, onTap: () async {
            final n = (await db.sessionsOf(p.id)).length;
            final id = await db.addPlannedSession(PlannedSessionsCompanion.insert(
              programId: p.id,
              name: 'Session ${String.fromCharCode(65 + n)}',
              sport: 'lift',
              schedule: jsonEncode(const Schedule(kind: ScheduleKind.weekdays, days: [1, 4]).toJson()),
              position: Value(n),
            ));
            if (context.mounted) {
              Navigator.of(context).push(SandRoute(builder: (_) => SessionEditor(sessionId: id)));
            }
          }),
          const SizedBox(height: Gap.s32),
          SandButton('Duplicate program', color: c.sand, kind: SandButtonKind.text, height: 44, onTap: () async {
            final id = await duplicateProgram(db, p.id);
            if (context.mounted) {
              Navigator.of(context).pushReplacement(SandRoute(builder: (_) => ProgramEditor(programId: id)));
            }
          }),
          SandButton('Delete program', color: c.heart, kind: SandButtonKind.text, height: 44, onTap: () async {
            await db.deleteProgram(p.id);
            if (context.mounted) Navigator.of(context).pop();
          }),
        ],
      ],
    );
  }
}

/// A labelled text field as a row in a group: the label above, the text
/// where you type it, no box of its own.
class _TextRow extends StatelessWidget {
  const _TextRow({required this.controller, required this.hint, this.label, this.onChanged, this.lines = 1});
  final TextEditingController controller;
  final String hint;
  final String? label;
  final ValueChanged<String>? onChanged;

  /// More than one: a note that grows as you write.
  final int lines;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null) Text(label!, style: SandType.footnote.copyWith(color: c.textSecondary)),
          TextField(
            controller: controller,
            onChanged: onChanged,
            minLines: lines,
            maxLines: lines == 1 ? 1 : 12,
            textCapitalization: TextCapitalization.sentences,
            cursorColor: c.sand,
            style: SandType.body.copyWith(color: c.text),
            decoration: InputDecoration.collapsed(
              hintText: hint,
              hintStyle: SandType.body.copyWith(color: c.textTertiary),
            ),
          ),
        ],
      ),
    );
  }
}

/// A text field on a sheet, filled like the + sheet's note.
class _SheetField extends StatelessWidget {
  const _SheetField({required this.controller, required this.hint, this.onChanged});
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SandField(controller: controller, hint: hint, onChanged: onChanged);
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.title, this.note, required this.value, required this.onChanged});
  final String title;
  final String? note;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SandRow(
        title: title,
        subtitle: note,
        trailing: Switch.adaptive(value: value, activeTrackColor: context.signal.sand, onChanged: onChanged),
      );
}

/// − value +, for numbers in a row.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.onChanged,
    this.step = 1,
    this.min = 0,
    this.width = 72,
    this.format,
    this.empty = '–',
  });
  final double? value;
  final ValueChanged<double> onChanged;
  final double step;
  final double min;
  final double width;
  final String Function(double)? format;

  /// Shown when there is no value (a program's open length).
  final String empty;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final v = value ?? 0;
    String f(double x) => format?.call(x) ?? (x % 1 == 0 ? x.toStringAsFixed(0) : x.toStringAsFixed(1));
    Widget btn(IconData i, double d) => SandPress(
          feel: Feel.choose,
          onTap: () => onChanged((v + d).clamp(min, 100000).toDouble()),
          child: SizedBox(width: 36, height: 36, child: SandIcon(i, size: 15, color: c.textSecondary)),
        );
    return Container(
      decoration: ShapeDecoration(
        color: c.surfaceRaised,
        shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(36)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(SandIcons.remove, -step),
          SizedBox(
            width: width - 36,
            child: Text(value == null ? empty : f(v),
                textAlign: TextAlign.center, maxLines: 1, style: SandType.body.copyWith(color: c.text)),
          ),
          btn(SandIcons.add, step),
        ],
      ),
    );
  }
}

/// A chip that can be picked: outlined at rest, filled in ink when picked.
class _Chip extends StatelessWidget {
  const _Chip(this.label, {required this.selected, required this.onTap, this.icon, this.expand = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  /// Shares a row with its siblings (the weekdays), the label centred.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final fg = selected ? c.canvas : c.textSecondary;
    return SandPress(
      feel: Feel.choose,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: expand ? 0 : Gap.s12, vertical: Gap.s8),
        decoration: ShapeDecoration(
          color: selected ? c.sand : null,
          shape: StadiumBorder(side: BorderSide(color: selected ? c.sand : c.hairlineStrong)),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              SandIcon(icon, size: 14, color: fg),
              const SizedBox(width: Gap.s4),
            ],
            Text(label, maxLines: 1, style: SandType.subhead.copyWith(color: fg)),
          ],
        ),
      ),
    );
  }
}

/// Naming a free item. The sheet owns its field, so the text stays alive
/// while the sheet slides away.
class _AddItemSheet extends StatefulWidget {
  const _AddItemSheet();

  @override
  State<_AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<_AddItemSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Add an item', style: SandType.title.copyWith(color: c.text)),
        const SizedBox(height: Gap.s16),
        _SheetField(controller: _text, hint: 'e.g. Drilling, Sparring rounds, 5 km easy, Hip mobility flow'),
        const SizedBox(height: Gap.s16),
        SandButton('Add', color: c.sand, feel: Feel.commit, onTap: () => Navigator.of(context).pop(_text.text.trim())),
      ],
    );
  }
}

/// A planned session: sport, schedule, and what to do.
class SessionEditor extends StatefulWidget {
  const SessionEditor({super.key, required this.sessionId});
  final int sessionId;

  @override
  State<SessionEditor> createState() => _SessionEditorState();
}

class _SessionEditorState extends State<SessionEditor> {
  final _name = TextEditingController();
  PlannedSessionRow? _s;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final s = await AppScope.dbOf(context).plannedById(widget.sessionId);
    if (!mounted || s == null) return;
    setState(() {
      _s = s;
      if (_name.text.isEmpty) _name.text = s.name;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(PlannedSessionsCompanion change) async {
    await AppScope.dbOf(context).updatePlannedSession(change.copyWith(id: Value(widget.sessionId)));
    await _load();
  }

  Future<void> _setSchedule(Schedule s) => _save(PlannedSessionsCompanion(schedule: Value(jsonEncode(s.toJson()))));

  Future<void> _addExercise() async {
    final db = AppScope.dbOf(context);
    final picked = await Navigator.of(context).push<List<Exercise>>(SandRoute(
      builder: (ctx) => LibraryScreen(title: 'Add exercises', onPickMany: (e) => Navigator.of(ctx).pop(e)),
    ));
    if (picked == null || picked.isEmpty) return;
    var n = (await db.itemsOf(widget.sessionId)).length;
    // Sensible defaults (3 × 8, or last time's numbers); edit any of them later.
    for (final e in picked) {
      final last = await lastTime(db, e.id);
      await db.addPlannedItem(PlannedItemsCompanion.insert(
        sessionId: widget.sessionId,
        position: n++,
        exerciseId: Value(e.id),
        title: e.name,
        target: jsonEncode(Target(
          kind: TargetKind.sets,
          sets: 3,
          reps: last.isEmpty ? 8 : last.first.reps,
          kg: last.isEmpty ? null : last.first.kg,
          restSeconds: e.mechanic == 'isolation' ? 75 : 120,
        ).toJson()),
      ));
    }
  }

  Future<void> _addFree() async {
    final db = AppScope.dbOf(context);
    final title = await showSandSheet<String>(context, (sheet) => const _AddItemSheet());
    if (title == null || title.isEmpty) return;
    final n = (await db.itemsOf(widget.sessionId)).length;
    await db.addPlannedItem(PlannedItemsCompanion.insert(
      sessionId: widget.sessionId,
      position: n,
      title: title,
      target: jsonEncode(const Target(kind: TargetKind.done).toJson()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    final s = _s;
    if (s == null) {
      return const SandPage(title: 'Session', tone: Tone.activity, quietSky: true, leading: BackLink('Program'), children: []);
    }
    final sch = scheduleOf(s);
    return SandPage(
      title: 'Session',
      tone: Tone.activity,
      quietSky: true,
      leading: const BackLink('Program'),
      children: [
        const SizedBox(height: Gap.s16),
        SandGroup(children: [
          _TextRow(
            controller: _name,
            label: 'Name',
            hint: 'e.g. Lower strength, Explosive, Gi class',
            onChanged: (v) => _save(PlannedSessionsCompanion(name: Value(v.trim().isEmpty ? 'Session' : v.trim()))),
          ),
        ]),
        const SandSectionTitle('Sport', top: Gap.s32),
        Wrap(spacing: Gap.s8, runSpacing: Gap.s8, children: [
          for (final e in kSports.entries)
            _Chip(e.value, icon: sportIcon(e.key), selected: s.sport == e.key, onTap: () => _save(PlannedSessionsCompanion(sport: Value(e.key)))),
        ]),
        const SandSectionTitle('When', top: Gap.s32),
        Segmented(
          expand: true,
          options: const ['Weekdays', 'Per week', 'Every N days'],
          index: sch.kind.index,
          onChanged: (i) => _setSchedule(Schedule(kind: ScheduleKind.values[i], days: sch.days, times: sch.times, n: sch.n, at: sch.at)),
        ),
        const SizedBox(height: Gap.s16),
        if (sch.kind == ScheduleKind.weekdays) ...[
          Row(children: [
            for (var d = 1; d <= 7; d++) ...[
              if (d > 1) const SizedBox(width: Gap.s4),
              Expanded(
                child: _Chip(_weekdays[d - 1], expand: true, selected: sch.days.contains(d), onTap: () {
                  final days = [...sch.days];
                  days.contains(d) ? days.remove(d) : days.add(d);
                  _setSchedule(Schedule(kind: sch.kind, days: days..sort(), times: sch.times, n: sch.n, at: sch.at));
                }),
              ),
            ],
          ]),
          const SizedBox(height: Gap.s16),
        ],
        SandGroup(children: [
          if (sch.kind == ScheduleKind.perWeek)
            SandRow(
              title: 'Times a week',
              trailing: _Stepper(value: sch.times.toDouble(), min: 1, onChanged: (v) => _setSchedule(Schedule(kind: sch.kind, days: sch.days, times: v.round(), n: sch.n, at: sch.at))),
            ),
          if (sch.kind == ScheduleKind.everyNDays)
            SandRow(
              title: 'Every',
              trailing: _Stepper(
                value: sch.n.toDouble(),
                min: 1,
                width: 104,
                format: (v) => '${v.round()} days',
                onChanged: (v) => _setSchedule(Schedule(kind: sch.kind, days: sch.days, times: sch.times, n: v.round(), at: sch.at)),
              ),
            ),
          SandRow(
            title: 'Time',
            subtitle: 'For reminders and recognition',
            value: sch.at ?? 'Any time',
            onTap: () async {
              final now = TimeOfDay.now();
              final parts = sch.at?.split(':');
              final t = await showTimePicker(
                context: context,
                initialTime: parts == null ? now : TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
              );
              if (t != null) {
                await _setSchedule(Schedule(
                  kind: sch.kind, days: sch.days, times: sch.times, n: sch.n,
                  at: '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
                ));
              }
            },
          ),
        ]),
        const SandSectionTitle('What to do', top: Gap.s32),
        StreamBuilder<List<PlannedItemRow>>(
          stream: db.watchItemsOf(s.id),
          builder: (context, snap) {
            final items = snap.data ?? const <PlannedItemRow>[];
            if (items.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: Gap.s16),
              child: SandGroup(children: [
                for (final i in items)
                  SandRow(
                    leading: SandIconDot(i.exerciseId == null ? SandIcons.program : SandIcons.lift, color: c.strain),
                    title: i.title,
                    subtitle: _itemNote(i),
                    onTap: () => showSandSheet(context, (sheet) => ItemEditor(item: i)),
                  ),
              ]),
            );
          },
        ),
        Row(children: [
          Expanded(child: SandButton('Exercises', color: c.sand, kind: SandButtonKind.tinted, icon: SandIcons.add, onTap: _addExercise)),
          const SizedBox(width: Gap.s8),
          Expanded(child: SandButton('Other item', color: c.sand, kind: SandButtonKind.tinted, icon: SandIcons.add, onTap: _addFree)),
        ]),
        const SizedBox(height: Gap.s32),
        SandButton('Delete session', color: c.heart, kind: SandButtonKind.text, height: 44, onTap: () async {
          await db.deletePlannedSession(s.id);
          if (context.mounted) Navigator.of(context).pop();
        }),
      ],
    );
  }
}

/// Editing one target: kind and numbers.
class TargetForm extends StatelessWidget {
  const TargetForm({super.key, required this.target, required this.onChanged});
  final Target target;
  final ValueChanged<Target> onChanged;

  Target _with({TargetKind? kind, int? sets, int? reps, double? kg, int? seconds, double? meters, int? rounds, int? roundSeconds, int? restSeconds}) => Target(
        kind: kind ?? target.kind,
        sets: sets ?? target.sets,
        reps: reps ?? target.reps,
        kg: kg ?? target.kg,
        rpe: target.rpe,
        seconds: seconds ?? target.seconds,
        meters: meters ?? target.meters,
        rounds: rounds ?? target.rounds,
        roundSeconds: roundSeconds ?? target.roundSeconds,
        restSeconds: restSeconds ?? target.restSeconds,
        repsHigh: target.repsHigh,
        secondsHigh: target.secondsHigh,
        per: target.per,
        cue: target.cue,
      );

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final t = target;
    Widget row(String label, Widget control) => SandRow(title: label, trailing: control);
    final hold = t.kind == TargetKind.sets && t.reps == null && t.seconds != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(spacing: Gap.s8, runSpacing: Gap.s8, children: [
          for (final (k, l) in [
            (TargetKind.sets, 'Sets'),
            (TargetKind.time, 'Time'),
            (TargetKind.distance, 'Distance'),
            (TargetKind.rounds, 'Rounds'),
            (TargetKind.done, 'Just done'),
          ])
            _Chip(l, selected: t.kind == k, onTap: () => onChanged(_with(kind: k))),
        ]),
        const SizedBox(height: Gap.s8),
        ...switch (t.kind) {
          TargetKind.sets => [
              row('Sets', _Stepper(value: (t.sets ?? 3).toDouble(), min: 1, onChanged: (v) => onChanged(_with(sets: v.round())))),
              if (hold)
                row('Seconds each', _Stepper(value: t.seconds!.toDouble(), step: 5, min: 5, width: 88, onChanged: (v) => onChanged(_with(seconds: v.round()))))
              else
                row('Reps', _Stepper(value: (t.reps ?? 8).toDouble(), min: 1, onChanged: (v) => onChanged(_with(reps: v.round())))),
              if (!hold) row('Weight (kg)', _Stepper(value: t.kg, step: 2.5, width: 88, onChanged: (v) => onChanged(_with(kg: v)))),
              row('Rest (s)', _Stepper(value: (t.restSeconds ?? 120).toDouble(), step: 15, width: 88, onChanged: (v) => onChanged(_with(restSeconds: v.round())))),
            ],
          TargetKind.time => [
              row('Minutes', _Stepper(value: ((t.seconds ?? 600) / 60), min: 1, onChanged: (v) => onChanged(_with(seconds: (v * 60).round())))),
            ],
          TargetKind.distance => [
              row('Kilometres', _Stepper(value: (t.meters ?? 5000) / 1000, step: 0.5, onChanged: (v) => onChanged(_with(meters: v * 1000)))),
            ],
          TargetKind.rounds => [
              row('Rounds', _Stepper(value: (t.rounds ?? 5).toDouble(), min: 1, onChanged: (v) => onChanged(_with(rounds: v.round())))),
              row('Minutes each', _Stepper(value: (t.roundSeconds ?? 300) / 60, step: 0.5, min: 0.5, onChanged: (v) => onChanged(_with(roundSeconds: (v * 60).round())))),
              row('Rest (s)', _Stepper(value: (t.restSeconds ?? 60).toDouble(), step: 15, width: 88, onChanged: (v) => onChanged(_with(restSeconds: v.round())))),
            ],
          TargetKind.done => [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Gap.s8),
                child: Text('Ticked off when done.', style: SandType.subhead.copyWith(color: c.textSecondary)),
              ),
            ],
        },
        if (t.cue != null && t.cue!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Gap.s4),
            child: Text('Target: ${t.cue}${t.per == null ? '' : ', per ${t.per}'}', style: SandType.footnote.copyWith(color: c.textSecondary)),
          ),
      ],
    );
  }
}

/// An item: its tip, and either one target (with an optional progression)
/// or a target for each week of the plan. Everything is editable.
class ItemEditor extends StatefulWidget {
  const ItemEditor({super.key, required this.item});
  final PlannedItemRow item;

  @override
  State<ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<ItemEditor> {
  late Target _t = targetOf(widget.item);
  late Progression? _p = progressionOf(widget.item);
  late List<Target?>? _weeks = byWeekOf(widget.item);
  late final _tip = TextEditingController(text: widget.item.notes);

  @override
  void dispose() {
    _tip.dispose();
    super.dispose();
  }

  Future<void> _save() => AppScope.dbOf(context).updatePlannedItem(PlannedItemsCompanion(
        id: Value(widget.item.id),
        target: Value(jsonEncode(_t.toJson())),
        progression: Value(_p == null ? null : jsonEncode(_p!.toJson())),
        byWeek: Value(_weeks == null ? null : jsonEncode([for (final w in _weeks!) w?.toJson()])),
        notes: Value(_tip.text.trim()),
      ));

  void _set(Target t) {
    setState(() => _t = t);
    _save();
  }

  Future<void> _editWeek(int i) async {
    final c = context.signal;
    var t = _weeks![i] ?? _t;
    var off = _weeks![i] == null;
    await showSandSheet<void>(
      context,
      (sheet) => StatefulBuilder(
        builder: (ctx, set) => SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Week ${i + 1}', style: SandType.title.copyWith(color: c.text)),
              _Toggle(title: 'In this week', value: !off, onChanged: (v) => set(() => off = !v)),
              if (!off) TargetForm(target: t, onChanged: (x) => set(() => t = x)),
              const SizedBox(height: Gap.s16),
              SandButton('Save week ${i + 1}', color: c.sand, feel: Feel.commit, onTap: () => Navigator.of(sheet).pop()),
            ],
          ),
        ),
      ),
    );
    setState(() => _weeks![i] = off ? null : t);
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final weeks = _weeks;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.item.title, style: SandType.title.copyWith(color: c.text)),
          const SizedBox(height: Gap.s12),
          _SheetField(controller: _tip, hint: 'Coaching tip, shown while you do it (optional)', onChanged: (_) => _save()),
          const SizedBox(height: Gap.s16),
          Segmented(
            expand: true,
            options: const ['One target', 'Week by week'],
            index: weeks == null ? 0 : 1,
            onChanged: (i) {
              setState(() {
                if (i == 1 && _weeks == null) {
                  _weeks = List<Target?>.filled(12, _t);
                  _p = null;
                } else if (i == 0 && _weeks != null) {
                  _t = _weeks!.firstWhere((w) => w != null, orElse: () => _t) ?? _t;
                  _weeks = null;
                }
              });
              _save();
            },
          ),
          const SizedBox(height: Gap.s16),
          if (weeks == null) ...[
            TargetForm(target: _t, onChanged: _set),
            if (_t.kind != TargetKind.done) ...[
              const SandSectionTitle('Progression', top: Gap.s24),
              _Toggle(
                title: _p == null ? 'None: follow the target as it is' : _p!.describe(),
                value: _p != null,
                onChanged: (v) {
                  setState(() => _p = v
                      ? Progression(
                          what: switch (_t.kind) {
                            TargetKind.time => ProgressWhat.seconds,
                            TargetKind.distance => ProgressWhat.meters,
                            _ => ProgressWhat.kg,
                          },
                          step: switch (_t.kind) {
                            TargetKind.time => 60,
                            TargetKind.distance => 500,
                            _ => 2.5,
                          },
                        )
                      : null);
                  _save();
                },
              ),
              if (_p != null) ..._progression(c),
            ],
          ] else ...[
            Text('Tap a week to change it', style: SandType.footnote.copyWith(color: c.textSecondary)),
            for (var i = 0; i < weeks.length; i++)
              SandRow(
                title: 'Week ${i + 1}',
                value: weeks[i]?.describe() ?? 'not this week',
                valueColor: weeks[i] == null ? c.textTertiary : c.text,
                onTap: () => _editWeek(i),
              ),
            const SizedBox(height: Gap.s8),
            Row(children: [
              SandButton('Add a week', color: c.sand, kind: SandButtonKind.text, height: 36, expand: false, onTap: () {
                setState(() => _weeks = [..._weeks!, _weeks!.last]);
                _save();
              }),
              if (weeks.length > 1)
                SandButton('Remove the last week', color: c.textSecondary, kind: SandButtonKind.text, height: 36, expand: false, onTap: () {
                  setState(() => _weeks = _weeks!.sublist(0, _weeks!.length - 1));
                  _save();
                }),
            ]),
          ],
          const SizedBox(height: Gap.s24),
          SandButton('Remove', color: c.heart, kind: SandButtonKind.text, height: 44, onTap: () async {
            await AppScope.dbOf(context).deletePlannedItem(widget.item.id);
            if (context.mounted) Navigator.of(context).pop();
          }),
        ],
      ),
    );
  }

  List<Widget> _progression(SignalColors c) {
    Widget row(String label, Widget control) => SandRow(title: label, trailing: control);
    void set(Progression p) {
      setState(() => _p = p);
      _save();
    }

    final p = _p!;
    return [
      const SizedBox(height: Gap.s8),
      Wrap(spacing: Gap.s8, runSpacing: Gap.s8, children: [
        for (final w in ProgressWhat.values)
          _Chip(w.name, selected: p.what == w, onTap: () => set(Progression(what: w, step: p.step, everySessions: p.everySessions, onlyIfCompleted: p.onlyIfCompleted, deloadEvery: p.deloadEvery))),
      ]),
      const SizedBox(height: Gap.s8),
      row('Step', _Stepper(value: p.step, step: p.what == ProgressWhat.kg ? 1.25 : 1, min: -10000, width: 88,
          onChanged: (v) => set(Progression(what: p.what, step: v, everySessions: p.everySessions, onlyIfCompleted: p.onlyIfCompleted, deloadEvery: p.deloadEvery)))),
      row('Every (sessions)', _Stepper(value: p.everySessions.toDouble(), min: 1,
          onChanged: (v) => set(Progression(what: p.what, step: p.step, everySessions: v.round(), onlyIfCompleted: p.onlyIfCompleted, deloadEvery: p.deloadEvery)))),
      row('Deload every (0 = never)', _Stepper(value: (p.deloadEvery ?? 0).toDouble(),
          onChanged: (v) => set(Progression(what: p.what, step: p.step, everySessions: p.everySessions, onlyIfCompleted: p.onlyIfCompleted, deloadEvery: v <= 0 ? null : v.round())))),
      _Toggle(
        title: 'Only after completing every set',
        value: p.onlyIfCompleted,
        onChanged: (v) => set(Progression(what: p.what, step: p.step, everySessions: p.everySessions, onlyIfCompleted: v, deloadEvery: p.deloadEvery)),
      ),
    ];
  }
}

/// An item's line in the session editor: this week's target for a
/// week-by-week plan, else its target and progression.
String _itemNote(PlannedItemRow i) {
  final weeks = byWeekOf(i);
  if (weeks != null) {
    final shown = weeks.where((w) => w != null).length;
    final first = weeks.firstWhere((w) => w != null, orElse: () => null);
    return '${first?.describe() ?? 'done'}${shown == weeks.length ? '' : ', $shown of ${weeks.length} weeks'}, set week by week';
  }
  return [targetOf(i).describe(), if (progressionOf(i) != null) progressionOf(i)!.describe()].join(', ');
}
