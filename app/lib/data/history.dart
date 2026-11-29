import 'package:store/store.dart';

import 'clock.dart';
import 'nightly.dart';
import 'tank.dart';

/// A finished (or current) day as it stood at its end: the tank, the sleep
/// picture as of its night, and when the day ended.
class PastDay {
  const PastDay({required this.tank, required this.picture, required this.end, required this.isToday});
  final TankToday tank;
  final SleepPicture? picture;
  final DateTime end;
  final bool isToday;
}

DateTime dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

/// Every date that has a night (by waking day), oldest first.
Future<List<DateTime>> daysWithNights(AppDatabase db) async =>
    [for (final r in await db.nightsSince(0)) dateOnly(DateTime.fromMillisecondsSinceEpoch(r.wake * 1000))];

/// The day that woke on [date], rebuilt as it ended: at the next sleep onset,
/// at most 20 hours after waking, or now if it is still going.
Future<PastDay?> loadDay(AppDatabase db, DateTime date) async {
  final rows = await db.nightsSince(0);
  final nights = [for (final r in rows) StoredNight(r)];
  final i = nights.indexWhere((n) => dateOnly(DateTime.fromMillisecondsSinceEpoch(n.wake * 1000)) == dateOnly(date));
  if (i < 0) return null;
  final wake = DateTime.fromMillisecondsSinceEpoch(nights[i].wake * 1000);
  final now = appNow();
  var end = i + 1 < nights.length ? DateTime.fromMillisecondsSinceEpoch(nights[i + 1].onset * 1000) : now;
  final cap = wake.add(const Duration(hours: 20, minutes: -1));
  if (end.isAfter(cap)) end = cap;
  if (end.isAfter(now)) end = now;
  final tank = await loadTank(db, end);
  if (tank == null) return null;
  final picture = await loadSleepPicture(db, upToWake: nights[i].wake);
  return PastDay(tank: tank, picture: picture, end: end, isToday: i == nights.length - 1 && !end.isBefore(now));
}
