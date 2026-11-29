import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:store/store.dart';

import 'phone_motion.dart';
import 'phone_speed.dart';

/// When to record speed (docs/features/activity-detection-fixes.md, change 1):
/// a stretch opens when the phone says vehicle or cycling, or "unknown" (not
/// still) for [unknownFor], or when the strap's heart-rate trigger is
/// recording. It closes once neither holds for [settleAfter], after [cap], or
/// when no sample in the first [stillAfter] was faster than a walk ("still":
/// a gym session needs no GPS). After a cap or "still", only a new vehicle or
/// cycling reading, or both signals clearing, opens the next one.
class SpeedStretch {
  SpeedStretch({
    this.unknownFor = const Duration(minutes: 2),
    this.settleAfter = const Duration(minutes: 5),
    this.cap = const Duration(hours: 3),
    this.stillAfter = const Duration(minutes: 10),
    this.walkMps = 2.0,
  });

  final Duration unknownFor;
  final Duration settleAfter;
  final Duration cap;
  final Duration stillAfter;

  /// Faster than this is more than a walk (7.2 km/h).
  final double walkMps;

  DateTime? openedAt;
  DateTime? _quietSince;
  bool _moved = false;

  /// Set after a cap or "still": the phone reading that was current then.
  DateTime? _blockedAt;
  bool get open => openedAt != null;

  /// Whether the phone's latest reading says it is moving fast enough for
  /// speed to matter.
  bool phoneMoving(List<PhoneActivity> recent, DateTime now) {
    if (recent.isEmpty) return false;
    final last = recent.reduce((a, b) => b.start.isAfter(a.start) ? b : a);
    return switch (last.kind) {
      PhoneActivityKind.vehicle || PhoneActivityKind.cycling => true,
      PhoneActivityKind.unknown => now.difference(last.start) >= unknownFor,
      _ => false,
    };
  }

  /// One check. [latest] is the phone's newest reading (null if none);
  /// [fastest] the fastest speed recorded since the last check. Returns
  /// "open", or the reason the stretch closed, or null when nothing changed.
  String? update(DateTime now, {required bool moving, required bool hrRaised, PhoneActivity? latest, double? fastest}) {
    final wanted = moving || hrRaised;
    if (!open) {
      if (_blockedAt != null) {
        final fresh = latest != null &&
            latest.start.isAfter(_blockedAt!) &&
            (latest.kind == PhoneActivityKind.vehicle || latest.kind == PhoneActivityKind.cycling);
        if (wanted && !fresh) return null;
        _blockedAt = null;
      }
      if (!wanted) return null;
      openedAt = now;
      _quietSince = null;
      _moved = false;
      return 'open';
    }
    if (fastest != null && fastest > walkMps) _moved = true;
    if (now.difference(openedAt!) >= cap) return _close(now, 'cap', block: true);
    // A car stuck in traffic says "vehicle" without moving; only the other
    // reasons to open (heart rate, "unknown") end as still.
    final vehicle = latest?.kind == PhoneActivityKind.vehicle || latest?.kind == PhoneActivityKind.cycling;
    if (!_moved && !vehicle && now.difference(openedAt!) >= stillAfter) return _close(now, 'still', block: true);
    if (wanted) {
      _quietSince = null;
      return null;
    }
    _quietSince ??= now;
    if (now.difference(_quietSince!) >= settleAfter) return _close(now, 'settled', block: false);
    return null;
  }

  String _close(DateTime now, String reason, {required bool block}) {
    openedAt = null;
    _quietSince = null;
    _blockedAt = block ? now : null;
    return reason;
  }
}

/// Runs [SpeedStretch] every 30 s and stores what the phone records in
/// `speed_samples` (kept 90 days).
class SpeedCapture extends ChangeNotifier {
  SpeedCapture(this.db, {required this.hrRaised});

  final AppDatabase db;

  /// Whether the strap's heart-rate trigger is recording (MotionCapture).
  final bool Function() hrRaised;
  final stretch = SpeedStretch();
  static const keepDays = 90;

  /// Why the last stretch could not record, e.g. "permission"; null if it did.
  String? blocked;

  /// The last finished stretch, one line, for the strap screen.
  String? lastSummary;
  int _samples = 0;
  Timer? _tick;
  bool _busy = false;

  /// Simulator check only (`--dart-define=SAND_FORCE_SPEED=true`): treat the
  /// phone as moving, since the Simulator has no motion chip.
  static const _force = bool.fromEnvironment('SAND_FORCE_SPEED');

  Future<void> start() async {
    await PhoneSpeed.stop(); // nothing survives an app restart half-open
    final cut = DateTime.now().subtract(const Duration(days: keepDays)).millisecondsSinceEpoch ~/ 1000;
    await db.pruneSpeed(cut);
    _tick = Timer.periodic(const Duration(seconds: 30), (_) => _check());
  }

  Future<void> _check() async {
    if (_busy) return;
    _busy = true;
    try {
      final now = DateTime.now();
      final recent = await PhoneMotion.activities(now.subtract(const Duration(hours: 1)), now);
      final latest = recent.isEmpty ? null : recent.reduce((a, b) => b.start.isAfter(a.start) ? b : a);
      final fastest = await _store();
      final event = stretch.update(
        now,
        moving: _force || stretch.phoneMoving(recent, now),
        hrRaised: hrRaised(),
        latest: latest,
        fastest: fastest,
      );
      if (event == 'open') {
        blocked = await PhoneSpeed.start(stretch.cap);
        _samples = 0;
        notifyListeners();
      } else if (event != null) {
        await PhoneSpeed.stop();
        await _store();
        lastSummary = '$_samples speed samples ($event)';
        notifyListeners();
      }
    } finally {
      _busy = false;
    }
  }

  /// Saves what the phone has recorded; returns the fastest speed in it.
  Future<double?> _store() async {
    final list = await PhoneSpeed.take();
    if (list.isEmpty) return null;
    await db.insertSpeedSamples([
      for (final s in list) SpeedSamplesCompanion.insert(t: Value(s.t), speedMps: Value(s.speedMps), accuracyM: s.accuracyM),
    ]);
    _samples += list.length;
    double? fastest;
    for (final s in list) {
      if (s.speedMps != null && (fastest == null || s.speedMps! > fastest)) fastest = s.speedMps;
    }
    return fastest;
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }
}
