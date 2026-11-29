import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/devices/notifications.dart';
import 'package:training_os/devices/notify/engine.dart';
import 'package:training_os/devices/notify/notify_settings.dart';
import 'package:training_os/devices/notify/quiet_hours.dart';
import 'package:training_os/devices/strap_contact.dart';

void main() {
  bool defaults(String id) => NotifySettings.defaults[id] ?? false;
  bool all(String id) => true;
  final day = DateTime(2026, 10, 30); // a Friday

  NotifyInputs at(DateTime now, {
    bool Function(String)? enabled,
    bool connected = true,
    StrapContact? contact,
    double? pct,
    bool charging = false,
    double? drain = 2,
    DateTime? windDown,
    DateTime? inBedBy,
    bool sessionOpen = false,
    bool onScreen = false,
    MorningNews? morning,
    List<BoutNews> bouts = const [],
    bool? worn,
  }) =>
      NotifyInputs(
        now: now,
        enabled: enabled ?? defaults,
        paired: true,
        connected: connected,
        contact: contact ?? StrapContact(at: now, pct: pct, charging: charging),
        pct: connected ? pct : null,
        charging: charging,
        worn: worn,
        drainPerHour: drain,
        windDown: windDown,
        inBedBy: inBedBy,
        usualWake: DateTime(2026, 10, 31, 7),
        needSeconds: 7 * 3600 + 50 * 60,
        planLearned: true,
        sessionOpen: sessionOpen,
        onScreen: onScreen,
        morning: morning,
        bouts: bouts,
      );
  List<String> ids(NotifyPlan p) => [for (final (n, _) in p.schedule) n.id];
  SandNote note(NotifyPlan p, String id) => p.schedule.firstWhere((s) => s.$1.id == id).$1;
  DateTime? when(NotifyPlan p, String id) => p.schedule.firstWhere((s) => s.$1.id == id).$2;

  group('battery', () {
    test('N1: the battery will not last the night, so a reminder at wind-down − 60 min, withdrawn on charging', () {
      final mem = NotifyMemory();
      final wd = day.add(const Duration(hours: 22, minutes: 30));
      final p = decide(at(day.add(const Duration(hours: 18)), pct: 20, windDown: wd, inBedBy: wd.add(const Duration(minutes: 30))), mem);
      expect(ids(p), contains('N1'));
      expect(when(p, 'N1'), day.add(const Duration(hours: 21, minutes: 30)));
      expect(note(p, 'N1').body, 'About 7 h of battery left, not enough for tonight. Put the battery pack on now.');
      expect(note(p, 'N1').actions, [NoteAction.remindIn30]);
      expect(p.askPermission, isTrue, reason: 'the first N1 asks for permission');

      final later = decide(at(day.add(const Duration(hours: 19)), pct: 30, charging: true, windDown: wd), mem);
      expect(later.cancel, contains('N1'));
      expect(later.askPermission, isFalse);
    });

    test('N1 stays quiet when the battery will last', () {
      final wd = day.add(const Duration(hours: 22, minutes: 30));
      final p = decide(at(day.add(const Duration(hours: 18)), pct: 80, windDown: wd), NotifyMemory());
      expect(ids(p), isNot(contains('N1')));
    });

    test('N2 at 15 %: posted once per discharge, scheduled ahead before that', () {
      final mem = NotifyMemory();
      final noon = day.add(const Duration(hours: 12));
      // 25 % at 2 % an hour: 15 % at 17:00.
      var p = decide(at(noon, pct: 25), mem);
      expect(when(p, 'N2'), day.add(const Duration(hours: 17)));
      expect(note(p, 'N2').title, 'Strap battery at 15 %');

      p = decide(at(day.add(const Duration(hours: 17, minutes: 30)), pct: 12), mem);
      expect(ids(p), isNot(contains('N2')), reason: 'the scheduled one already showed for this discharge');
      expect(p.cancel, isNot(contains('N2')));
      // Charged, then low again: a new discharge.
      decide(at(day.add(const Duration(hours: 18)), pct: 50, charging: true), mem);
      p = decide(at(day.add(const Duration(hours: 20)), pct: 14), mem);
      expect(note(p, 'N2').title, 'Strap battery at 14 %');
      expect(when(p, 'N2'), isNull);
    });

    test('N3 and N4 are dead-man notifications from the last contact', () {
      final seen = day.add(const Duration(hours: 8, minutes: 24));
      final mem = NotifyMemory();
      // 3 % at 2 % an hour: flat about 09:54, so N3 at 10:24 and no N4.
      var p = decide(at(seen, pct: 3), mem);
      expect(when(p, 'N3'), day.add(const Duration(hours: 10, minutes: 24)));
      expect(note(p, 'N3').body, 'Last seen at 3 % at 08:24. Charge it so tonight is measured.');
      expect(ids(p), isNot(contains('N4')));

      // Plenty of battery: N4 six hours after the last contact, pushed back by the next.
      final mem2 = NotifyMemory();
      p = decide(at(seen, pct: 80), mem2);
      expect(when(p, 'N4'), day.add(const Duration(hours: 14, minutes: 24)));
      expect(note(p, 'N4').title, 'Strap not seen since 08:24');
      expect(note(p, 'N4').body, "It keeps recording while it's on your wrist. Bring your phone near it, or open SAND if it was closed.");
      final next = seen.add(const Duration(minutes: 5));
      p = decide(at(next, pct: 80), mem2);
      expect(when(p, 'N4'), day.add(const Duration(hours: 14, minutes: 29)));

      // Away, and the time came: it stays showing until the strap is back.
      final c = StrapContact(at: next, pct: 80);
      p = decide(at(day.add(const Duration(hours: 15)), connected: false, contact: c), mem2);
      expect([for (final s in p.schedule) "${s.$1.id} ${s.$2} ${s.$1.title}"], isEmpty);
      expect(p.cancel, isEmpty);
      p = decide(at(day.add(const Duration(hours: 16)), pct: 90), mem2);
      expect(p.cancel, isEmpty);
      expect(when(p, 'N4'), day.add(const Duration(hours: 22)), reason: 'replaced: the old one is withdrawn');
    });

    test('N4 due during quiet hours waits for the wake', () {
      final seen = day.add(const Duration(hours: 20));
      final p = decide(at(seen, pct: 90), NotifyMemory());
      expect(when(p, 'N4'), DateTime(2026, 10, 31, 7));
    });

    test('N7 only when switched on: connected, off the wrist, not charging, after in-bed + 30 min', () {
      final bed = day.add(const Duration(hours: 23));
      final now = bed.add(const Duration(minutes: 40));
      expect(ids(decide(at(now, pct: 70, worn: false, inBedBy: bed), NotifyMemory())), isNot(contains('N7')));
      final p = decide(at(now, pct: 70, worn: false, inBedBy: bed, enabled: all), NotifyMemory());
      expect(ids(p), contains('N7'));
      expect(when(p, 'N7'), isNull, reason: 'it fires at the start of quiet hours');
    });

    test('nothing about the strap when none is paired', () {
      final p = decide(
          NotifyInputs(now: day.add(const Duration(hours: 12)), enabled: all, contact: StrapContact(at: day, pct: 3)),
          NotifyMemory());
      expect(p.schedule.where((s) => s.$1.thread == 'strap'), isEmpty);
    });
  });

  group('day and activity', () {
    test('N10 at wind-down with the plan in words; withdrawn when a session opens', () {
      final mem = NotifyMemory();
      final wd = day.add(const Duration(hours: 22, minutes: 30));
      var p = decide(at(day.add(const Duration(hours: 18)), pct: 90, windDown: wd, inBedBy: wd.add(const Duration(minutes: 30))), mem);
      expect(when(p, 'N10'), wd);
      expect(note(p, 'N10').body, 'In bed by 23:00 puts tomorrow back near your usual. 7 h 50 m of sleep needed.');
      expect(note(p, 'N10').route, 'tonight');
      p = decide(at(day.add(const Duration(hours: 19)), pct: 90, windDown: wd, inBedBy: wd, sessionOpen: true), mem);
      expect(p.cancel, contains('N10'));
    });

    test('N9 after waking, passive, never inside quiet hours or with SAND on screen; N13 replaces it', () {
      final m = MorningNews(wake: day.add(const Duration(hours: 7)), title: 'Reserve 72 · Usual', body: 'Slept 7 h 40 m.');
      var p = decide(at(day.add(const Duration(hours: 7, minutes: 30)), pct: 90, morning: m), NotifyMemory());
      expect(note(p, 'morning').title, 'Reserve 72 · Usual');
      expect(note(p, 'morning').level, NoteLevel.passive);
      expect(p.askPermission, isTrue, reason: 'the first scored night asks for permission');
      p = decide(at(day.add(const Duration(hours: 7, minutes: 30)), pct: 90, morning: m, onScreen: true), NotifyMemory());
      expect(ids(p), isNot(contains('morning')));
      p = decide(at(day.add(const Duration(hours: 6, minutes: 30)), pct: 90, morning: m), NotifyMemory());
      expect(ids(p), isNot(contains('morning')), reason: 'before the usual wake is quiet hours');

      final ill = MorningNews(wake: m.wake, title: m.title, body: m.body, illness: true);
      p = decide(at(day.add(const Duration(hours: 8)), pct: 90, morning: ill, enabled: all), NotifyMemory());
      expect(note(p, 'morning').title, 'Your body may be fighting something');
    });

    test('N15 15 min after a bout ends, bouts close together as one, withdrawn on confirm', () {
      final mem = NotifyMemory();
      final run = BoutNews(
          id: 'b1', start: day.add(const Duration(hours: 17)), end: day.add(const Duration(hours: 17, minutes: 45)), label: 'run', loadPts: 18);
      var p = decide(at(day.add(const Duration(hours: 17, minutes: 59)), pct: 90, bouts: [run]), mem);
      expect(ids(p), isNot(contains('N15:b1')), reason: 'the end is not certain yet');
      p = decide(at(day.add(const Duration(hours: 18)), pct: 90, bouts: [run]), mem);
      expect(note(p, 'N15:b1').title, 'Looks like a 45 min run · 18 pts of Load');

      final walk = BoutNews(
          id: 'b2', start: day.add(const Duration(hours: 17, minutes: 50)), end: day.add(const Duration(hours: 18, minutes: 5)), label: 'walk');
      p = decide(at(day.add(const Duration(hours: 18, minutes: 20)), pct: 90, bouts: [run, walk]), mem);
      expect(note(p, 'N15:b1').title, '2 activities to confirm');

      final done = BoutNews(id: 'b1', start: run.start, end: run.end, label: 'run', confirmed: true);
      final doneWalk = BoutNews(id: 'b2', start: walk.start, end: walk.end, label: 'walk', confirmed: true);
      p = decide(at(day.add(const Duration(hours: 18, minutes: 30)), pct: 90, bouts: [done, doneWalk]), mem);
      expect(p.cancel, contains('N15:b1'));
    });

    test('at most three a day: a fourth is dropped, battery alerts excepted', () {
      final mem = NotifyMemory();
      BoutNews bout(int h) => BoutNews(
          id: 'h$h', start: day.add(Duration(hours: h)), end: day.add(Duration(hours: h, minutes: 30)), label: 'walk');
      final bouts = <BoutNews>[];
      for (final h in [9, 11, 13, 15]) {
        bouts.add(bout(h));
        decide(at(day.add(Duration(hours: h, minutes: 45)), pct: 90, bouts: bouts), mem);
      }
      final shown = mem.pending.keys.where((k) => k.startsWith('N15')).toList();
      expect(shown, ['N15:h9', 'N15:h11', 'N15:h13']);
      // Battery alerts still come.
      final p = decide(at(day.add(const Duration(hours: 16)), pct: 12, bouts: bouts), mem);
      expect(ids(p), contains('N2'));
    });

    test('switched off means never sent', () {
      final p = decide(at(day.add(const Duration(hours: 12)), pct: 12, enabled: (id) => id != 'N2'), NotifyMemory());
      expect(ids(p), isNot(contains('N2')));
    });
  });

  test('N11 says what the plan knows: the exercises, no invented minutes', () {
    final start = day.add(const Duration(hours: 18));
    NotifyPlan plan(int exercises) => decide(
        NotifyInputs(
          now: day.add(const Duration(hours: 12)),
          enabled: (id) => id == 'N11',
          paired: true,
          connected: true,
          contact: StrapContact(at: day.add(const Duration(hours: 12)), pct: 80, charging: false),
          planned: [PlannedNews(id: '7', name: 'Upper A', at: start, exercises: exercises)],
        ),
        NotifyMemory());
    final note6 = note(plan(6), 'N11:7');
    expect(note6.title, 'Upper A at 18:00');
    expect(note6.body, '6 exercises. Tap to start.');
    expect(when(plan(6), 'N11:7'), day.add(const Duration(hours: 17)));
    expect(note(plan(1), 'N11:7').body, '1 exercise. Tap to start.');
    expect(note(plan(0), 'N11:7').body, 'Tap to start.', reason: 'a class with nothing listed');
  });

  test('memory survives storage', () {
    final mem = NotifyMemory()..askedPermission = true;
    decide(at(day.add(const Duration(hours: 12)), pct: 12), mem);
    final back = NotifyMemory.fromJson(mem.toJson());
    expect(back.askedPermission, isTrue);
    expect(back.pending.keys, mem.pending.keys);
    expect(back.pending['N2']!.key, mem.pending['N2']!.key);
    expect(NotifyMemory.fromJson('{').pending, isEmpty);
  });

  test('quiet hours follow tonight\'s plan, 22:30–07:00 until it is learned', () {
    final q = QuietHours(now: day.add(const Duration(hours: 12)));
    expect(q.contains(day.add(const Duration(hours: 22, minutes: 29))), isFalse);
    expect(q.contains(day.add(const Duration(hours: 23))), isTrue);
    expect(q.release(day.add(const Duration(hours: 23))), DateTime(2026, 10, 31, 7));
    final planned = QuietHours(
        now: day.add(const Duration(hours: 12)), inBedBy: day.add(const Duration(hours: 23, minutes: 15)), usualWake: DateTime(2026, 10, 31, 6, 30));
    expect(planned.contains(day.add(const Duration(hours: 23))), isFalse);
    expect(planned.release(day.add(const Duration(hours: 23, minutes: 30))), DateTime(2026, 10, 31, 6, 30));
  });
}
