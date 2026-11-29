import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:training_os/data/bjj.dart';
import 'package:training_os/data/bjj_live.dart';
import 'package:training_os/data/live_session.dart';
import 'package:training_os/data/training.dart';
import 'package:training_os/devices/session_clock.dart';

/// A class on a fake clock: [advance] moves time and lets the deadlines fire.
class _Class {
  _Class(this.db, this.id, this.t0) : t = t0 {
    clock = SessionClock(now: () => t);
    live = BjjLive(
      db: db,
      sessionId: id,
      clock: clock,
      now: () => t,
      buzz: ({int times = 1}) async => buzzes.add((t.difference(t0).inSeconds, times)),
      publishToLockScreen: true,
    );
  }

  final AppDatabase db;
  final int id;
  final DateTime t0;
  DateTime t;
  late final SessionClock clock;
  late final BjjLive live;
  final buzzes = <(int, int)>[];

  /// Seconds after the start.
  int get at => t.difference(t0).inSeconds;

  void advance(int seconds) {
    // One second at a time, so every deadline fires at its own moment.
    for (var i = 0; i < seconds; i++) {
      t = t.add(const Duration(seconds: 1));
      for (var k = 0; k < 4; k++) {
        clock.check();
      }
    }
  }
}

Future<_Class> _start(WidgetTester tester, AppDatabase db, {int rounds = 3, int roundSec = 180, int restSec = 30}) async {
  final t0 = DateTime(2026, 10, 19, 18, 30);
  final id = (await tester.runAsync(() => startSession(db, sport: 'bjj', start: t0)))!;
  final c = _Class(db, id, t0);
  await tester.runAsync(() => c.live.load());
  c.live.setPlan((count: rounds, roundSec: roundSec, restSec: restSec));
  c.t = t0.add(const Duration(minutes: 30)); // mat time before rounds
  c.live.start();
  return c;
}

Future<BjjExtra> _stored(WidgetTester tester, _Class c) async {
  await tester.runAsync(() => c.live.settled());
  final row = await tester.runAsync(() => c.db.trainingSessionById(c.id));
  return BjjExtra.fromRow(row!);
}

void main() {
  tearDown(liveSession.clear);

  test('rounds are numbered 1-based in storage and 0-based in the parts', () {
    expect(partIndex(1), 0);
    expect(roundNumber(0), 1);
    expect(roundNumber(partIndex(5)), 5);
  });

  testWidgets('3 × 3:00 with 0:30 rest, sitting out round 2: exact starts and ends', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = await _start(tester, db);
    final base = c.at; // 1800 s: round 1 starts here
    expect(c.live.phase, BjjPhase.round);
    expect(c.buzzes, [(base, 1)]);

    c.advance(180); // round 1 ends
    expect(c.live.phase, BjjPhase.rest);
    expect(c.buzzes.last, (base + 180, 2));
    expect(c.live.restStep, 'subs');
    c.live.toggleSitOut();
    expect(c.live.sitOutNext, isTrue);

    c.advance(30); // rest 1 over: round 2 is sat out
    expect(c.live.phase, BjjPhase.rest);
    expect(c.live.sitOutNext, isFalse);
    expect(c.live.satOutParts, {1});
    expect(c.live.roundIndex, 1, reason: 'the round just finished is still round 1');

    c.advance(180 + 30); // the sat-out round and its rest pass; round 3 starts
    expect(c.live.phase, BjjPhase.round);
    expect(c.live.roundIndex, 3);
    c.advance(180);
    expect(c.live.phase, BjjPhase.rest);
    c.advance(30);
    expect(c.live.restOver, isTrue, reason: 'no round 4 in a 3-round plan');
    expect(c.live.hasNext, isFalse);

    final x = await _stored(tester, c);
    final r = x.rounds;
    expect(r.map((e) => e.n), [1, 2, 3]);
    expect(r.map((e) => e.satOut), [false, true, false]);
    expect([for (final e in r) (e.start - x.roundsStart!, e.end! - x.roundsStart!)], [(0, 180), (210, 390), (420, 600)]);
    expect(x.plan, (count: 3, roundSec: 180, restSec: 30));
    expect(x.roundsStart, c.t0.millisecondsSinceEpoch ~/ 1000 + 1800);
    expect(r.every((e) => e.endedEarly == false), isTrue);
    // The strap: a short buzz 3 s before each real start, one at it, two at each end.
    expect(c.buzzes.where((b) => b.$2 == 2).map((b) => b.$1), [base + 180, base + 600]);
    expect(c.buzzes.where((b) => b.$1 == base + 420 - 3 || b.$1 == base + 420).length, 2);
    c.live.dispose();
  });

  testWidgets('subs, place and effort tapped in rest 1 are stored on round 1', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = await _start(tester, db);
    c.advance(180);
    c.live.tapSub('me', 'Triangle');
    c.live.tapSub('me', 'Triangle');
    expect(c.live.restRound!.counts('me'), {'Triangle': 2});
    expect(c.live.restStep, 'place');
    c.live.setPlace('even');
    expect(c.live.restStep, 'effort');
    c.live.setEffort(7);
    expect(c.live.restStep, 'logged');
    expect(c.live.restRound!.logged, isTrue);

    final r = (await _stored(tester, c)).rounds.first;
    expect(r.subs, [const BjjSub('me', 'Triangle'), const BjjSub('me', 'Triangle')]);
    expect(r.place, 'even');
    expect(r.effort, 7);
    // A third tap clears it.
    c.live.tapSub('me', 'Triangle');
    expect(c.live.restRound!.subs, isEmpty);
    c.live.dispose();
  });

  testWidgets('the lock screen: noSubs sets subsLogged and moves to place', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = await _start(tester, db);
    c.advance(180);
    expect(liveSession.sport, 'bjj');
    expect(liveSession.bjjPhase, 'rest');
    expect(liveSession.restStep, 'subs');
    expect(liveSession.bjjAction, isNotNull);

    liveSession.bjjAction!('noSubs', null);
    expect(liveSession.restStep, 'place');
    final r = (await _stored(tester, c)).rounds.first;
    expect(r.subsLogged, isTrue);
    expect(r.subs, isEmpty);

    liveSession.bjjAction!('place', 'top');
    expect(liveSession.restStep, 'effort');
    liveSession.bjjAction!('effort', '9');
    expect(liveSession.restStep, 'logged');
    expect(liveSession.nextText, 'Next: round 2 of 3');
    c.live.dispose();
  });

  testWidgets('the lock screen walks a sub: pick, another, then the next step', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = await _start(tester, db);
    c.advance(180);
    liveSession.bjjAction!('gotCaught', null);
    expect(liveSession.restStep, 'pick:them');
    liveSession.bjjAction!('sub', 'them:Guillotine');
    expect(liveSession.restStep, 'another');
    liveSession.bjjAction!('another', 'yes');
    expect(liveSession.restStep, 'subs');
    liveSession.bjjAction!('gotOne', null);
    liveSession.bjjAction!('sub', 'me:Armbar');
    liveSession.bjjAction!('another', 'no');
    expect(liveSession.restStep, 'place');
    expect(c.live.restRound!.subs, [const BjjSub('them', 'Guillotine'), const BjjSub('me', 'Armbar')]);
    c.live.dispose();
  });

  testWidgets('End round early, +1 round, Start now and Clock ±5 s', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = await _start(tester, db, rounds: 2);
    final base = c.at;
    c.advance(60);
    c.live.shift(5);
    c.advance(124); // 184 s after the start: the round ended at 185 s
    expect(c.live.phase, BjjPhase.round);
    c.advance(1);
    expect(c.live.phase, BjjPhase.rest);

    c.live.plusRound();
    expect(c.live.plan.count, 3);
    c.advance(10);
    c.live.startNow();
    expect(c.live.phase, BjjPhase.round);
    c.advance(20);
    c.live.endRoundEarly();
    expect(c.live.phase, BjjPhase.rest);

    final r = (await _stored(tester, c)).rounds;
    expect(r[0].end! - r[0].start, 185);
    expect(r[1].start, r[0].end! + 10);
    expect(r[1].endedEarly, isTrue);
    expect(r[1].end! - r[1].start, 20);
    expect(base, 1800);
    c.live.dispose();
  });

  testWidgets('reopening mid-class applies what ended meanwhile, in order', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = await _start(tester, db);
    c.advance(100);
    await tester.runAsync(() => c.live.settled());
    c.live.dispose();

    // The app was killed; 190 s into round 1 + rest it reopens in rest 1.
    final again = _Class(db, c.id, c.t0)..t = c.t.add(const Duration(seconds: 90));
    await tester.runAsync(() => again.live.load());
    expect(again.live.phase, BjjPhase.rest);
    expect(again.live.rounds.first.end, c.t0.millisecondsSinceEpoch ~/ 1000 + 1800 + 180);
    expect(again.buzzes, isEmpty, reason: 'nothing is buzzed for what already passed');
    again.live.dispose();
  });

  testWidgets('End rounds stops the timer and clears the lock screen', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = await _start(tester, db);
    c.advance(190);
    c.live.endRounds();
    expect(c.live.phase, BjjPhase.ended);
    expect(c.clock.pending, 0);
    expect(liveSession.sessionId, isNull);
    expect((await _stored(tester, c)).roundsEnd, isNotNull);
    c.live.dispose();
  });
}
