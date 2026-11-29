import 'package:drift/drift.dart' show Value;
import 'package:flutter/cupertino.dart' show CupertinoDatePicker, CupertinoDatePickerMode, CupertinoTimerPicker, CupertinoTimerPickerMode;
import 'package:flutter/material.dart';
import 'package:store/store.dart';

import '../data/add_suggestion.dart' show ptsWord;
import '../data/clock.dart';
import '../data/tank.dart';
import '../data/training.dart';
import '../design/components.dart' show hoursMinutesLong;
import '../design/sand_icons.dart';
import '../design/sand_motion_nav.dart' show SandStep;
import '../design/sand_ui.dart';
import '../design/signal.dart';
import 'training/common.dart' show sportIcon;
import 'training/start_flow.dart' show labelForSport;

/// The 3 × 3 sport grid in its fixed order (add-sheet.md §5.2).
class SportGrid extends StatelessWidget {
  const SportGrid({super.key, required this.onPick});
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    Widget tile(MapEntry<String, String> e) => SandCard(
          onTap: () => onPick(e.key),
          padding: Gap.s12,
          tint: c.surfaceRaised,
          child: Semantics(
            button: true,
            label: e.value,
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SandIcon(sportIcon(e.key), size: 22, color: c.strain),
                const SizedBox(height: Gap.s4),
                Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: SandType.subhead.copyWith(color: c.text)),
              ],
            ),
          ),
        );
    return Column(
      children: [
        for (var r = 0; r < 3; r++) ...[
          if (r > 0) const SizedBox(height: Gap.s8),
          Row(
            children: [
              for (var k = 0; k < 3; k++) ...[
                if (k > 0) const SizedBox(width: Gap.s8),
                Expanded(child: tile(kSports.entries.elementAt(r * 3 + k))),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// What the flow added, for the toast.
typedef EarlierAdded = ({String words, int sessionId, String sport, Future<void> Function() undo});

/// "Yesterday 17:10–18:02 · 52 min · 21 pts" (§5.5 step 2).
String boutLine(LoadBout b, DateTime now) {
  String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  final today = DateTime(now.year, now.month, now.day);
  final days = today.difference(DateTime(b.start.year, b.start.month, b.start.day)).inDays;
  const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final day = days <= 0 ? 'Today' : (days == 1 ? 'Yesterday' : wd[b.start.weekday - 1]);
  return '$day ${hm(b.start)}–${hm(b.end)} · ${b.end.difference(b.start).inMinutes} min · ${ptsWord(b.points.round())}';
}

/// Unconfirmed activities the strap found in the last 36 h.
List<LoadBout> unconfirmedBouts(List<LoadBout> bouts, DateTime now) => [
      for (final b in bouts)
        if (b.needsAnswer && b.session == null && !b.end.isBefore(now.subtract(const Duration(hours: 36)))) b,
    ];

/// True when [start]–[end] needs the effort question: no strap, or the time
/// falls in a gap of the strap's record.
bool needsEffort({required bool hasStrap, required DateTime start, required DateTime end, required List<StrapGap> gaps}) =>
    !hasStrap || gaps.any((g) => g.start.isBefore(end) && g.end.isAfter(start));

DateTime _round15(DateTime t) => DateTime(t.year, t.month, t.day, t.hour, t.minute - t.minute % 15);

/// Done earlier (add-sheet.md §5.5): a sport, when, how hard (only without
/// heart data), then it is added. Nothing here makes a cost: a session without
/// heart data stays "not measured", and the effort is saved for the record.
class AddEarlierFlow extends StatefulWidget {
  const AddEarlierFlow({
    super.key,
    required this.db,
    required this.bouts,
    required this.hasStrap,
    this.day,
    this.gap,
    required this.onBack,
    required this.onAdded,
  });
  final AppDatabase db;
  final List<LoadBout> bouts;
  final bool hasStrap;

  /// A past day Today is showing: Started opens on it.
  final DateTime? day;

  /// The gap rule 5 named: Started opens at its start.
  final StrapGap? gap;
  final VoidCallback onBack;
  final void Function(EarlierAdded added) onAdded;

  @override
  State<AddEarlierFlow> createState() => _AddEarlierFlowState();
}

enum _Step { sport, when, how }

const _lengths = [30, 45, 60, 90];

class _AddEarlierFlowState extends State<AddEarlierFlow> {
  _Step _step = _Step.sport;
  bool _back = false;
  String _sport = 'lift';
  late DateTime _start = _initialStart();
  late int _minutes = _initialMinutes();
  bool _other = false;
  int? _effort;
  List<StrapGap> _gaps = const [];
  bool _adding = false;

  DateTime _initialStart() {
    final now = appNow();
    final gap = widget.gap;
    if (gap != null) return _round15(gap.start.isAfter(now) ? now : gap.start);
    final hourAgo = _round15(now.subtract(const Duration(hours: 1)));
    final d = widget.day;
    if (d == null) return hourAgo;
    return DateTime(d.year, d.month, d.day, hourAgo.hour, hourAgo.minute);
  }

  int _initialMinutes() {
    final gap = widget.gap;
    if (gap == null) return 60;
    final fit = [for (final m in _lengths) if (m <= gap.length.inMinutes) m];
    return fit.isEmpty ? 30 : fit.last;
  }

  @override
  void initState() {
    super.initState();
    final now = appNow();
    widget.db.gapsBetween(_start.subtract(const Duration(days: 2)).isBefore(now) ? _start.subtract(const Duration(days: 2)) : now, now).then((g) {
      if (mounted) setState(() => _gaps = g);
    });
  }

  void _go(_Step to) => setState(() {
        _back = to.index < _step.index;
        _step = to;
      });

  DateTime get _end {
    final now = appNow();
    final e = _start.add(Duration(minutes: _minutes));
    return e.isAfter(now) ? now : e;
  }

  bool get _asksEffort => needsEffort(hasStrap: widget.hasStrap, start: _start, end: _end, gaps: _gaps);

  String _clock(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// Adds the session. [bout] is a strap activity picked in When.
  Future<void> _add({LoadBout? bout}) async {
    if (_adding) return;
    _adding = true;
    final db = widget.db;
    final start = bout?.start ?? _start;
    final end = bout?.end ?? (_end.isAfter(_start) ? _end : _start.add(const Duration(minutes: 1)));
    if (bout != null) await labelBout(db, bout, labelForSport(_sport));
    final id = await startSession(db, sport: _sport, start: start, end: end);
    if (bout == null && _asksEffort && _effort != null) {
      await db.updateTrainingSession(TrainingSessionsCompanion(id: Value(id), rpe: Value(_effort!.toDouble())));
    }
    Feel.commit();
    final name = kSports[_sport] ?? 'Session';
    widget.onAdded((
      words: 'Added $name · ${_clock(start)}–${_clock(end)}${bout == null ? '' : ' · ${ptsWord(bout.points.round())}'}',
      sessionId: id,
      sport: _sport,
      undo: () => db.deleteTrainingSession(id),
    ));
  }

  @override
  Widget build(BuildContext context) => SandStep(
        step: _step,
        back: _back,
        child: switch (_step) {
          _Step.sport => _sportPage(context),
          _Step.when => _whenPage(context),
          _Step.how => _howPage(context),
        },
      );

  Widget _title(BuildContext context, String text, VoidCallback onBack) {
    final c = context.signal;
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Back',
          child: SandPress(
            onTap: onBack,
            child: SizedBox(width: 44, height: 44, child: SandIcon(SandIcons.back, size: 22, color: c.textSecondary)),
          ),
        ),
        Text(text, style: SandType.title.copyWith(color: c.text)),
      ],
    );
  }

  Widget _sportPage(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Done earlier', widget.onBack),
          const SizedBox(height: Gap.s12),
          SportGrid(onPick: (s) {
            _sport = s;
            _go(_Step.when);
          }),
        ],
      );

  Widget _chip(SignalColors c, String label, bool on, VoidCallback onTap) => Semantics(
        button: true,
        selected: on,
        label: label,
        excludeSemantics: true,
        child: SandPress(
          onTap: onTap,
          feel: Feel.choose,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: Gap.s16),
            decoration: ShapeDecoration(
              color: on ? c.strain.withValues(alpha: 0.14) : c.surfaceRaised,
              shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(44)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [Text(label, style: SandType.subhead.copyWith(color: on ? c.text : c.textSecondary))],
            ),
          ),
        ),
      );

  Widget _whenPage(BuildContext context) {
    final c = context.signal;
    final now = appNow();
    final found = widget.hasStrap ? unconfirmedBouts(widget.bouts, now) : const <LoadBout>[];
    final last = _asksEffort;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(context, 'When · ${kSports[_sport]}', () => _go(_Step.sport)),
        if (found.isNotEmpty) ...[
          const SizedBox(height: Gap.s8),
          Text('The strap found', style: SandType.footnote.copyWith(color: c.textSecondary)),
          const SizedBox(height: Gap.s8),
          for (final b in found) ...[
            SandCard(
              onTap: () => _add(bout: b),
              padding: Gap.s12,
              tint: c.surfaceRaised,
              child: Row(
                children: [
                  SandIcon(SandIcons.activity, size: 18, color: c.strain),
                  const SizedBox(width: Gap.s12),
                  Expanded(child: Text(boutLine(b, now), style: SandType.subhead.copyWith(color: c.text))),
                ],
              ),
            ),
            const SizedBox(height: Gap.s8),
          ],
          const SizedBox(height: Gap.s4),
          Text('Or something else', style: SandType.footnote.copyWith(color: c.textSecondary)),
        ],
        const SizedBox(height: Gap.s8),
        Text('Started', style: SandType.footnote.copyWith(color: c.textSecondary)),
        SizedBox(
          height: 132,
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.dateAndTime,
            use24hFormat: true,
            minuteInterval: 15,
            initialDateTime: _start,
            maximumDate: now,
            minimumDate: now.subtract(const Duration(days: 60)),
            onDateTimeChanged: (t) => setState(() => _start = t),
          ),
        ),
        Text('For', style: SandType.footnote.copyWith(color: c.textSecondary)),
        const SizedBox(height: Gap.s8),
        Wrap(
          spacing: Gap.s8,
          runSpacing: Gap.s8,
          children: [
            for (final m in _lengths) _chip(c, '$m min', !_other && _minutes == m, () => setState(() {
                  _other = false;
                  _minutes = m;
                })),
            _chip(c, _other ? hoursMinutesLong(_minutes.toDouble()) : 'Other', _other, () => setState(() => _other = true)),
          ],
        ),
        if (_other)
          SizedBox(
            height: 120,
            child: CupertinoTimerPicker(
              mode: CupertinoTimerPickerMode.hm,
              minuteInterval: 5,
              initialTimerDuration: Duration(minutes: _minutes),
              onTimerDurationChanged: (d) => setState(() => _minutes = d.inMinutes < 5 ? 5 : d.inMinutes),
            ),
          ),
        const SizedBox(height: Gap.s16),
        SandButton(last ? 'Next' : 'Add', color: c.strain, onTap: last ? () => _go(_Step.how) : _add, feel: last ? null : Feel.commit),
      ],
    );
  }

  Widget _howPage(BuildContext context) {
    final c = context.signal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(context, 'How hard was it?', () => _go(_Step.when)),
        const SizedBox(height: Gap.s4),
        Padding(
          padding: const EdgeInsets.only(left: Gap.s8),
          child: Text(
            'The strap has no heart rate for that time, so this is kept for your record and adds no Load.',
            style: SandType.footnote.copyWith(color: c.textSecondary),
          ),
        ),
        const SizedBox(height: Gap.s16),
        Wrap(
          spacing: Gap.s8,
          runSpacing: Gap.s8,
          children: [for (var i = 1; i <= 10; i++) _chip(c, '$i', _effort == i, () => setState(() => _effort = i))],
        ),
        const SizedBox(height: Gap.s16),
        SandButton('Add', color: c.strain, onTap: _effort == null ? null : _add, feel: Feel.commit),
      ],
    );
  }
}
