import 'package:flutter/foundation.dart';
import 'package:store/store.dart';

import 'tank.dart';
import 'today_data.dart' show AppTab;
import 'training.dart';

/// The day Today is showing when it is not today, for the sheets that start
/// on "the shown day" (docs/design/add-sheet.md §7). Null on the latest day.
/// Today sets it and clears it on going back to the latest day; read it only
/// for a sheet opened from Today.
final addDay = ValueNotifier<DateTime?>(null);

/// Why the sheet leads with a card (add-sheet.md §4), in the order they apply.
enum AddRule { openSession, confirmActivity, plannedDue, morningWeight, flatGap, dayNote }

/// The one card at the top of the + sheet.
class AddSuggestion {
  const AddSuggestion(this.rule, {required this.title, this.detail, required this.action, this.session, this.bout, this.due, this.gap, this.noteFor});
  final AddRule rule;
  final String title;
  final String? detail;
  final String action;

  /// What the action opens: the open session (1), the activity to confirm (2),
  /// the planned session to start (3) or the gap to fill (5).
  final TrainingSessionRow? session;
  final LoadBout? bout;
  final DueSession? due;
  final StrapGap? gap;

  /// What a note card is about: today, or last night (Sleep, before 12:00).
  final NoteFor? noteFor;
}

/// The rules in the order they are tried when the sheet opens from [from].
/// Sleep puts the note first, Nutrition the weight, and Activity leaves both
/// out.
List<AddRule> addRuleOrder(AppTab? from) {
  const base = [AddRule.openSession, AddRule.confirmActivity, AddRule.plannedDue, AddRule.morningWeight, AddRule.flatGap, AddRule.dayNote];
  return switch (from) {
    AppTab.activity => [AddRule.openSession, AddRule.confirmActivity, AddRule.plannedDue, AddRule.flatGap],
    AppTab.sleep => [AddRule.dayNote, ...base.where((r) => r != AddRule.dayNote)],
    AppTab.nutrition => [AddRule.morningWeight, ...base.where((r) => r != AddRule.morningWeight)],
    _ => base,
  };
}

/// The single most likely thing to add now, or null. Pure: [due] is today's
/// planned sessions, [bouts] today's detected activities, [gaps] today's strap
/// gaps, [sessions] today's logged sessions, [wake] when today's night ended,
/// [weights] the weigh-ins of the last 14 days, and [noteToday] /
/// [noteLastNight] whether those notes exist. [windDown] ends the window of an
/// untimed plan; [detailOf] words a planned session's second line.
AddSuggestion? addSuggestion({
  required DateTime now,
  AppTab? from,
  TrainingSessionRow? open,
  List<LoadBout> bouts = const [],
  List<DueSession> due = const [],
  List<StrapGap> gaps = const [],
  List<TrainingSessionRow> sessions = const [],
  DateTime? wake,
  List<WeightRow> weights = const [],
  bool noteToday = false,
  bool noteLastNight = false,
  DateTime? windDown,
  String? Function(DueSession)? detailOf,
}) {
  for (final rule in addRuleOrder(from)) {
    final s = switch (rule) {
      AddRule.openSession => _open(now, open),
      AddRule.confirmActivity => _confirm(now, bouts),
      AddRule.plannedDue => _planned(now, due, windDown, detailOf ?? (_) => null),
      AddRule.flatGap => _gap(gaps, sessions),
      AddRule.morningWeight => _weight(now, wake, weights),
      AddRule.dayNote => _note(now, from, windDown, noteToday, noteLastNight),
    };
    if (s != null) return s;
  }
  return null;
}

AddSuggestion? _open(DateTime now, TrainingSessionRow? open) {
  if (open == null) return null;
  final min = now.difference(DateTime.fromMillisecondsSinceEpoch(open.startUtc * 1000)).inMinutes;
  return AddSuggestion(AddRule.openSession, title: 'Back to ${open.title} · ${min < 1 ? 'just now' : '$min min'}', action: 'Open', session: open);
}

AddSuggestion? _confirm(DateTime now, List<LoadBout> bouts) {
  for (final b in bouts) {
    if (!b.needsAnswer || b.session != null || now.isBefore(b.endCertainAt)) continue;
    final min = b.end.difference(b.start).inMinutes;
    return AddSuggestion(AddRule.confirmActivity, title: 'Confirm a $min min activity · ${ptsWord(b.points.round())}', action: 'Confirm', bout: b);
  }
  return null;
}

/// "1 pt", "3 pts".
String ptsWord(int n) => '$n ${n == 1 ? 'pt' : 'pts'}';

String _two(int v) => v.toString().padLeft(2, '0');
String _clock(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

AddSuggestion? _planned(DateTime now, List<DueSession> due, DateTime? windDown, String? Function(DueSession) detailOf) {
  final end = windDown ?? DateTime(now.year, now.month, now.day, 21);
  for (final d in due) {
    if (d.doneToday != null) continue;
    final at = d.later ? null : scheduleOf(d.session).at?.split(':');
    final h = at == null || at.length != 2 ? null : int.tryParse(at[0]);
    final m = at == null || at.length != 2 ? null : int.tryParse(at[1]);
    final timed = h != null && m != null;
    final when = timed ? DateTime(now.year, now.month, now.day, h, m) : null;
    final ready = when != null ? !now.isBefore(when.subtract(const Duration(hours: 2))) : now.isBefore(end);
    if (!ready) continue;
    return AddSuggestion(
      AddRule.plannedDue,
      title: when == null ? d.session.name : '${d.session.name} · ${_clock(when)}',
      detail: detailOf(d),
      action: 'Start',
      due: d,
    );
  }
  return null;
}

AddSuggestion? _gap(List<StrapGap> gaps, List<TrainingSessionRow> sessions) {
  for (final g in gaps) {
    if (g.length <= const Duration(minutes: 30)) continue;
    final title = switch (g.cause) {
      GapCause.flat => g.confirmed ? 'While your strap was flat' : 'While your strap wasn\'t recording',
      GapCause.offWrist => 'While your strap was off your wrist',
      _ => null,
    };
    if (title == null) continue;
    final busy = sessions.any((s) {
      final a = DateTime.fromMillisecondsSinceEpoch(s.startUtc * 1000);
      final b = s.endUtc == null ? null : DateTime.fromMillisecondsSinceEpoch(s.endUtc! * 1000);
      return a.isBefore(g.end) && (b == null || b.isAfter(g.start));
    });
    if (busy) continue;
    return AddSuggestion(AddRule.flatGap, title: title, detail: '${_clock(g.start)}–${_clock(g.end)}. Add what you did.', action: 'Add', gap: g);
  }
  return null;
}

String _day(DateTime t) => const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][t.weekday - 1];

/// "76.4 kg · Tue", or "76.4 kg" for the profile's old value copied into the
/// log, which has no weigh-in day.
String weightLine(WeightRow w) =>
    w.carried ? '${w.kg.toStringAsFixed(1)} kg' : '${w.kg.toStringAsFixed(1)} kg · ${_day(DateTime.fromMillisecondsSinceEpoch(w.atUtc * 1000))}';

AddSuggestion? _weight(DateTime now, DateTime? wake, List<WeightRow> weights) {
  if (wake == null || now.isBefore(wake) || now.isAfter(wake.add(const Duration(hours: 3)))) return null;
  final midnight = DateTime(now.year, now.month, now.day);
  final real = [for (final w in weights) if (!w.carried) w];
  DateTime at(WeightRow w) => DateTime.fromMillisecondsSinceEpoch(w.atUtc * 1000);
  if (real.any((w) => !at(w).isBefore(midnight))) return null;
  final recent = [for (final w in real) if (!at(w).isBefore(now.subtract(const Duration(days: 14)))) w];
  if (recent.isEmpty) return null;
  final last = recent.reduce((a, b) => b.atUtc >= a.atUtc ? b : a);
  return AddSuggestion(
    AddRule.morningWeight,
    title: 'Morning weight',
    detail: 'Last ${last.kg.toStringAsFixed(1)} kg on ${_day(at(last))}',
    action: 'Log',
  );
}

/// The tags of a note, in the order the Note page shows them (add-sheet.md
/// §5.4). Period joins only when Body says female.
const kNoteTags = ['Sick', 'Injured', 'Alcohol', 'Late coffee', 'Late big meal', 'Travel', 'Stressed', 'Period'];

/// "Alcohol, late coffee": the tags in page order, then the line of text when
/// there are no tags.
String? noteLine(Set<String> tags, String text) {
  final ordered = [for (final t in kNoteTags) if (tags.contains(t)) t, for (final t in tags) if (!kNoteTags.contains(t)) t];
  if (ordered.isEmpty) return text.trim().isEmpty ? null : text.trim();
  return [ordered.first, for (final t in ordered.skip(1)) t[0].toLowerCase() + t.substring(1)].join(', ');
}

AddSuggestion? _note(DateTime now, AppTab? from, DateTime? windDown, bool noteToday, bool noteLastNight) {
  if (from == AppTab.sleep && now.hour < 12 && !noteLastNight) {
    return const AddSuggestion(
      AddRule.dayNote,
      title: 'A note on last night',
      detail: 'Alcohol or a late coffee?',
      action: 'Add',
      noteFor: NoteFor.night,
    );
  }
  if (noteToday) return null;
  final end = windDown ?? DateTime(now.year, now.month, now.day, 21);
  if (now.isBefore(end.subtract(const Duration(minutes: 90)))) return null;
  return const AddSuggestion(
    AddRule.dayNote,
    title: 'A note on today',
    detail: 'Anything that might show tonight?',
    action: 'Add',
    noteFor: NoteFor.day,
  );
}
