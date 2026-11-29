import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:metrics/metrics.dart' show CaptureEvent, CaptureTrigger;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';
import 'package:strap/strap.dart' show MotionSecond;

import 'whoop4_link.dart';

/// Records the strap's 100 Hz motion while an activity is happening (spec 44,
/// step 0): live heart rate held up starts the stream, settled heart rate
/// stops it, and every second of motion is saved. Raw motion is kept 90 days.
class MotionCapture extends ChangeNotifier {
  MotionCapture(this.db, this.link);

  final AppDatabase db;
  final Whoop4Link link;
  final trigger = CaptureTrigger();

  /// Daytime resting and maximum heart rate for the trigger's bar, from
  /// today's tank; sensible defaults until the first day is analysed.
  double restingHr = 60;
  double hrMax = 190;

  /// The owner can turn capture off (You › Strap).
  bool enabled = true;
  static const _prefEnabled = 'motion_capture_enabled';
  static const keepDays = 90;

  int? _captureId;
  DateTime? since;
  int seconds = 0;

  /// The last finished capture, one line, for the strap screen.
  String? lastSummary;
  final Map<int, MotionSecondsCompanion> _buffer = {};
  DateTime? _lastHrAt;
  Timer? _tick;

  /// When the link dropped mid-capture. The link drops for seconds to a couple
  /// of minutes several times a day and comes back by itself (2026-10-20: five
  /// drops in an 88-min gym session). Ending the capture there lost the rest of
  /// the session, because the trigger then needs 2 unbroken raised minutes
  /// again, which rests between sets rarely give. So a capture stays open for
  /// [_dropGrace] and the stream is switched back on when the link returns.
  DateTime? _lostAt;
  static const _dropGrace = Duration(minutes: 5);

  /// Link drops bridged in the current capture, for the summary line.
  int _drops = 0;
  bool _warnedCount = false;

  bool get capturing => _captureId != null;

  Future<void> start() async {
    enabled = (await SharedPreferences.getInstance()).getBool(_prefEnabled) ?? true;
    await db.closeOpenMotionCaptures();
    final cut = DateTime.now().subtract(const Duration(days: keepDays)).millisecondsSinceEpoch ~/ 1000;
    await db.pruneMotion(cut);
    link.onMotion = _onFrame;
    // Live heart rate arrives about once a second; checking every 5 s is plenty
    // for a 2-minute start and a 5-minute stop.
    _tick = Timer.periodic(const Duration(seconds: 5), (_) => _check());
  }

  Future<void> setEnabled(bool on) async {
    enabled = on;
    (await SharedPreferences.getInstance()).setBool(_prefEnabled, on);
    if (!on && capturing) await _end('off');
    if (!on) trigger.reset();
    notifyListeners();
  }

  Future<void> _check() async {
    if (link.phase != LinkPhase.live) {
      if (!capturing) {
        trigger.reset();
        return;
      }
      final lost = _lostAt ??= DateTime.now();
      await _flush();
      if (DateTime.now().difference(lost) >= _dropGrace) {
        await _end('disconnected', at: lost);
        trigger.reset();
      }
      return;
    }
    if (_lostAt != null) {
      _lostAt = null;
      if (capturing) {
        _drops++;
        await link.startMotionStream();
      }
    }
    // The fresher of the strap's own HR packets and the standard service.
    var at = link.hrAt, hr = link.hr;
    if (link.hrsAt != null && (at == null || link.hrsAt!.isAfter(at))) {
      at = link.hrsAt;
      hr = link.hrsHr;
    }
    if (at == null || hr == null || at == _lastHrAt) return;
    if (DateTime.now().difference(at).inSeconds > 30) return; // stale
    _lastHrAt = at;
    if (!enabled) return;
    switch (trigger.update(at, hr, restingHr: restingHr, hrMax: hrMax)) {
      case CaptureEvent.start:
        await _begin();
      case CaptureEvent.stop:
        await _end('settled');
      case CaptureEvent.cap:
        await _end('cap');
      case null:
        break;
    }
    if (capturing) await _flush();
  }

  String get _device => link.savedId ?? 'strap';

  Future<void> _begin() async {
    final now = DateTime.now();
    _captureId = await db.startMotionCapture(_device, now.millisecondsSinceEpoch ~/ 1000);
    since = now;
    seconds = 0;
    _drops = 0;
    _lostAt = null;
    await link.startMotionStream();
    notifyListeners();
  }

  Future<void> _end(String reason, {DateTime? at}) async {
    final id = _captureId;
    if (id == null) return;
    _captureId = null;
    _lostAt = null;
    if (link.motionStreaming) await link.stopMotionStream();
    await _flush();
    final end = at ?? DateTime.now();
    await db.endMotionCapture(id, endUtc: end.millisecondsSinceEpoch ~/ 1000, reason: reason, seconds: seconds);
    final mins = end.difference(since!).inMinutes;
    final drops = _drops == 0 ? '' : ', ${_drops == 1 ? '1 link drop' : '$_drops link drops'} bridged';
    lastSummary = '$mins min from ${_hhmm(since!)}, $seconds s of motion ($reason$drops)';
    since = null;
    notifyListeners();
  }

  void _onFrame(MotionSecond f) {
    if (!capturing) return;
    final xs = f.x, ys = f.y, zs = f.z;
    final n = xs.length;
    if (n != 100 && !_warnedCount) {
      _warnedCount = true;
      debugPrint('[motion] frame with $n samples per axis');
    }
    final ts = f.unix > 0 ? f.unix : DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (_buffer.containsKey(ts)) return; // the strap sometimes sends a second twice
    final blob = ByteData(n * 6);
    for (var i = 0; i < n; i++) {
      blob.setInt16(2 * i, xs[i], Endian.little);
      blob.setInt16(2 * (n + i), ys[i], Endian.little);
      blob.setInt16(2 * (2 * n + i), zs[i], Endian.little);
    }
    _buffer[ts] = MotionSecondsCompanion.insert(
      deviceId: _device,
      tsEpoch: ts,
      count: n,
      countsPerG: MotionSecond.countsPerG.toDouble(),
      samples: blob.buffer.asUint8List(),
    );
    seconds++;
    if (seconds % 30 == 0) notifyListeners();
  }

  Future<void> _flush() async {
    if (_buffer.isEmpty) return;
    final rows = _buffer.values.toList();
    _buffer.clear();
    await db.insertMotionSeconds(rows);
  }

  static String _hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }
}
