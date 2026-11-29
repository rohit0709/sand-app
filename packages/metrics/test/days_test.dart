// The activity replay on labelled days: no day may do worse than its
// baseline (docs/metrics/41-activity-detection.md, "Replay on labelled days").
// The labelled days are personal data, kept in ~/sand-data/replay (or
// SAND_REPLAY_DIR), never in git; without them only the made-up day runs.
// See every entry with: dart run tool/check_activities.dart --days
import 'dart:io';

import 'package:test/test.dart';

import 'days/replay.dart';

/// A made-up day, one row per minute (see DayFixture.rows): idle at 72 bpm,
/// a 12-min walk then 15 min riding (at 30 km/h), an hour of gym, 30 min of scattered
/// stillness among arm swings (not a nap), and a 50-min nap with one shift.
DayFixture _synthetic() {
  const t0 = 1893456000; // 2030-01-01 00:00 UTC
  final rows = <List>[];
  for (var m = 0; m < 480; m++) {
    final (int hr, double move, double most, String? phone, int? steps) = switch (m) {
      >= 98 && < 110 => (105, 12.0, 40.0, 'walking', 100),
      >= 110 && < 125 => (115, 2.0, 8.0, 'unknown', 1),
      >= 180 && < 240 => ((m ~/ 3).isEven ? 125 : 105, 8.0, 40.0, 'stationary', 0),
      >= 300 && < 330 => (70, m.isEven ? 0.05 : 2.0, m.isEven ? 0.2 : 60.0, null, null),
      >= 360 && < 410 => (62, m == 385 ? 4.0 : 0.05, m == 385 ? 80.0 : 0.2, null, null),
      _ => (72, 2.5, 15.0, null, null),
    };
    // GPS speed while riding, as fixtures from 21 Oct carry it.
    final speed = m >= 110 && m < 125 ? 30.0 : null;
    rows.add([t0 + m * 60, 60, 60, hr.toDouble(), move, most, 0.5, 0.3, 0.6, phone, steps, speed]);
  }
  return DayFixture('synthetic', Duration.zero, t0, t0 + 480 * 60, 50, 200, rows);
}

const _syntheticLabels = '''
synthetic  01:38  02:05  outing    commute  walk then ride
synthetic  03:00  04:00  exercise  -        gym
synthetic  06:00  06:50  nap       -        nap
synthetic  nonap
''';

void main() {
  test('a made-up day: the commute is named, the gym listed, the real nap found, the fake one not', () {
    final (s, _, _) = replayDays({'synthetic': _synthetic()}, _syntheticLabels).single;
    expect(s.passes, isTrue, reason: '${s.line}\n${s.notes.join('\n')}');
    expect(s.found, 2);
  });

  final dir = daysDir();
  if (dir == null) {
    test('labelled days', () {}, skip: 'no labelled days in ~/sand-data/replay (or SAND_REPLAY_DIR): skipped');
    return;
  }
  final base = readBaseline(File('${dir.path}/baseline.txt'));
  for (final (s, _, _) in replayAll(dir)) {
    test('${s.day} is no worse than its baseline', () {
      final b = base[s.day];
      expect(b, isNotNull, reason: 'no baseline for ${s.day}: run the tool with --write-baseline');
      final why = '${s.line}\n${s.notes.join('\n')}';
      expect(s.missed, lessThanOrEqualTo(b!.$1), reason: why);
      expect(s.invented, lessThanOrEqualTo(b.$2), reason: why);
      expect(s.misnamed, lessThanOrEqualTo(b.$3), reason: why);
      expect(s.agreement, greaterThanOrEqualTo(b.$4 - 0.001), reason: why);
    });
  }
}
