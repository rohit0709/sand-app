import '../data/clock.dart';
import '../data/nightly.dart';
import '../data/tank.dart';
import '../data/tonight.dart';
import '../data/verdict.dart';
import '../devices/notify/engine.dart' show BoutNews, MorningNews;
import '../data/findings.dart' show hm;

// What the app tells the notification engine (docs/design/
// data-gaps-and-notifications.md §4.2), worded here because screens own the
// words; the engine decides when.

/// This morning's night, worded for N9. Null before a night is scored or when
/// the night is not today's. While Reserve is learning it says the sleep and
/// how many nights are in (§4.2).
MorningNews? morningNews(TankToday? t, SleepPicture? pic, {DateTime? now}) {
  if (t == null || pic == null) return null;
  now ??= appNow();
  final wake = DateTime.fromMillisecondsSinceEpoch(t.night.wake * 1000);
  final score = t.morning.score;
  if (score == null) {
    final eff = (t.night.efficiency * 100).round();
    final have = t.morning.baselineNights;
    return MorningNews(
      wake: wake,
      title: 'Slept ${hm(t.night.asleep)} · $eff % of time in bed',
      body: '${t.relearnNightsToGo != null ? 'Re-learning' : 'Learning'} your normal: $have of 7 nights.',
    );
  }
  final plan = TonightPlan.of(pic, tank: t);
  final sentence = todaySentence(TodayVerdictInput(
    tank: t,
    picture: pic,
    plan: plan,
    now: now,
    anyNight: true,
    nextPlannedCost: null,
    lastSession: null,
    tonightEarlierMin: null,
  ));
  return MorningNews(wake: wake, title: 'Reserve ${score.round()} · ${todayWord(t)}', body: sentence);
}

/// Today's detected bouts for N15, with the time each end is certain
/// (`LoadBout.endCertainAt`, S7). A bout is confirmed once it has an answer.
List<BoutNews> boutNews(TankToday? t, [DayToday? d]) => [
      for (final b in t?.bouts ?? d?.bouts ?? const <LoadBout>[])
        BoutNews(
          id: '${b.start.millisecondsSinceEpoch ~/ 1000}',
          start: b.start,
          end: b.end,
          endCertainAt: b.endCertainAt,
          label: _plain(b.label),
          loadPts: b.points,
          confirmed: !b.needsAnswer || b.session != null,
        ),
    ];

/// "Run" → "run"; "Lift?" → "possible lift".
String _plain(String label) {
  final guessed = label.endsWith('?');
  final w = (guessed ? label.substring(0, label.length - 1) : label).toLowerCase();
  return guessed ? 'possible $w' : w;
}

