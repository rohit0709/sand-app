// What the gap numbers read from Platform, behind one small adapter. Safe to
// import from anything: the real inputs, which need the strap link, are in
// link_gap_inputs.dart and reach [TodayData] through screens/strap_entry.dart.

import 'package:store/store.dart' show StrapGap;

import '../devices/strap_contact.dart' show StrapContact;

export 'package:store/store.dart' show GapCause, StrapGap;

export '../devices/strap_contact.dart' show StrapContact;

/// Everything [TodayData] needs from the strap and the gaps record.
abstract class GapInputs {
  /// Last heard from the strap; null before the first contact.
  StrapContact? get lastContact;

  /// Hours of battery left from [pct] at the measured drain; null when no
  /// drain is known yet (`BatteryLife.hoursLeft`).
  double? hoursLeft(double pct);

  /// Fires when the contact or the gaps record changes.
  Stream<void> get changes;

  Future<List<StrapGap>> gapsBetween(DateTime from, DateTime to);

  /// Hour start (local) → minutes with worn data, 0–60; a missing key means
  /// no data.
  Future<Map<DateTime, int>> coverageByHour(DateTime from, DateTime to);
}

/// No strap (the web, or until App passes the real inputs): nothing known, so
/// no gap is ever named.
class NoGapInputs implements GapInputs {
  const NoGapInputs();
  @override
  StrapContact? get lastContact => null;
  @override
  double? hoursLeft(double pct) => null;
  @override
  Stream<void> get changes => const Stream.empty();
  @override
  Future<List<StrapGap>> gapsBetween(DateTime from, DateTime to) async => const [];
  @override
  Future<Map<DateTime, int>> coverageByHour(DateTime from, DateTime to) async => const {};
}
