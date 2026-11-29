// Builds the synthetic "showcase" dataset: five weeks of one made-up person
// with a program (lifting Mon/Wed/Fri, BJJ Tue/Thu, a Saturday run), sleep
// with real cycles, and logged sessions that progress. Nobody's real data.
//
//   cd app && SHOWCASE_END=2026-10-22T09:00 SHOWCASE_OUT=$HOME/sand-data/showcase/sand-showcase.sqlite \
//     flutter test tool/showcase_data_test.dart
//   tools/preview.sh 2026-10-22T08:30 showcase dark
//
// Lives outside test/, so tools/check.sh never runs it.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/days.dart';
import 'package:training_os/data/nightly.dart';
import 'package:training_os/data/program_import.dart';
import 'package:training_os/data/training.dart' show dayString;

const _days = 35;
final _rng = math.Random(7);
double _n([double sd = 1]) {
  // Box–Muller.
  final u = 1 - _rng.nextDouble(), v = _rng.nextDouble();
  return sd * math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * v);
}

int _s(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

/// What the body is doing in one second.
enum _Do { sleepLight, sleepDeep, sleepRem, awakeInBed, still, home, walk, lift, liftRest, bjjEasy, bjjRoll, bjjRest, run }

class _Span {
  _Span(this.from, this.to, this.what, [this.level = 0]);
  final int from, to;
  final _Do what;

  /// 0–1 effort within the span (sets get heavier, runs warm up).
  final double level;
}

/// One night of sleep from [onset] to [wake], in ~95-minute cycles: deep
/// early, REM growing towards morning, brief wake-ups between cycles.
List<_Span> _night(int onset, int wake) {
  final out = <_Span>[];
  var t = onset;
  void add(int min, _Do d) {
    final end = math.min(wake, t + min * 60);
    if (end > t) out.add(_Span(t, end, d));
    t = end;
  }

  add(8 + _rng.nextInt(10), _Do.awakeInBed);
  const deep = [42, 30, 14, 5, 0, 0];
  const rem = [8, 17, 24, 30, 34, 36];
  for (var c = 0; t < wake; c++) {
    final k = math.min(c, 5);
    add(12 + _rng.nextInt(10), _Do.sleepLight);
    if (deep[k] > 0) add(deep[k] + _rng.nextInt(8) - 4, _Do.sleepDeep);
    add(10 + _rng.nextInt(10), _Do.sleepLight);
    add(rem[k] + _rng.nextInt(8) - 4, _Do.sleepRem);
    if (c > 0 && _rng.nextDouble() < 0.6) add(1 + _rng.nextInt(3), _Do.awakeInBed);
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('showcase dataset', () async {
    final out = Platform.environment['SHOWCASE_OUT'] ?? '${Platform.environment['HOME']}/sand-data/showcase/sand-showcase.sqlite';
    final end = DateTime.parse(Platform.environment['SHOWCASE_END'] ?? '2026-10-22T09:00');
    final file = File(out);
    await file.parent.create(recursive: true);
    if (await file.exists()) await file.delete();
    final db = AppDatabase(NativeDatabase(file));
    appNow = () => end;

    final lastDay = DateTime(end.year, end.month, end.day);
    final first = lastDay.subtract(const Duration(days: _days - 1));
    // Program starts on the first Monday.
    final start = first.add(Duration(days: (8 - first.weekday) % 7));

    // ---- The program -----------------------------------------------------
    Map<String, Object?> lift(String id, String title, int sets, int reps, double kg) =>
        {'exerciseId': id, 'title': title, 'target': {'kind': 'sets', 'sets': sets, 'reps': reps, 'kg': kg, 'restSeconds': 150}};
    final spec = ProgramSpec({
      'format': 'sand-program-1',
      'programs': [
        {
          'name': 'Strength for BJJ',
          'goal': 'Get stronger without wrecking mat days',
          'weeks': 8,
          'startDay': dayString(start),
          'sessions': [
            {
              'name': 'Squat day',
              'sport': 'lift',
              'schedule': {'kind': 'weekdays', 'days': [1], 'at': '18:15'},
              'items': [
                lift('Barbell_Squat', 'Back squat', 4, 5, 100),
                lift('Romanian_Deadlift', 'Romanian deadlift', 3, 8, 80),
                lift('Barbell_Hip_Thrust', 'Hip thrust', 3, 10, 90),
              ],
            },
            {
              'name': 'Press day',
              'sport': 'lift',
              'schedule': {'kind': 'weekdays', 'days': [3], 'at': '18:15'},
              'items': [
                lift('Barbell_Bench_Press_-_Medium_Grip', 'Bench press', 4, 5, 75),
                lift('Bent_Over_Barbell_Row', 'Barbell row', 4, 8, 65),
                lift('Standing_Military_Press', 'Overhead press', 3, 6, 47.5),
              ],
            },
            {
              'name': 'Pull day',
              'sport': 'lift',
              'schedule': {'kind': 'weekdays', 'days': [5], 'at': '18:15'},
              'items': [
                lift('Barbell_Deadlift', 'Deadlift', 3, 5, 130),
                lift('Pullups', 'Pull-up', 4, 6, 0),
                lift('Front_Squat_Clean_Grip', 'Front squat', 3, 6, 70),
              ],
            },
            {
              'name': 'BJJ class',
              'sport': 'bjj',
              'schedule': {'kind': 'weekdays', 'days': [2, 4], 'at': '19:30'},
              'items': [
                {'title': 'Drilling', 'target': {'kind': 'time', 'seconds': 1800}},
                {'title': 'Live rounds', 'target': {'kind': 'rounds', 'rounds': 6, 'roundSeconds': 300, 'restSeconds': 60}},
              ],
            },
            {
              'name': 'Easy run',
              'sport': 'run',
              'schedule': {'kind': 'weekdays', 'days': [6], 'at': '07:30'},
              'items': [
                {'title': 'Easy run', 'target': {'kind': 'distance', 'meters': 7500, 'cue': 'Conversational pace'}},
              ],
            },
          ],
        },
      ],
    });
    late List<int> programIds;
    late List<PlannedSessionRow> planned;
    final itemsBySession = <int, List<PlannedItemRow>>{};
    programIds = await importProgram(db, spec);
    planned = await db.sessionsOf(programIds.first);
    for (final p in planned) {
      itemsBySession[p.id] = await db.itemsOf(p.id);
    }
    PlannedSessionRow plan(String name) => planned.firstWhere((p) => p.name == name);

    // A 7 km loop through a park, for the Saturday run.
    final loop = <List<double>>[];
    const lat0 = 37.7694, lon0 = -122.4862;
    for (var i = 0; i <= 200; i++) {
      final a = 2 * math.pi * i / 200;
      loop.add([lat0 + 0.0030 * math.sin(a) + 0.0004 * math.sin(3 * a), lon0 + 0.0190 * math.cos(a) + 0.0006 * math.sin(2 * a)]);
    }
    double loopMeters = 0;
    for (var i = 1; i < loop.length; i++) {
      loopMeters += _haversine(loop[i - 1], loop[i]);
    }
    final routeId = await db.addRoute(name: 'Park loop', sport: 'run', points: loop, meters: loopMeters, source: 'drawn');

    // ---- Days ------------------------------------------------------------
    final spans = <_Span>[];
    var bed = _s(first.subtract(const Duration(hours: 1)));
    var hardWeek = false;
    for (var d = 0; d < _days; d++) {
      final day = first.add(Duration(days: d));
      final wd = day.weekday;
      final week = day.difference(start).inDays ~/ 7;
      hardWeek = week == 3; // a heavy week before a lighter one, so Reserve moves
      final weekend = wd >= 6;
      // Saturday: up before the 07:30 run; Sunday: a lie-in.
      final wakeAt = day.add(Duration(hours: wd == 7 ? 7 : 6, minutes: (wd == 7 ? 40 : wd == 6 ? 40 : 45) + _rng.nextInt(wd == 6 ? 15 : 30)));
      spans.addAll(_night(bed, _s(wakeAt)));
      int at(int h, int m) => _s(day.add(Duration(hours: h, minutes: m)));
      void block(int from, int to, _Do what, [double level = 0]) {
        if (to > from) spans.add(_Span(from, to, what, level));
      }

      var t = _s(wakeAt);
      final sessions = <(String, int, int)>[];
      // Mornings.
      if (wd == 6 && day.isAfter(start.subtract(const Duration(days: 1)))) {
        block(t, at(7, 30), _Do.home);
        // One lap of the park, a little faster each week at the same heart rate.
        final runMin = 47 - week + _rng.nextInt(2);
        block(at(7, 30), at(7, 30 + runMin), _Do.run);
        sessions.add(('Easy run', at(7, 30), at(7, 30 + runMin)));
        t = at(7, 30 + runMin);
      }
      if (!weekend) {
        block(t, at(8, 15), _Do.home);
        block(at(8, 15), at(8, 35), _Do.walk);
        block(at(8, 35), at(12, 30), _Do.still);
        block(at(12, 30), at(12, 50), _Do.walk);
        block(at(12, 50), at(17, 30), _Do.still);
        block(at(17, 30), at(17, 50), _Do.walk);
        t = at(17, 50);
      } else if (wd == 7) {
        block(t, at(9, 30), _Do.home);
        block(at(9, 30), at(10, 35), _Do.walk);
        block(at(10, 35), at(18, 0), _Do.home);
        t = at(18, 0);
      } else {
        block(t, at(18, 0), _Do.home);
        t = at(18, 0);
      }
      // Evenings: the program, with one Friday missed in week 2.
      final inProgram = !day.isBefore(start);
      if (inProgram && (wd == 1 || wd == 3 || (wd == 5 && week != 2))) {
        block(t, at(18, 15), _Do.home);
        var s = at(18, 15);
        // 10 working sets, ~1 min each, 2.5 min rest.
        for (var k = 0; k < 10; k++) {
          block(s, s + 50, _Do.lift, k / 10);
          block(s + 50, s + 50 + 150, _Do.liftRest);
          s += 200;
        }
        block(s, s + 15 * 60, _Do.liftRest); // accessories and cool-down
        s += 15 * 60;
        sessions.add((wd == 1 ? 'Squat day' : wd == 3 ? 'Press day' : 'Pull day', at(18, 15), s));
        t = s;
      }
      if (inProgram && (wd == 2 || wd == 4)) {
        block(t, at(19, 30), _Do.home);
        var s = at(19, 30);
        block(s, s + 15 * 60, _Do.bjjEasy, 0.3);
        s += 15 * 60;
        block(s, s + 30 * 60, _Do.bjjEasy, 0.6);
        s += 30 * 60;
        final rounds = hardWeek ? 8 : 6;
        for (var r = 0; r < rounds; r++) {
          block(s, s + 300, _Do.bjjRoll, 0.6 + 0.4 * _rng.nextDouble());
          block(s + 300, s + 360, _Do.bjjRest);
          s += 360;
        }
        sessions.add(('BJJ class', at(19, 30), s));
        t = s;
      }
      // Bedtime: later after BJJ, and in the heavy week.
      final late = (wd == 2 || wd == 4) ? 50 : 0;
      final bedAt = day.add(Duration(hours: 22, minutes: 40 + late + (hardWeek ? 25 : 0) + _rng.nextInt(30)));
      block(t, _s(bedAt), _Do.home);
      bed = _s(bedAt);

      // Log the sessions that are over by the end.
      for (final (name, from, to) in sessions) {
        if (to > _s(end)) continue;
        final p = plan(name);
        if (p.sport == 'run') {
          final track = <List<num>>[];
          final pts = ((to - from) ~/ 2);
          // GPS error drifts slowly rather than jumping every fix.
          var eLat = 0.0, eLon = 0.0;
          for (var i = 0; i <= pts; i++) {
            final f = i / pts;
            eLat = 0.95 * eLat + _n(0.000002);
            eLon = 0.95 * eLon + _n(0.000002);
            final idx = (f * (loop.length - 1)).clamp(0, loop.length - 1.0);
            final a = loop[idx.floor()], b = loop[math.min(idx.floor() + 1, loop.length - 1)];
            final w = idx - idx.floor();
            track.add([(from + i * 2) * 1000, a[0] + (b[0] - a[0]) * w + eLat, a[1] + (b[1] - a[1]) * w + eLon, 12 + 4 * math.sin(f * 6), 6]);
          }
          await db.startTrainingSession(TrainingSessionsCompanion.insert(
            plannedId: Value(p.id),
            sport: 'run',
            title: 'Easy run',
            startUtc: from,
            endUtc: Value(to),
            rpe: const Value(5),
            extra: Value(jsonEncode({'track': track, 'routeId': routeId})),
          ));
        } else if (p.sport == 'bjj') {
          const outcomes = ['Sweep', 'Pass', 'Back take', 'Escape', 'Takedown', 'Submitted them', 'Got submitted', 'Mostly defending'];
          const subs = ['armbar', 'triangle', 'rear naked choke', 'kimura', 'collar choke', ''];
          final roundSpans = spans.where((x) => x.what == _Do.bjjRoll && x.from >= from && x.to <= to).toList();
          await db.startTrainingSession(TrainingSessionsCompanion.insert(
            plannedId: Value(p.id),
            sport: 'bjj',
            title: 'BJJ class',
            startUtc: from,
            endUtc: Value(to),
            rpe: Value(hardWeek ? 9 : 7),
            extra: Value(jsonEncode({
              'rounds': [
                for (final (i, r) in roundSpans.indexed)
                  {
                    'n': i + 1,
                    'start': r.from,
                    'end': r.to,
                    'outcomes': [outcomes[_rng.nextInt(outcomes.length)], if (_rng.nextBool()) outcomes[_rng.nextInt(5)]],
                    'submission': subs[_rng.nextInt(subs.length)],
                    'partner': '',
                  },
              ],
              'techniques': [
                [{'name': 'Knee cut pass', 'tag': 'Passing', 'notes': 'Head low, crossface first'}],
                [{'name': 'Scissor sweep', 'tag': 'Guard', 'notes': ''}],
                [{'name': 'Back take from turtle', 'tag': 'Back', 'notes': 'Seatbelt before hooks'}],
                [{'name': 'Triangle from closed guard', 'tag': 'Submissions', 'notes': ''}],
              ][(d ~/ 2) % 4],
            })),
          ));
        } else {
          final sid = await db.startTrainingSession(TrainingSessionsCompanion.insert(
            plannedId: Value(p.id),
            sport: 'lift',
            title: name,
            startUtc: from,
            endUtc: Value(to),
            rpe: Value(hardWeek ? 8.5 : 7.5),
          ));
          var clock = from;
          for (final (pos, item) in itemsBySession[p.id]!.indexed) {
            final target = jsonDecode(item.target) as Map;
            final sets = (target['sets'] as num).toInt();
            final reps = (target['reps'] as num).toInt();
            // +2.5 kg a week on the big lifts, +1.25 on the rest; pull-ups add reps.
            final base = (target['kg'] as num).toDouble();
            final kg = base == 0 ? 0.0 : base + week * (pos == 0 ? 2.5 : 1.25);
            for (var k = 0; k < sets; k++) {
              clock += 200;
              await db.addSet(SetLogsCompanion.insert(
                sessionId: sid,
                itemId: Value(item.id),
                exerciseId: Value(item.exerciseId),
                title: item.title,
                position: pos,
                setIndex: k,
                reps: Value(base == 0 ? reps + week ~/ 2 - (k == sets - 1 ? 1 : 0) : reps),
                kg: Value(kg),
                rpe: Value(7 + k * 0.5),
                done: const Value(true),
                loggedAtUtc: Value(clock),
              ));
            }
          }
        }
      }
    }
    spans.sort((a, b) => a.from.compareTo(b.from));

    // ---- Strap seconds -----------------------------------------------------
    // A fitter-than-average 32-year-old: sleeping HR ~50, max ~190.
    final endS = _s(end);
    var g = [0.1, 0.0, 0.99];
    var night = 0;
    var nightBase = 50.0, nightAmp = 45.0;
    var hr = 60.0;
    var si = 0;
    final batch = <StrapSample>[];
    Future<void> flush() async {
      if (batch.isEmpty) return;
      final copy = List<StrapSample>.of(batch);
      batch.clear();
      await db.saveStrapBatch(copy, const []);
    }

    _Do? last;
    for (var t = spans.first.from; t < endS; t++) {
      while (si < spans.length - 1 && spans[si].to <= t) {
        si++;
      }
      final sp = spans[si];
      final what = sp.from <= t ? sp.what : _Do.home;
      final asleep = what == _Do.sleepLight || what == _Do.sleepDeep || what == _Do.sleepRem;
      if (what == _Do.awakeInBed && last != null && !(last == _Do.awakeInBed) && !(last == _Do.sleepLight || last == _Do.sleepDeep || last == _Do.sleepRem)) {
        // New night: its own baseline. Late, heavy nights run warmer.
        night++;
        final dt = DateTime.fromMillisecondsSinceEpoch(t * 1000);
        final heavy = dt.difference(start).inDays ~/ 7 == 3;
        final lateNight = dt.weekday == 2 || dt.weekday == 4;
        nightBase = 49 + _n(0.8) + (heavy ? 3 : 0) + (lateNight ? 1.5 : 0) - (night > _days - 3 ? 1.5 : 0);
        nightAmp = 46 + _n(4) - (heavy ? 12 : 0) - (lateNight ? 5 : 0) + (night > _days - 3 ? 8 : 0);
      }
      last = what;
      final drift = asleep ? -3.0 * ((t - sp.from) / 28800).clamp(0, 1) : 0.0;
      final target = switch (what) {
        _Do.sleepDeep => nightBase - 3 + drift,
        _Do.sleepLight => nightBase + 1 + drift + 1.5 * math.sin(t / 240),
        _Do.sleepRem => nightBase + 6 + drift + 4 * math.sin(t / 37) + _n(1.5),
        _Do.awakeInBed => nightBase + 12,
        _Do.still => 68 + 3 * math.sin(t / 900),
        _Do.home => 74 + 6 * math.sin(t / 400),
        _Do.walk => 102 + 5 * math.sin(t / 120),
        _Do.lift => 128 + 30 * sp.level + 12 * ((t - sp.from) / 50),
        _Do.liftRest => 98,
        _Do.bjjEasy => 112 + 30 * sp.level + 6 * math.sin(t / 30),
        _Do.bjjRoll => 158 + 18 * sp.level + 5 * math.sin(t / 20),
        _Do.bjjRest => 128,
        _Do.run => 138 + 18 * ((t - sp.from) / (sp.to - sp.from)) + 3 * math.sin(t / 60),
      };
      // Heart rate follows its target with a lag (faster going up than down).
      final k = target > hr ? 0.12 : 0.04;
      hr += (target - hr) * k + _n(asleep ? (what == _Do.sleepDeep ? 0.15 : 0.5) : 1.2);
      final bpm = hr.round().clamp(38, 195);
      // Beats: breathing-modulated, strongest in deep sleep.
      final List<int> rr;
      if (asleep || what == _Do.awakeInBed || what == _Do.still) {
        final amp = switch (what) {
          _Do.sleepDeep => nightAmp * 1.2,
          _Do.sleepLight => nightAmp,
          _Do.sleepRem => nightAmp * 0.6,
          _ => nightAmp * 0.5,
        };
        final breath = what == _Do.sleepRem ? 0.27 + 0.03 * math.sin(t / 50) : 0.24;
        rr = [(60000 / bpm + amp * math.sin(2 * math.pi * breath * t) + _n(amp * 0.25)).round()];
      } else {
        rr = const [];
      }
      // Wrist movement as a gravity vector.
      final moving = switch (what) {
        _Do.walk => 0.6,
        _Do.run => 1.2,
        _Do.lift => 0.9,
        _Do.bjjEasy => 0.7,
        _Do.bjjRoll => 1.4,
        _Do.home => 0.12,
        _Do.liftRest || _Do.bjjRest => 0.1,
        _Do.awakeInBed => 0.04,
        _Do.still => 0.02,
        _ => 0.0,
      };
      if (asleep && what == _Do.sleepLight && _rng.nextDouble() < 0.002) {
        // Turning over now and then in light sleep.
        g = [_n(0.5), _n(0.5), 0.7 + _n(0.2)];
      }
      final ax = g[0] + (moving > 0 ? moving * math.sin(t / (what == _Do.run ? 0.35 : 0.55)) + _n(moving * 0.3) : _n(0.003));
      final ay = g[1] + (moving > 0 ? moving * math.cos(t / 0.7) + _n(moving * 0.3) : _n(0.003));
      final az = g[2] + (moving > 0 ? _n(moving * 0.4) : _n(0.003));
      final skin = asleep ? 34.6 + 0.2 * math.sin(t / 7000) : (what == _Do.run || what == _Do.bjjRoll ? 32.4 : 33.4);
      batch.add(StrapSample(
        deviceId: 'showcase',
        tsEpoch: t,
        hr: bpm,
        rrMs: rr,
        accelX: ax,
        accelY: ay,
        accelZ: az,
        skinTempC: skin + _n(0.05),
        layoutVersion: 24,
      ));
      if (batch.length >= 86400) await flush();
    }
    await flush();

    await updateNights(db);
    await updateDays(db);
    await db.close();
    // ignore: avoid_print
    print('showcase: $out (${(await file.length()) / 1e6} MB), $_days days to $end');
  }, timeout: const Timeout(Duration(minutes: 30)));
}

double _haversine(List<double> a, List<double> b) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(b[0] - a[0]), dLon = rad(b[1] - a[1]);
  final h = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(a[0])) * math.cos(rad(b[0])) * math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.sqrt(h));
}
