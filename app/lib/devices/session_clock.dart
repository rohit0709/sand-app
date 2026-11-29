import 'dart:async';

import 'package:flutter/foundation.dart';

/// Fires deadlines for a timed session (BJJ round start and end buzzes).
///
/// Each deadline is armed on a Dart [Timer] and is also re-checked by [check],
/// which the strap link calls on every packet. iOS keeps the app alive in the
/// background for Bluetooth, and a packet arrives about every second, so a
/// timer that iOS delayed is still caught within a packet. Each deadline fires
/// once, whichever of the two gets there first.
class SessionClock {
  SessionClock({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final List<_Deadline> _pending = [];

  /// Called with how late each deadline fired; for measuring (docs/tasks/B03).
  void Function(Duration late)? onFired;

  /// Fires [fire] once at [when], or at once if [when] has passed.
  void at(DateTime when, VoidCallback fire) {
    final d = _Deadline(when, fire);
    _pending.add(d);
    final wait = when.difference(_now());
    d.timer = Timer(wait.isNegative ? Duration.zero : wait, () => _fire(d));
  }

  /// Fires every deadline that is due. Call on every strap packet.
  void check() {
    final now = _now();
    for (final d in List.of(_pending)) {
      if (!d.when.isAfter(now)) _fire(d);
    }
  }

  void _fire(_Deadline d) {
    if (!_pending.remove(d)) return; // The other path got there first.
    d.timer?.cancel();
    onFired?.call(_now().difference(d.when));
    d.fire();
  }

  /// Drops every deadline that has not fired.
  void cancel() {
    for (final d in _pending) {
      d.timer?.cancel();
    }
    _pending.clear();
  }

  int get pending => _pending.length;
}

class _Deadline {
  _Deadline(this.when, this.fire);
  final DateTime when;
  final VoidCallback fire;
  Timer? timer;
}
