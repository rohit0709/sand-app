/// When to record the strap's 100 Hz motion (spec 44, step 0): heart rate held
/// up for [startAfter] starts a capture, settled for [stopAfter] ends it.
///
/// The bar is 30 % of heart-rate reserve from the daytime resting rate, the
/// same "active minute" bar as spec 41 step 2 (ACSM light and up). It sits
/// below the 40 % activity floor on purpose: capture costs about 0.3 % strap
/// battery an hour (spec 44, E1), so an easy walk is worth recording too.
class CaptureTrigger {
  CaptureTrigger({
    this.startAfter = const Duration(minutes: 2),
    this.stopAfter = const Duration(minutes: 5),
    this.maxLength = const Duration(hours: 3),
    this.reserveShare = 0.30,
  });

  final Duration startAfter;
  final Duration stopAfter;

  /// A capture longer than this stops; the next one needs heart rate to settle
  /// first, so a long raised stretch (fever, heat) cannot record all day.
  final Duration maxLength;
  final double reserveShare;

  DateTime? _aboveSince;
  DateTime? _belowSince;
  DateTime? _startedAt;
  bool _capping = false;

  bool get capturing => _startedAt != null;

  /// Heart rate at or above which a second counts as raised.
  double bar(double restingHr, double hrMax) => restingHr + reserveShare * (hrMax - restingHr);

  /// Feed one live heart-rate reading. Returns [CaptureEvent.start] or
  /// [CaptureEvent.stop] when the state changes, else null. Readings may be
  /// irregular; a gap longer than [stopAfter] counts as settled.
  CaptureEvent? update(DateTime at, int hr, {required double restingHr, required double hrMax}) {
    final up = hr >= bar(restingHr, hrMax);
    if (capturing) {
      if (at.difference(_startedAt!) >= maxLength) {
        _reset();
        _capping = true;
        return CaptureEvent.cap;
      }
      if (up) {
        _belowSince = null;
        return null;
      }
      _belowSince ??= at;
      if (at.difference(_belowSince!) >= stopAfter) {
        _reset();
        return CaptureEvent.stop;
      }
      return null;
    }
    if (!up) {
      _aboveSince = null;
      _belowSince ??= at;
      // After a cap, wait for heart rate to settle before arming again.
      if (_capping && at.difference(_belowSince!) >= stopAfter) _capping = false;
      return null;
    }
    _belowSince = null;
    if (_capping) return null;
    _aboveSince ??= at;
    if (at.difference(_aboveSince!) >= startAfter) {
      _startedAt = at;
      _aboveSince = null;
      return CaptureEvent.start;
    }
    return null;
  }

  /// The link dropped: whatever was running has ended.
  void reset() {
    _reset();
    _capping = false;
  }

  void _reset() {
    _aboveSince = null;
    _belowSince = null;
    _startedAt = null;
  }
}

enum CaptureEvent { start, stop, cap }
