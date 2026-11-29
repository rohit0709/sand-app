import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show Sex;
import 'package:store/store.dart';

import '../data/add_suggestion.dart';
import '../data/clock.dart';
import '../data/profile.dart';
import '../design/components.dart' show Segmented;
import '../design/sand_add.dart';
import '../design/sand_icons.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';

const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "Thu 15 Oct".
String noteDayName(DateTime d) => '${_wd[d.weekday - 1]} ${d.day} ${_mon[d.month - 1]}';

/// The tags a note may have: Period only when Body says female.
List<String> noteTagsFor(Sex? sex) => [for (final t in kNoteTags) if (t != 'Period' || sex == Sex.female) t];

/// The Note page of the + sheet (add-sheet.md §5.4): who it is for, the tags
/// (saved at once) and a line of text (the keyboard opens only on tapping it).
/// [day] is a past day Today is showing; then there is no choice of For.
class AddNotePage extends StatefulWidget {
  const AddNotePage({super.key, required this.db, this.day, this.initial, required this.onBack, required this.onDone});
  final AppDatabase db;
  final DateTime? day;

  /// Which note the page opens on; by the hour when null.
  final NoteFor? initial;
  final VoidCallback onBack;

  /// The toast's words and what Undo does.
  final void Function(String toast, Future<void> Function() undo) onDone;

  @override
  State<AddNotePage> createState() => _AddNotePageState();
}

class _AddNotePageState extends State<AddNotePage> {
  late NoteFor _for = widget.day != null ? NoteFor.day : (widget.initial ?? (appNow().hour < 12 ? NoteFor.night : NoteFor.day));
  Set<String> _tags = {};
  final _text = TextEditingController();
  final _first = <NoteFor, DayNoteRow?>{};
  bool _loaded = false;

  /// A night belongs to the day it ended on, so Last night is today's key.
  String get _key => dayKey(widget.day ?? appNow());

  @override
  void initState() {
    super.initState();
    _open(_for);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _open(NoteFor which) async {
    final row = await widget.db.dayNote(_key, which);
    if (!mounted) return;
    _first.putIfAbsent(which, () => row);
    setState(() {
      _for = which;
      _tags = {...?row?.tags};
      _text.text = row?.note ?? '';
      _loaded = true;
    });
  }

  Future<void> _save() => widget.db.saveDayNote(_key, _for, _tags, _text.text);

  void _toggle(String t) {
    setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t));
    _save();
  }

  Future<void> _done() async {
    await _save();
    final which = _for;
    final key = _key;
    final before = _first[which];
    final words = widget.day != null ? 'Noted for ${noteDayName(widget.day!)}' : (which == NoteFor.night ? 'Noted for last night' : 'Noted for today');
    widget.onDone(words, () => widget.db.saveDayNote(key, which, before?.tags ?? const {}, before?.note ?? ''));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return ValueListenableBuilder<ProfileData>(
      valueListenable: profile,
      builder: (context, p, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Back',
                child: SandPress(
                  onTap: widget.onBack,
                  child: SizedBox(width: 44, height: 44, child: SandIcon(SandIcons.back, size: 22, color: c.textSecondary)),
                ),
              ),
              Text(widget.day != null ? 'Note for ${noteDayName(widget.day!)}' : 'Note', style: SandType.title.copyWith(color: c.text)),
            ],
          ),
          const SizedBox(height: Gap.s12),
          if (widget.day == null) ...[
            Segmented(
              expand: true,
              options: const ['Today', 'Last night'],
              index: _for == NoteFor.day ? 0 : 1,
              onChanged: (i) => _open(i == 0 ? NoteFor.day : NoteFor.night),
            ),
            const SizedBox(height: Gap.s16),
          ],
          Opacity(
            opacity: _loaded ? 1 : 0,
            child: TagChips(tags: noteTagsFor(p.sex), selected: _tags, onToggle: _toggle),
          ),
          const SizedBox(height: Gap.s16),
          TextField(
            controller: _text,
            textInputAction: TextInputAction.done,
            style: SandType.body.copyWith(color: c.text),
            decoration: InputDecoration(
              hintText: 'Anything else',
              hintStyle: SandType.body.copyWith(color: c.textTertiary),
              filled: true,
              fillColor: c.surfaceRaised,
              contentPadding: const EdgeInsets.symmetric(horizontal: Gap.s16, vertical: Gap.s12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: Gap.s16),
          SandButton('Done', color: c.sand, onTap: _done, feel: Feel.commit),
        ],
      ),
    );
  }
}

/// Rebuilds with the notes on [day] ('YYYY-MM-DD') as they change.
class DayNotesBuilder extends StatefulWidget {
  const DayNotesBuilder({super.key, required this.db, required this.day, required this.builder});
  final AppDatabase db;
  final String day;
  final Widget Function(BuildContext context, List<DayNoteRow> notes) builder;

  @override
  State<DayNotesBuilder> createState() => _DayNotesBuilderState();
}

class _DayNotesBuilderState extends State<DayNotesBuilder> {
  late Stream<List<DayNoteRow>> _stream = widget.db.watchDayNotes(widget.day, widget.day);

  @override
  void didUpdateWidget(DayNotesBuilder old) {
    super.didUpdateWidget(old);
    if (old.day != widget.day || old.db != widget.db) _stream = widget.db.watchDayNotes(widget.day, widget.day);
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<List<DayNoteRow>>(stream: _stream, builder: (context, snap) => widget.builder(context, snap.data ?? const []));
}
