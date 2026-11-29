import 'dart:convert';

import '../../data/tank.dart' show kBoutEndCertain;
import '../battery_life.dart' show batteryLeftText;
import '../notifications.dart';
import '../strap_contact.dart';
import 'quiet_hours.dart';

// The notification engine's decisions (docs/design/data-gaps-and-notifications.md
// §4): which of N1–N17 should be pending or showing now, given what the
// strap, tonight's plan and today's numbers say. Pure: [decide] takes the
// inputs and the memory and returns what to schedule and withdraw; the
// service (notify_service.dart) gathers the inputs and applies the result.
// It reads Science's numbers and computes no metric of its own.

/// A detected bout, as the activity detector hands it over (spec S7).
class BoutNews {
  const BoutNews({
    required this.id,
    required this.start,
    this.end,
    this.endCertainAt,
    required this.label,
    this.loadPts,
    this.confirmed = false,
    this.startPrompt,
  });

  final String id;
  final DateTime start;

  /// Null while the bout is still under way.
  final DateTime? end;

  /// When the end is certain ([kBoutEndCertain] after it, S7).
  final DateTime? endCertainAt;

  /// Plain words for what it looks like: "run", "walk", "possible lift".
  final String label;
  final double? loadPts;
  final bool confirmed;

  /// While under way: `lift` or `bjj` once the detector is confident enough
  /// early enough to matter (N16), else null.
  final String? startPrompt;

  Duration get length => (end ?? start).difference(start);
}

/// This morning's scored night, for N9 (and N13), worded by App.
class MorningNews {
  const MorningNews({required this.wake, required this.title, required this.body, this.illness = false, this.illnessBody});

  /// When the night ended; one N9 per morning.
  final DateTime wake;

  /// "Reserve 72 · Usual" (or, while learning, "Slept 7 h 12 m · 93 % of time in bed").
  final String title;

  /// Today's sentence (or "Learning your normal: 4 of 7 nights.").
  final String body;

  /// Science's illness watch fired this morning (N13 replaces N9).
  final bool illness;
  final String? illnessBody;
}

/// A planned session with a time today (N11).
class PlannedNews {
  const PlannedNews({required this.id, required this.name, required this.at, required this.exercises});
  final String id;
  final String name;
  final DateTime at;
  final int exercises;
}

/// The strap came back after a long silence (N12), from the gaps record.
class BackNews {
  const BackNews({required this.from, required this.to, required this.flat});

  /// The silence: last contact before, first contact after.
  final DateTime from;
  final DateTime to;

  /// How much of it the strap was flat (no data).
  final Duration flat;
}

/// Everything [decide] looks at.
class NotifyInputs {
  const NotifyInputs({
    required this.now,
    required this.enabled,
    this.paired = false,
    this.connected = false,
    this.contact,
    this.pct,
    this.charging = false,
    this.worn,
    this.drainPerHour,
    this.windDown,
    this.inBedBy,
    this.usualWake,
    this.needSeconds,
    this.planLearned = false,
    this.sessionOpen = false,
    this.asleep = false,
    this.onScreen = false,
    this.stalledSince,
    this.failedDownloads = 0,
    this.morning,
    this.planned = const [],
    this.back,
    this.bouts = const [],
    this.loadToday,
    this.roomToday,
    this.todayOpenedAt,
    this.memoryDays,
  });

  final DateTime now;

  /// Whether a notification (by N-number) is switched on.
  final bool Function(String id) enabled;

  // ── Strap ──
  /// A strap is remembered and not disconnected on purpose.
  final bool paired;
  final bool connected;
  final StrapContact? contact;

  /// Battery now (when connected) and whether it is charging.
  final double? pct;
  final bool charging;
  final bool? worn;

  /// Measured drain, % per hour (BatteryLife.drainPerHour); null while learning.
  final double? drainPerHour;

  // ── Tonight (TonightPlan) ──
  final DateTime? windDown;
  final DateTime? inBedBy;
  final DateTime? usualWake;
  final double? needSeconds;
  final bool planLearned;

  // ── The day ──
  final bool sessionOpen;

  /// The strap says asleep now.
  final bool asleep;

  /// SAND is on screen.
  final bool onScreen;

  /// A download has made no progress since then while connected (N8).
  final DateTime? stalledSince;
  final int failedDownloads;
  final MorningNews? morning;
  final List<PlannedNews> planned;
  final BackNews? back;
  final List<BoutNews> bouts;
  final double? loadToday;
  final double? roomToday;
  final DateTime? todayOpenedAt;

  /// Days the strap holds before overwriting (P4); null until measured, and
  /// N6 waits for it.
  final double? memoryDays;
}

/// What has been sent, for the once-only rules, the daily limit and
/// withdrawal. Kept in SharedPreferences between runs.
class NotifyMemory {
  NotifyMemory({Map<String, Sent>? pending, Map<String, Shown>? shown, this.dischargeFrom, this.askedPermission = false})
      : pending = pending ?? {},
        shown = shown ?? {};

  /// Scheduled or showing, by notification id.
  final Map<String, Sent> pending;

  /// Keys that have shown (once-only rules, daily count), kept 14 days.
  final Map<String, Shown> shown;

  /// Unix seconds of the last time the strap was seen charging: N2 fires once
  /// per discharge.
  int? dischargeFrom;
  bool askedPermission;

  String toJson() => jsonEncode({
        'pending': {for (final e in pending.entries) e.key: e.value.toMap()},
        'shown': {for (final e in shown.entries) e.key: [e.value.at, e.value.counted ? 1 : 0]},
        'discharge': dischargeFrom,
        'asked': askedPermission,
      });

  static NotifyMemory fromJson(String? s) {
    if (s == null) return NotifyMemory();
    try {
      final j = jsonDecode(s) as Map<String, dynamic>;
      return NotifyMemory(
        pending: {
          for (final e in (j['pending'] as Map<String, dynamic>).entries) e.key: Sent.fromMap(e.value as Map<String, dynamic>),
        },
        shown: {
          for (final e in (j['shown'] as Map<String, dynamic>).entries)
            e.key: Shown((e.value as List)[0] as int, (e.value as List)[1] == 1),
        },
        dischargeFrom: j['discharge'] as int?,
        askedPermission: j['asked'] == true,
      );
    } catch (_) {
      return NotifyMemory();
    }
  }
}

class Sent {
  const Sent({required this.key, required this.sig, required this.at, required this.counted});
  final String key;
  final String sig;

  /// When it shows (or showed), unix seconds.
  final int at;
  final bool counted;

  Map<String, Object?> toMap() => {'key': key, 'sig': sig, 'at': at, 'counted': counted};
  static Sent fromMap(Map<String, dynamic> m) =>
      Sent(key: m['key'] as String, sig: m['sig'] as String, at: m['at'] as int, counted: m['counted'] == true);
}

class Shown {
  const Shown(this.at, this.counted);
  final int at;
  final bool counted;
}

/// What [decide] wants done.
class NotifyPlan {
  final List<(SandNote, DateTime?)> schedule = [];
  final List<String> cancel = [];

  /// The system permission prompt should be shown now (spec §4.3).
  bool askPermission = false;

  bool get isEmpty => schedule.isEmpty && cancel.isEmpty && !askPermission;
}

/// At most three a day from the list (§4.1, principle 3).
const kDailyLimit = 3;

/// Not counted towards the daily limit: battery and closed-app alerts.
const _uncounted = {'N1', 'N2', 'N3', 'N5'};

/// Scheduled ahead but unlikely to show (dead-man notifications pushed back
/// while all is well, and N14 while N15 may still take its bouts): they take
/// a place in the day's three only once they show.
const _noReserve = {'N4', 'N6', 'N14'};

const _strapThread = 'strap', _dayThread = 'day', _activityThread = 'activity';

/// How a candidate meets quiet hours.
enum _Quiet {
  /// Held to the wake time.
  hold,

  /// Dropped (N9 never fires inside them; N15's held bouts go to N14).
  drop,

  /// Not affected (N5; N7 fires at their start; N1 and N10 come before them).
  ignore,
}

class _Candidate {
  _Candidate(this.n, this.key, this.note, this.at, {this.quiet = _Quiet.hold});
  final String n;
  final String key;
  final SandNote note;

  /// When it should show; null = now.
  DateTime? at;
  final _Quiet quiet;
}

/// Decides what to schedule and withdraw. Updates [mem] as if the plan were
/// applied.
NotifyPlan decide(NotifyInputs i, NotifyMemory mem) {
  final now = i.now, nowS = _s(now);
  final quiet = QuietHours(inBedBy: i.inBedBy, usualWake: i.usualWake, now: now);
  final plan = NotifyPlan();

  // Anything due by now has shown.
  for (final e in mem.pending.entries) {
    if (e.value.at <= nowS) mem.shown.putIfAbsent(e.value.key, () => Shown(e.value.at, e.value.counted));
  }
  mem.shown.removeWhere((_, v) => v.at < nowS - 14 * 86400);
  if (i.charging) mem.dischargeFrom = nowS;

  final candidates = <_Candidate>[
    ..._battery(i, mem, quiet),
    ..._day(i, mem, quiet),
    ..._activity(i, mem, quiet),
  ];

  final desired = <String, _Candidate>{};
  final keep = <String>{};
  for (final c in candidates) {
    if (!i.enabled(c.n)) continue;
    final id = c.note.id;
    // Once only: a key that has shown stays as it is while still true.
    if (mem.shown.containsKey(c.key)) {
      if (mem.pending[id]?.key == c.key) keep.add(id);
      continue;
    }
    var at = c.at ?? now;
    if (at.isBefore(now)) at = now;
    // Whole minutes, so a time worked out again a little later is the same.
    if (at.isAfter(now)) at = DateTime.fromMillisecondsSinceEpoch((_s(at) + 59) ~/ 60 * 60000);
    switch (c.quiet) {
      case _Quiet.hold:
        at = quiet.release(at);
      case _Quiet.drop:
        if (quiet.contains(at)) continue;
      case _Quiet.ignore:
        break;
    }
    c.at = at;
    final counted = !_uncounted.contains(c.n);
    if (counted && mem.pending[id]?.key != c.key && _countOn(mem, at, except: id) >= kDailyLimit) continue;
    desired[id] = c;
  }

  // Withdraw what is no longer true.
  for (final id in mem.pending.keys.toList()) {
    if (desired.containsKey(id) || keep.contains(id)) continue;
    plan.cancel.add(id);
    mem.pending.remove(id);
  }
  for (final c in desired.values) {
    final id = c.note.id, sig = _sig(c.note), at = _s(c.at!);
    final was = mem.pending[id];
    if (was != null && was.key == c.key && was.sig == sig && (was.at == at || (was.at <= nowS && at <= nowS))) continue;
    plan.schedule.add((c.note, at <= nowS ? null : c.at));
    mem.pending[id] = Sent(key: c.key, sig: sig, at: at, counted: !_uncounted.contains(c.n));
  }

  // Permission at a moment that explains itself: the first scored night or
  // the first N1 (spec §4.3, owner's decision 4).
  if (!mem.askedPermission && (i.morning != null || desired.values.any((c) => c.n == 'N1'))) {
    mem.askedPermission = true;
    plan.askPermission = true;
  }
  return plan;
}

int _countOn(NotifyMemory mem, DateTime at, {required String except}) {
  final day = DateTime(at.year, at.month, at.day), from = _s(day), to = _s(DateTime(day.year, day.month, day.day + 1));
  final keys = <String>{
    for (final e in mem.shown.entries)
      if (e.value.counted && e.value.at >= from && e.value.at < to) e.key,
    for (final e in mem.pending.entries)
      if (e.key != except && e.value.counted && e.value.at >= from && e.value.at < to &&
          !_noReserve.contains(e.value.key.split('@').first))
        e.value.key,
  };
  return keys.length;
}

String _sig(SandNote n) => '${n.title}|${n.body}|${n.route}|${n.level.name}|${n.thread}';

int _s(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

// ── Strap and battery: N1–N4, N6–N8, N12 ─────────────────────────────────────

List<_Candidate> _battery(NotifyInputs i, NotifyMemory mem, QuietHours quiet) {
  final out = <_Candidate>[];
  if (!i.paired) return out;
  final now = i.now, c = i.contact, drain = i.drainPerHour;
  final wake = i.usualWake ?? _next(now, 7, 0);
  final windDown = i.windDown ?? _next(now, 22, 0);

  // N1 Charge before bed: at wind-down − 60 min, the battery will not last
  // until the usual wake + 2 h.
  final n1At = windDown.subtract(const Duration(minutes: 60));
  // Away from the strap, its battery is projected from the last contact.
  final charging = i.connected ? i.charging : c?.charging == true;
  final anchor = i.connected || c == null ? now : c.at;
  final pctAnchor = i.connected ? i.pct : c?.pct;
  final pct = pctAnchor == null || drain == null || anchor == now
      ? pctAnchor
      : pctAnchor - drain * now.difference(anchor).inSeconds / 3600;
  if (!charging && pct != null && pct > 0 && drain != null && drain > 0 && now.isBefore(windDown.add(const Duration(minutes: 30)))) {
    final at = n1At.isAfter(now) ? n1At : now;
    final leftAt = pct / drain - at.difference(now).inSeconds / 3600;
    final needed = wake.add(const Duration(hours: 2)).difference(at).inSeconds / 3600;
    if (leftAt > 0 && leftAt < needed && !quiet.contains(at)) {
      out.add(_Candidate('N1', 'N1@${_date(windDown)}', SandNote(
        id: 'N1',
        title: 'Charge your strap before bed',
        body: 'About ${batteryLeftText(leftAt)} of battery left, not enough for tonight. Put the battery pack on now.',
        thread: _strapThread,
        level: NoteLevel.active,
        route: 'strap',
        actions: const [NoteAction.remindIn30],
      ), at, quiet: _Quiet.ignore));
    }
  }

  // N2 Strap battery low: at 15 %, once per discharge; posted when seen,
  // scheduled ahead for the projected 15 % time. Skipped within 12 h of N1.
  final n1Recent = mem.shown.entries.any((e) => e.key.startsWith('N1@') && e.value.at >= _s(now) - 12 * 3600);
  if (!charging && pct != null && pct > 0 && !n1Recent) {
    final key = 'N2@${mem.dischargeFrom ?? 0}';
    if (pct <= 15) {
      out.add(_Candidate('N2', key, _n2(pct, drain == null ? null : pct / drain), null));
    } else if (drain != null && drain > 0) {
      final at = anchor.add(Duration(seconds: ((pctAnchor! - 15) / drain * 3600).round()));
      final released = quiet.release(at);
      final pctThen = 15 - drain * released.difference(at).inSeconds / 3600;
      if (pctThen > 1) out.add(_Candidate('N2', key, _n2(pctThen, pctThen / drain), released));
    }
  }

  // N3 Strap probably flat / N4 Strap not seen: dead-man notifications from
  // the last contact, pushed back on every contact.
  if (c != null) {
    final rate = drain;
    final left = c.charging == true || c.pct == null || rate == null || rate <= 0 ? null : c.pct! / rate;
    final flatAt = left == null ? null : c.at.add(Duration(seconds: (left * 3600).round()));
    final n3At = flatAt?.add(const Duration(minutes: 30));
    final n4At = c.at.add(const Duration(hours: 6));
    final stale = !i.connected;
    final seen = _seenText(c.at, now);
    if (n3At != null && (stale || n3At.isAfter(now))) {
      out.add(_Candidate('N3', 'N3@${_s(c.at)}', SandNote(
        id: 'N3',
        title: 'Your strap has probably run flat',
        body: 'Last seen at ${c.pct!.round()} % $seen. Charge it so tonight is measured.',
        thread: _strapThread,
        level: NoteLevel.active,
        route: 'strap',
      ), n3At));
    }
    if ((flatAt == null || flatAt.isAfter(n4At)) && (stale || n4At.isAfter(now))) {
      out.add(_Candidate('N4', 'N4@${_s(c.at)}', SandNote(
        id: 'N4',
        title: 'Strap not seen since ${_hm(c.at)}${_sameDay(c.at, n4At) ? '' : ' ${_weekday(c.at)}'}',
        body: "It keeps recording while it's on your wrist. Bring your phone near it, or open SAND if it was closed.",
        thread: _strapThread,
        level: NoteLevel.active,
        route: 'strap',
      ), n4At));
    }

    // N6 Strap memory filling: not downloaded for 70 % of what the strap
    // holds; at the usual wake + 1 h. Waits for P4's measurement.
    final mem6 = i.memoryDays;
    if (mem6 != null) {
      final due = c.at.add(Duration(minutes: (mem6 * 0.7 * 1440).round()));
      var at = DateTime(due.year, due.month, due.day, wake.hour + 1, wake.minute);
      if (at.isBefore(due)) at = at.add(const Duration(days: 1));
      final held = at.difference(c.at).inHours / 24;
      out.add(_Candidate('N6', 'N6@${_s(c.at)}', SandNote(
        id: 'N6',
        title: 'Open SAND to download your strap',
        body: 'It has held ${held.round()} days of data. It keeps about ${mem6.round()}, then the oldest is overwritten.',
        thread: _strapThread,
        level: NoteLevel.active,
        route: 'today',
      ), at));
    }
  }

  // N7 Strap off at bedtime: connected at in-bed + 30 min, not worn, not
  // charging. Once a night; the one allowed at the start of quiet hours.
  final bed = i.inBedBy;
  if (bed != null && i.connected && i.worn == false && !i.charging) {
    final from = bed.add(const Duration(minutes: 30));
    if (!now.isBefore(from) && now.isBefore(from.add(const Duration(hours: 2)))) {
      out.add(_Candidate('N7', 'N7@${_date(bed)}', const SandNote(
        id: 'N7',
        title: 'Your strap is off your wrist',
        body: 'Put it on so tonight is measured.',
        thread: _strapThread,
        level: NoteLevel.active,
        route: 'strap',
      ), null, quiet: _Quiet.ignore));
    }
  }

  // N8 Download stalled: no progress for 10 min while connected, or three
  // failures in a row; only when SAND is not on screen. Once a day.
  final stalled = i.stalledSince != null && now.difference(i.stalledSince!) >= const Duration(minutes: 10);
  if (!i.onScreen && (stalled || i.failedDownloads >= 3)) {
    out.add(_Candidate('N8', 'N8@${_date(now)}', const SandNote(
      id: 'N8',
      title: 'Download from your strap stalled',
      body: 'SAND will keep trying. If it stays stuck, open the Strap page.',
      thread: _strapThread,
      level: NoteLevel.active,
      route: 'strap',
    ), null));
  }

  // N12 Strap back: after a silence of 6 h or more, SAND not on screen.
  final b = i.back;
  if (b != null && !i.onScreen && b.to.difference(b.from) >= const Duration(hours: 6) &&
      now.difference(b.to) < const Duration(hours: 2)) {
    final flatDays = b.flat.inHours / 24;
    out.add(_Candidate('N12', 'N12@${_s(b.from)}', SandNote(
      id: 'N12',
      title: 'Your strap is back',
      body: flatDays >= 1
          ? 'It was flat for ${_days(flatDays)}; ${flatDays.round() == 1 ? 'that day has' : 'those days have'} no data.'
          : '${_span(b.to.difference(b.from))} downloaded. Everything is in.',
      thread: _strapThread,
      level: NoteLevel.passive,
      route: 'today',
    ), null));
  }
  return out;
}

SandNote _n2(double pct, double? hoursLeft) => SandNote(
      id: 'N2',
      title: 'Strap battery at ${pct.round()} %',
      body: hoursLeft == null ? 'Put the battery pack on.' : 'About ${batteryLeftText(hoursLeft)} left. Put the battery pack on.',
      thread: _strapThread,
      level: NoteLevel.active,
      route: 'strap',
      actions: const [NoteAction.remindIn30],
    );

// ── The day: N9–N11, N13, N17 ────────────────────────────────────────────────

List<_Candidate> _day(NotifyInputs i, NotifyMemory mem, QuietHours quiet) {
  final out = <_Candidate>[];
  final now = i.now;

  // N9 Morning Reserve (N13 Illness watch replaces it): after waking, SAND
  // not on screen, before 12:00. Passive.
  final m = i.morning;
  if (m != null && !i.onScreen && now.hour < 12 && _sameDay(m.wake, now)) {
    final ill = m.illness && i.enabled('N13');
    out.add(_Candidate(ill ? 'N13' : 'N9', '${ill ? 'N13' : 'N9'}@${_date(now)}', SandNote(
      id: 'morning',
      title: ill ? 'Your body may be fighting something' : m.title,
      body: ill
          ? (m.illnessBody ?? 'Resting heart rate, HRV and skin temperature are all off your normal. Keep today easy.')
          : m.body,
      thread: _dayThread,
      level: NoteLevel.passive,
      route: 'today',
    ), null, quiet: _Quiet.drop));
  }

  // N10 Wind down: at wind-down, unless a session is open or the strap says
  // asleep. Rescheduled whenever the plan changes.
  final wd = i.windDown, bed = i.inBedBy;
  if (wd != null && bed != null && wd.isAfter(now) && !i.sessionOpen && !i.asleep) {
    final need = i.needSeconds;
    out.add(_Candidate('N10', 'N10@${_date(wd)}', SandNote(
      id: 'N10',
      title: 'Wind down',
      body: [
        i.planLearned ? 'In bed by ${_hm(bed)} puts tomorrow back near your usual.' : 'In bed by ${_hm(bed)}.',
        if (need != null) '${_span(Duration(seconds: need.round()))} of sleep needed.',
      ].join(' '),
      thread: _dayThread,
      level: NoteLevel.active,
      route: 'tonight',
      actions: const [NoteAction.snooze15],
    ), wd, quiet: _Quiet.ignore));
  }

  // N11 Session reminder: 60 min before a planned session with a time.
  for (final p in i.planned) {
    final at = p.at.subtract(const Duration(minutes: 60));
    if (!p.at.isAfter(now) || i.sessionOpen) continue;
    out.add(_Candidate('N11', 'N11@${p.id}@${_date(p.at)}', SandNote(
      id: 'N11:${p.id}',
      title: '${p.name} at ${_hm(p.at)}',
      body: switch (p.exercises) {
        0 => 'Tap to start.',
        1 => '1 exercise. Tap to start.',
        final n => '$n exercises. Tap to start.',
      },
      thread: _dayThread,
      level: NoteLevel.active,
      route: 'session:${p.id}',
      actions: const [NoteAction.start],
    ), at));
  }

  // N17 Today's room used: once a day, until Today is opened after it.
  final load = i.loadToday, room = i.roomToday;
  final opened = i.todayOpenedAt;
  final key17 = 'N17@${_date(now)}';
  final shown17 = mem.shown[key17];
  final openedSince = opened != null && shown17 != null && _s(opened) >= shown17.at;
  if (load != null && room != null && room > 0 && load >= room && !openedSince) {
    out.add(_Candidate('N17', key17, SandNote(
      id: 'N17',
      title: "You've used today's room: ${room.round()} pts",
      body: "Anything more today digs into tomorrow's Reserve.",
      thread: _dayThread,
      level: NoteLevel.passive,
      route: 'today',
    ), null));
  }
  return out;
}

// ── Activity: N14–N16 ────────────────────────────────────────────────────────

List<_Candidate> _activity(NotifyInputs i, NotifyMemory mem, QuietHours quiet) {
  final out = <_Candidate>[];
  final now = i.now;
  final open = [for (final b in i.bouts) if (!b.confirmed) b];

  // N15 Activity detected: ended, the end certain, not confirmed. Bouts
  // ending close together are one notification. Quiet hours and the daily
  // limit send them to N14 instead.
  final due = [
    for (final b in open)
      if (b.end != null && !now.isBefore(b.endCertainAt ?? b.end!.add(kBoutEndCertain))) b,
  ]..sort((a, b) => a.end!.compareTo(b.end!));
  final groups = <List<BoutNews>>[];
  for (final b in due) {
    if (groups.isNotEmpty && b.end!.difference(groups.last.last.end!) <= const Duration(minutes: 30)) {
      groups.last.add(b);
    } else {
      groups.add([b]);
    }
  }
  for (final g in groups) {
    final one = g.length == 1 ? g.single : null;
    final pts = one?.loadPts;
    out.add(_Candidate('N15', 'N15@${g.map((b) => b.id).join('+')}', SandNote(
      id: 'N15:${g.first.id}',
      title: one == null
          ? '${g.length} activities to confirm'
          : 'Looks like a ${_span(one.length)} ${one.label}${pts == null ? '' : ' · ${pts.round()} pts of Load'}',
      body: 'Tap to confirm or change it.',
      thread: _activityThread,
      level: NoteLevel.passive,
      route: 'activity',
    ), null, quiet: _Quiet.drop));
  }

  // N14 Evening check: leftovers whose N15 never showed, at wind-down − 90 min.
  final wd = i.windDown;
  final leftover = [
    for (final b in due)
      if (!mem.shown.keys.any((k) => k.startsWith('N15@') && k.substring(4).split('+').contains(b.id))) b,
  ];
  if (wd != null && leftover.isNotEmpty) {
    final at = wd.subtract(const Duration(minutes: 90));
    if (!now.isAfter(wd)) {
      final names = [for (final b in leftover.take(3)) b.label.startsWith('possible') ? 'a ${b.label}' : 'a ${_span(b.length)} ${b.label}'];
      out.add(_Candidate('N14', 'N14@${_date(wd)}', SandNote(
        id: 'N14',
        title: leftover.length == 1 ? '1 thing to check' : '${leftover.length} things to check',
        body: '${_capital(_and(names))}. Tap to confirm.',
        thread: _activityThread,
        level: NoteLevel.passive,
        route: 'activity',
      ), at));
    }
  }

  // N16 Session start prompt: a lift or BJJ under way and no session open.
  for (final b in open) {
    final sport = b.startPrompt;
    if (b.end != null || sport == null || i.sessionOpen) continue;
    final bjj = sport == 'bjj';
    out.add(_Candidate('N16', 'N16@${b.id}', SandNote(
      id: 'N16',
      title: bjj ? 'Looks like you started BJJ' : 'Looks like you started a lift',
      body: bjj ? 'Start the session to time your rounds.' : 'Start the session to log your sets.',
      thread: _activityThread,
      level: NoteLevel.active,
      route: 'session:new:$sport',
      actions: const [NoteAction.start],
    ), null, quiet: _Quiet.drop));
  }
  return out;
}

// ── Words ────────────────────────────────────────────────────────────────────

DateTime _next(DateTime now, int h, int m) {
  final t = DateTime(now.year, now.month, now.day, h, m);
  return t.isAfter(now) ? t : t.add(const Duration(days: 1));
}

String _date(DateTime t) => '${t.year}-${t.month}-${t.day}';
bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
String _two(int v) => v.toString().padLeft(2, '0');
String _hm(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
String _weekday(DateTime t) => 'on ${_weekdays[t.weekday - 1]}';

/// "at 08:24", or "on Monday at 08:24" when it was not today.
String _seenText(DateTime at, DateTime now) => _sameDay(at, now) ? 'at ${_hm(at)}' : '${_weekday(at)} at ${_hm(at)}';

/// "7 h 50 m", "45 min", "3 days".
String _span(Duration d) {
  if (d.inHours >= 36) return _days(d.inHours / 24);
  if (d.inMinutes < 60) return '${d.inMinutes} min';
  final m = d.inMinutes % 60;
  return m == 0 ? '${d.inHours} h' : '${d.inHours} h $m m';
}

String _days(double d) => d.round() <= 1 ? '1 day' : '${d.round()} days';

String _and(List<String> l) => l.length <= 1 ? l.join() : '${l.sublist(0, l.length - 1).join(', ')} and ${l.last}';
String _capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
