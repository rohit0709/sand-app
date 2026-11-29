// The activity replay on labelled days (docs/metrics/41-activity-detection.md,
// "Replay on labelled days"). The labelled days are personal health data and
// stay out of git, in ~/sand-data/replay/ (or $SAND_REPLAY_DIR): one fixture
// of per-minute features per day (tools/day_fixture.dart), labels.txt saying
// what really happened, baseline.txt with the scores the check must not fall
// below.
//
// The day runs through the same steps as the app's loadTank
// (app/lib/data/tank.dart): detection, features, recognition, one outing one
// entry, then what is listed on the day, and naps. Keep the two in step. Not
// replayed: places and visits (none recorded yet), your answers and logged
// sessions (the point is what SAND finds on its own), the wrist-motion model
// (not in the phone build).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:metrics/metrics.dart';

/// One labelled day's per-minute features.
class DayFixture {
  DayFixture(this.day, this.utcOffset, this.wake, this.end, this.restingHr, this.hrMax, this.rows);

  factory DayFixture.load(File f) {
    final j = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
    return DayFixture(
      j['day'] as String,
      Duration(minutes: j['utcOffsetMinutes'] as int),
      j['wake'] as int,
      j['end'] as int,
      // The waking base when the fixture has it (day-v5), else the night's trough.
      ((j['wakingRestHr'] ?? j['restingHr']) as num).toDouble(),
      (j['hrMax'] as num).toDouble(),
      [for (final r in j['minutes'] as List) r as List],
    );
  }

  final String day;
  final Duration utcOffset;
  final int wake, end;
  final double restingHr, hrMax;

  /// t, seconds, hrN, hr, move, moveMax, gx, gy, gz, phone, steps, and from
  /// 21 Oct speed (median km/h of the minute's GPS samples, null without).
  final List<List> rows;

  /// Minute index → km/h, where the phone recorded speed.
  Map<int, double> speed() => {
        for (final r in rows)
          if (r.length > 11 && r[11] != null) (r[0] as int) ~/ 60: (r[11] as num).toDouble(),
      };

  /// Seconds rebuilt from each minute: its mean heart rate; forearm-angle
  /// changes with the minute's mean and largest step, swinging about the
  /// minute's mean pitch; gravity's direction and wander.
  List<Second> seconds() {
    final out = <Second>[];
    for (final r in rows) {
      final t = r[0] as int, n = r[1] as int, hrN = r[2] as int;
      final hr = (r[3] as num?)?.toDouble();
      final move = (r[4] as num?)?.toDouble(), most = (r[5] as num?)?.toDouble();
      final gx = (r[6] as num?)?.toDouble() ?? 0, gy = (r[7] as num?)?.toDouble() ?? 0, gz = (r[8] as num?)?.toDouble() ?? 0;
      final hrs = <int>[];
      if (hr != null && hrN > 0) {
        final lo = hr.floor(), hi = (hr - lo) * hrN;
        for (var i = 0; i < hrN; i++) {
          hrs.add(((i + 1) * hi / hrN).floor() > (i * hi / hrN).floor() ? lo + 1 : lo);
        }
      }
      final angles = <double>[];
      if (move != null && most != null && n >= 2) {
        final base = math.atan2(gz, math.sqrt(gx * gx + gy * gy)) * 180 / math.pi;
        final rest = n > 2 ? math.max(0.0, (move * (n - 1) - most) / (n - 2)) : 0.0;
        var a = base;
        angles.add(a);
        for (var i = 1; i < n; i++) {
          final d = i == 1 ? most : rest;
          var next = a > base ? a - d : a + d;
          if (next > 90 || next < -90) next = a > base ? a + d : a - d;
          a = next.clamp(-90.0, 90.0);
          angles.add(a);
        }
      }
      final cosMean = angles.isEmpty ? 1.0 : angles.map((a) => math.cos(a * math.pi / 180)).reduce((x, y) => x + y) / angles.length;
      final h = math.sqrt(gx * gx + gy * gy);
      final beta = math.acos((h / math.max(1e-6, cosMean)).clamp(0.0, 1.0));
      final az = math.atan2(gy, gx);
      for (var i = 0; i < n; i++) {
        double? x, y, z;
        if (angles.isNotEmpty) {
          final p = angles[i] * math.pi / 180, q = az + (i.isEven ? beta : -beta);
          x = math.cos(p) * math.cos(q);
          y = math.cos(p) * math.sin(q);
          z = math.sin(p);
        }
        out.add(Second(ts: t + i, hr: i < hrs.length ? hrs[i] : null, ax: x, ay: y, az: z));
      }
    }
    return out;
  }

  /// The phone's activity: one label per run of minutes of one kind.
  List<PhoneLabel> phone() {
    final out = <PhoneLabel>[];
    for (final r in rows) {
      final k = r[9] as String?;
      final t = r[0] as int;
      if (k == null) continue;
      if (out.isNotEmpty && out.last.kind == k && out.last.end == t) {
        out[out.length - 1] = PhoneLabel(out.last.start, t + 60, k, 2);
      } else {
        out.add(PhoneLabel(t, t + 60, k, 2));
      }
    }
    return out;
  }

  /// The phone's steps over [start, end); null where it has none.
  int? steps(int start, int end) {
    int? sum;
    for (final r in rows) {
      final t = r[0] as int;
      if (t < start || t >= end || r[10] == null) continue;
      sum = (sum ?? 0) + (r[10] as int);
    }
    return sum;
  }
}

/// One entry of the replayed day.
class Entry {
  Entry(this.a, this.features, this.recognition, this.listed);
  final DetectedActivity a;
  final ActivityFeatures features;
  final Recognition recognition;

  /// On the day (timeline and activity list), not only in Everyday movement.
  final bool listed;

  ActivityLabel? get label => shownLabel(recognition);
  double get points => loadPoints(a.impulse);
}

class Replayed {
  Replayed(this.entries, this.naps, this.dayLoad);
  final List<Entry> entries;
  final List<(int, int)> naps;
  final double dayLoad;
}

/// [boundaries] as tank.dart's _boundaries, without visits.
List<int> _boundaries(List<PhoneLabel> phone) => [
      for (var i = 1; i < phone.length; i++)
        if (phone[i].kind != phone[i - 1].kind && phone[i].end - phone[i].start >= 300 && phone[i].confidence >= 1)
          phone[i].start,
    ];

/// [withPhone] false replays the day as a recompute sees it once the phone's
/// motion history (7 days on iOS) is gone: no phone activity, no steps.
Replayed replay(DayFixture d, {bool withPhone = true}) {
  final seconds = d.seconds();
  final rest = d.restingHr, hrMax = d.hrMax;
  final phone = withPhone ? d.phone() : const <PhoneLabel>[];
  final speed = d.speed();
  final detected =
      detectActivities(seconds, restingHr: rest, hrMax: hrMax, phone: phone, boundaries: _boundaries(phone), speed: speed);
  final pieces = <(DetectedActivity, ActivityFeatures, Recognition)>[];
  for (final a in detected) {
    final f = activityFeatures(a, seconds,
        restingHr: rest, hrMax: hrMax, utcOffset: d.utcOffset, phone: phone, steps: withPhone ? d.steps(a.start, a.end) : null, speed: speed);
    pieces.add((a, f, recognise(f)));
  }
  final parts = [
    for (final (a, f, r) in pieces) OutingPart(a.start, a.end, shownLabel(r), weak: f.hrFrac < kShownHrFraction),
  ];
  final groups = groupOutings(parts);
  final recovery = recoveryAfter(groups, parts);
  final dayLoad = loadPoints(impulse(seconds, restingHr: rest, hrMax: hrMax));
  final entries = <Entry>[];
  for (final (gi, g) in groups.indexed) {
    final parts = [for (final i in g) pieces[i]];
    final a = joinActivities([for (final p in parts) p.$1], seconds, restingHr: rest, hrMax: hrMax);
    final f = ActivityFeatures.merge([for (final p in parts) p.$2]);
    final r = mergeRecognitions([for (final p in parts) (p.$3, p.$1.minutes.toDouble())]);
    final listed =
        listedOnDay(a, f, shownLabel(r), restingHr: rest, hrMax: hrMax, dayLoadPoints: dayLoad, recovery: recovery[gi]);
    entries.add(Entry(a, f, r, listed));
  }
  final naps = detectNaps(seconds,
      restingHr: rest, hrMax: hrMax, exclude: [for (final e in entries) (e.a.start, e.a.end)], notBefore: d.wake + 3600);
  return Replayed(entries, naps, dayLoad);
}

// ---------------------------------------------------------------------------
// Labels and scores.
// ---------------------------------------------------------------------------

enum Truth { exercise, walk, outing, light, optional, nap }

class DayLabel {
  DayLabel(this.start, this.end, this.kind, this.name, this.note);
  final int start, end;
  final Truth kind;

  /// For an outing: 'commute' or 'chores' when known; null accepts either.
  final String? name;
  final String note;
  int get minutes => (end - start) ~/ 60;
}

class DayLabels {
  DayLabels(this.labels, this.noNaps);
  final List<DayLabel> labels;

  /// No naps that day except the labelled ones.
  final bool noNaps;
}

/// labels.txt: day, from, to (local), kind, name or -, note.
Map<String, DayLabels> readLabels(String text, Map<String, DayFixture> days) {
  final out = <String, DayLabels>{};
  for (final raw in text.split('\n')) {
    final line = raw.split('#').first.trim();
    if (line.isEmpty) continue;
    final p = line.split(RegExp(r'\s+'));
    final day = days[p[0]];
    if (day == null) throw FormatException('labels.txt: no fixture for ${p[0]}');
    final cur = out[p[0]] ??= DayLabels([], false);
    if (p[1] == 'nonap') {
      out[p[0]] = DayLabels(cur.labels, true);
      continue;
    }
    int at(String hm) {
      // Local clock time on the day of waking, or after midnight before the next.
      final wakeLocal = DateTime.fromMillisecondsSinceEpoch(day.wake * 1000, isUtc: true).add(day.utcOffset);
      final parts = hm.split(':');
      var t = DateTime.utc(wakeLocal.year, wakeLocal.month, wakeLocal.day, int.parse(parts[0]), int.parse(parts[1]));
      if (t.isBefore(wakeLocal.subtract(const Duration(hours: 2)))) t = t.add(const Duration(days: 1));
      return t.subtract(day.utcOffset).millisecondsSinceEpoch ~/ 1000;
    }

    cur.labels.add(DayLabel(at(p[1]), at(p[2]), Truth.values.byName(p[3]), p[4] == '-' ? null : p[4], p.skip(5).join(' ')));
  }
  return out;
}

/// What an entry on the day reads as.
enum Seen { exercise, walk, outing, rest, nap, none }

Seen _seen(Entry e) => switch (e.label) {
      ActivityLabel.walk => Seen.walk,
      ActivityLabel.chores || ActivityLabel.commute => Seen.outing,
      ActivityLabel.raisedAtRest => Seen.rest,
      _ => Seen.exercise,
    };

int _overlap(int a0, int a1, int b0, int b1) => math.max(0, math.min(a1, b1) - math.max(a0, b0));

class DayScore {
  DayScore(this.day, this.found, this.expected, this.missed, this.invented, this.misnamed, this.agreement, this.notes);
  final String day;
  final int found, expected, missed, invented, misnamed;

  /// Share of the day's minutes where what is shown matches what happened.
  final double agreement;
  final List<String> notes;

  bool get passes => missed == 0 && invented == 0 && misnamed == 0;

  String get line => '$day  found $found/$expected  missed $missed  invented $invented  misnamed $misnamed  '
      'agreement ${(agreement * 100).toStringAsFixed(1)} %';
}

DayScore score(DayFixture d, DayLabels labels, Replayed r) {
  final notes = <String>[];
  String t(int ts) => DateTime.fromMillisecondsSinceEpoch(ts * 1000, isUtc: true).add(d.utcOffset).toString().substring(11, 16);
  final listed = [for (final e in r.entries) if (e.listed) e];
  var found = 0, expected = 0, missed = 0, invented = 0, misnamed = 0;

  for (final l in labels.labels) {
    final near = [
      for (final e in r.entries)
        if (_overlap(e.a.start, e.a.end, l.start, l.end) * 2 >= math.min(e.a.end - e.a.start, l.end - l.start)) e,
    ];
    final shown = [for (final e in near) if (e.listed) e];
    switch (l.kind) {
      case Truth.exercise || Truth.walk:
        expected++;
        final covered = shown.fold(0, (a, e) => a + _overlap(e.a.start, e.a.end, l.start, l.end));
        if (covered * 2 >= l.end - l.start) {
          found++;
          final want = l.kind == Truth.walk ? Seen.walk : Seen.exercise;
          if (shown.any((e) => _seen(e) != want)) {
            misnamed++;
            notes.add('misnamed: ${t(l.start)}–${t(l.end)} ${l.note} shown as ${shown.map((e) => e.label?.title ?? 'Exercise?').join(', ')}');
          }
        } else {
          missed++;
          notes.add('missed: ${t(l.start)}–${t(l.end)} ${l.note}'
              '${near.isEmpty ? ' (not detected)' : ' (detected, not listed: ${near.map((e) => '${e.a.minutes} min, ${e.points.toStringAsFixed(2)} pts').join(', ')})'}');
        }
      case Truth.outing:
        final wrong = [
          for (final e in near)
            if ((e.listed && _seen(e) != Seen.outing) || (l.name != null && e.label?.name != l.name)) e,
        ];
        if (wrong.isNotEmpty) {
          misnamed++;
          notes.add('misnamed: ${t(l.start)}–${t(l.end)} ${l.note} called ${wrong.map((e) => e.label?.title ?? 'Exercise?').join(', ')}');
        }
      case Truth.light:
        if (shown.any((e) => _seen(e) == Seen.exercise || _seen(e) == Seen.walk)) {
          misnamed++;
          notes.add('misnamed: ${t(l.start)}–${t(l.end)} ${l.note} listed as exercise');
        }
      case Truth.optional:
        break;
      case Truth.nap:
        expected++;
        if (r.naps.any((n) => _overlap(n.$1, n.$2, l.start, l.end) * 2 >= l.end - l.start)) {
          found++;
        } else {
          missed++;
          notes.add('missed nap: ${t(l.start)}–${t(l.end)}');
        }
    }
  }
  for (final e in listed) {
    final inLabels = labels.labels.fold(0, (a, l) => a + _overlap(e.a.start, e.a.end, l.start, l.end));
    if (inLabels * 2 < e.a.end - e.a.start) {
      invented++;
      notes.add('invented: ${t(e.a.start)}–${t(e.a.end)} ${e.label?.title ?? 'Exercise?'}, ${e.a.minutes} min');
    }
  }
  for (final n in r.naps) {
    final labelled = labels.labels.any((l) => (l.kind == Truth.nap || l.kind == Truth.optional) && _overlap(n.$1, n.$2, l.start, l.end) > 0);
    if (!labelled && labels.noNaps) {
      invented++;
      notes.add('invented nap: ${t(n.$1)}–${t(n.$2)}');
    }
  }

  // Minute agreement over the day.
  var agree = 0, total = 0;
  for (final row in d.rows) {
    final m = row[0] as int;
    final truth = labels.labels.where((l) => m >= l.start && m < l.end).map((l) => l.kind).firstOrNull;
    if (truth == Truth.optional) continue;
    Seen seen = Seen.none;
    if (r.naps.any((n) => m >= n.$1 && m < n.$2)) {
      seen = Seen.nap;
    } else {
      final e = listed.where((e) => m >= e.a.start && m < e.a.end).firstOrNull;
      if (e != null) seen = _seen(e);
    }
    final ok = switch (truth) {
      Truth.exercise => seen == Seen.exercise,
      Truth.walk => seen == Seen.walk,
      Truth.outing || Truth.light => seen == Seen.none || seen == Seen.outing,
      Truth.nap => seen == Seen.nap,
      _ => seen == Seen.none || (seen == Seen.nap && !labels.noNaps),
    };
    total++;
    if (ok) agree++;
  }
  return DayScore(d.day, found, expected, missed, invented, misnamed, total == 0 ? 1 : agree / total, notes);
}

/// The labelled days: SAND_REPLAY_DIR, else ~/sand-data/replay; null when
/// the folder is missing (other machines, CI).
Directory? daysDir() {
  final env = Platform.environment;
  final path = env['SAND_REPLAY_DIR'] ?? '${env['HOME'] ?? ''}/sand-data/replay';
  final d = Directory(path);
  return d.existsSync() && File('${d.path}/labels.txt').existsSync() ? d : null;
}

Map<String, DayFixture> loadDays(Directory dir) => {
      for (final f in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
        DayFixture.load(f).day: DayFixture.load(f),
    };

/// Scores of every labelled day in [dir], oldest first.
List<(DayScore, Replayed, DayFixture)> replayAll(Directory dir, {bool withPhone = true}) =>
    replayDays(loadDays(dir), File('${dir.path}/labels.txt').readAsStringSync(), withPhone: withPhone);

List<(DayScore, Replayed, DayFixture)> replayDays(Map<String, DayFixture> days, String labelText, {bool withPhone = true}) {
  final labels = readLabels(labelText, days);
  return [
    for (final day in labels.keys.toList()..sort())
      () {
        final r = replay(days[day]!, withPhone: withPhone);
        return (score(days[day]!, labels[day]!, r), r, days[day]!);
      }(),
  ];
}

/// baseline.txt: day, missed, invented, misnamed, agreement (0–1).
Map<String, (int, int, int, double)> readBaseline(File f) => Map.fromEntries([
      for (final raw in f.readAsLinesSync())
        if (raw.split('#').first.trim().isNotEmpty)
          () {
            final p = raw.split('#').first.trim().split(RegExp(r'\s+'));
            return MapEntry(p[0], (int.parse(p[1]), int.parse(p[2]), int.parse(p[3]), double.parse(p[4])));
          }(),
    ]);

String baselineText(List<DayScore> scores) => [
      '# Replay baseline: the check fails if any day does worse (tool/check_activities.dart --days --write-baseline).',
      '# day        missed invented misnamed agreement',
      for (final s in scores) '${s.day}  ${s.missed}      ${s.invented}        ${s.misnamed}        ${s.agreement.toStringAsFixed(4)}',
    ].join('\n');

// ---------------------------------------------------------------------------
// Per sport, over all labelled days (docs/metrics/audit-activity-2026-11.md).
// ---------------------------------------------------------------------------

/// Recall and precision by sport. An exercise label's name column is its sport
/// (lift, bjj, - for unknown). Recall: sessions listed as exercise over at
/// least half their span; "named" when shown as that sport. Rides: an outing
/// labelled commute is kept off exercise when no listed exercise covers half
/// of it, and named when an entry over it says Commute. Precision: the share
/// of minutes listed as exercise, on labelled time (optional left out), that
/// were exercise.
List<String> sportLines(List<(DayScore, Replayed, DayFixture)> all, String labelText) {
  final labels = readLabels(labelText, {for (final (_, _, d) in all) d.day: d});
  final found = <String, int>{}, named = <String, int>{}, expected = <String, int>{};
  var rides = 0, keptOff = 0, ridesNamed = 0, exMinutes = 0, exRight = 0;
  for (final (_, r, d) in all) {
    final ls = labels[d.day]?.labels ?? const <DayLabel>[];
    final listedEx = [for (final e in r.entries) if (e.listed && _seen(e) == Seen.exercise) e];
    int covered(DayLabel l, Iterable<Entry> es) => es.fold(0, (a, e) => a + _overlap(e.a.start, e.a.end, l.start, l.end));
    for (final l in ls) {
      if (l.kind == Truth.exercise) {
        final sport = l.name ?? 'other';
        expected[sport] = (expected[sport] ?? 0) + 1;
        if (covered(l, listedEx) * 2 >= l.end - l.start) {
          found[sport] = (found[sport] ?? 0) + 1;
          if (listedEx.any((e) => _overlap(e.a.start, e.a.end, l.start, l.end) > 0 && e.label?.name == sport)) {
            named[sport] = (named[sport] ?? 0) + 1;
          }
        }
      } else if (l.kind == Truth.outing && l.name == 'commute') {
        rides++;
        if (covered(l, listedEx) * 2 < l.end - l.start) keptOff++;
        if (r.entries.any((e) => e.label == ActivityLabel.commute && _overlap(e.a.start, e.a.end, l.start, l.end) * 2 >= l.end - l.start)) {
          ridesNamed++;
        }
      }
    }
    for (final e in listedEx) {
      for (var m = e.a.start; m < e.a.end; m += 60) {
        final truth = ls.where((l) => m >= l.start && m < l.end).map((l) => l.kind).firstOrNull;
        if (truth == Truth.optional) continue;
        exMinutes++;
        if (truth == Truth.exercise) exRight++;
      }
    }
  }
  String pc(int a, int b) => b == 0 ? '-' : '${(a * 100 / b).round()} %';
  return [
    for (final s in expected.keys.toList()..sort())
      '$s: found ${found[s] ?? 0}/${expected[s]} (recall ${pc(found[s] ?? 0, expected[s]!)}), named as $s ${named[s] ?? 0}',
    'rides: kept off exercise $keptOff/$rides (${pc(keptOff, rides)}), named Commute $ridesNamed',
    'exercise precision: $exRight of $exMinutes listed minutes on labelled time (${pc(exRight, exMinutes)})',
  ];
}
