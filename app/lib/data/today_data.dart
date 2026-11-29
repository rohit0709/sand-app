import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:store/store.dart';

import 'clock.dart';
import 'gaps.dart';
import 'nightly.dart';
import 'tank.dart';
import 'tonight.dart' show usualWake;

/// Today's tank and the sleep picture, loaded once and shared by every tab,
/// so the strap data is read once rather than once per tab. [strap] gives
/// the last contact and the gaps record for [gap] (`strapGapInputs`,
/// screens/strap_entry.dart).
class TodayData extends ChangeNotifier {
  TodayData(AppDatabase db, {GapInputs strap = const NoGapInputs()}) : _strap = strap {
    _tankSub = watchTank(db).listen(
      (t) {
        tank = t.tank;
        day = t.day;
        loaded = true;
        notifyListeners();
        _refreshGap();
      },
      onError: (Object _) {},
    );
    _nightSub = db.watchRecentNights(limit: 1).listen((rows) async {
      final pic = rows.isEmpty ? null : await loadSleepPicture(db);
      if (_disposed) return;
      anyNight = rows.isNotEmpty;
      picture = pic;
      notifyListeners();
      _refreshGap();
    });
    _strapSub = _strap.changes.listen((_) => _refreshGap());
    // "Probably flat" and "not seen" arrive with the clock, not with data.
    _tick = Timer.periodic(const Duration(minutes: 5), (_) => _refreshGap());
  }

  final GapInputs _strap;
  late final StreamSubscription<TodayNumbers> _tankSub;
  late final StreamSubscription<Object?> _nightSub;
  late final StreamSubscription<void> _strapSub;
  late final Timer _tick;
  bool _disposed = false;

  TankToday? tank;

  /// Today measured, when there is no [tank] (no night in the last 20 h).
  /// One of the two is set once [loaded]; this one never has a Reserve.
  DayToday? day;
  SleepPicture? picture;
  bool loaded = false;
  bool anyNight = false;

  /// A strap has been heard from at least once (false with none paired).
  bool get hasStrap => _strap.lastContact != null;

  /// Which gap Today is in (docs/design/data-gaps-and-notifications.md §3).
  GapState gap = const NoGap();

  Future<void> _refreshGap() async {
    final now = appNow();
    final c = _strap.lastContact;
    final gaps = await _strap.gapsBetween(now.subtract(const Duration(days: 14)), now);
    if (_disposed) return;
    final recent = picture?.recent;
    final wake = recent == null || recent.isEmpty ? null : usualWake(recent);
    final next = gapState(
      now: now,
      contact: c,
      hoursLeft: c?.pct == null ? null : _strap.hoursLeft(c!.pct!),
      gaps: gaps,
      lastNight: picture?.last,
      usualWake: wake == null ? 7 * 60 : wake.hour * 60 + wake.minute,
    );
    if (_same(next, gap)) return;
    gap = next;
    notifyListeners();
  }

  static bool _same(GapState a, GapState b) => switch ((a, b)) {
        (ProbablyFlat a, ProbablyFlat b) => a.last.at == b.last.at,
        (NotSeen a, NotSeen b) => a.since == b.since,
        (NightCutShort a, NightCutShort b) => a.measuredUntil == b.measuredUntil && a.cause == b.cause && a.confirmed == b.confirmed,
        (DaysMissing a, DaysMissing b) => a.days == b.days && a.cause == b.cause,
        _ => a.runtimeType == b.runtimeType,
      };

  @override
  void dispose() {
    _disposed = true;
    _tankSub.cancel();
    _nightSub.cancel();
    _strapSub.cancel();
    _tick.cancel();
    super.dispose();
  }
}

/// The tabs, in tab-bar order.
enum AppTab { today, sleep, activity, nutrition, data }

/// Shares [TodayData] and lets any screen switch tabs.
class TodayScope extends InheritedNotifier<TodayData> {
  const TodayScope({super.key, required TodayData data, required this.select, required super.child})
      : super(notifier: data);

  final void Function(AppTab tab) select;

  static TodayScope _of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TodayScope>()!;
  static TodayData of(BuildContext context) => _of(context).notifier!;

  /// Switches to [tab] (for cards whose home is another tab).
  static void go(BuildContext context, AppTab tab) =>
      context.getInheritedWidgetOfExactType<TodayScope>()?.select(tab);
}
