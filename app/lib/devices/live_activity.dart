import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/live_session.dart';

/// The lock screen card and Dynamic Island for an open strength session
/// (docs/design/session-logging.md §9), drawn natively by
/// `ios/SandWidgets/SessionLiveActivity.swift`. This listens to [liveSession],
/// starts the activity when a session opens, sends changes (at most one a
/// second, except when a rest starts or ends) and ends it with the session.
/// A rep button on the card arrives as `logReps`. Elsewhere it does nothing.
class LiveActivity {
  LiveActivity(this._session, {MethodChannel? channel, bool? enabled})
    : _channel = channel ?? const MethodChannel('sand/live_activity'),
      _enabled = enabled ?? (!kIsWeb && Platform.isIOS);

  final LiveSession _session;
  final MethodChannel _channel;
  final bool _enabled;

  int? _activeId;
  DateTime? _lastRestEnd;
  String? _lastKey;
  String? _lastSent;
  DateTime _lastSentAt = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _later;

  /// Call once at start-up (app.dart).
  void start() {
    if (!_enabled) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'logReps' && call.arguments is int) {
        _logReps(call.arguments as int);
      } else if (call.method == 'action' && call.arguments is Map) {
        final m = call.arguments as Map;
        final action = m['action'];
        if (action is String) {
          _action(action, m['value'] is String ? m['value'] as String : null);
        }
      }
    });
    _session.addListener(_changed);
    // Taps that arrived while the app was not running.
    unawaited(_takePending());
  }

  /// Taps taken at start-up wait for the session screen. A tap older than
  /// [kPendingTapMaxAge], or made for another session, is dropped.
  final List<_Tap> _pending = [];

  Future<void> _takePending() async {
    final p = await _call('takePending');
    if (p is! List) return;
    for (final e in p) {
      if (e is! Map || e['action'] is! String) continue;
      final secs = e['at'];
      final session = e['session'];
      // No time on it: treat it as just arrived rather than guess it is stale.
      _pending.add(
        _Tap(
          e['action'] as String,
          e['value'] is String ? e['value'] as String : null,
          secs is num
              ? DateTime.fromMillisecondsSinceEpoch((secs * 1000).round())
              : DateTime.now(),
          session is int ? session : null,
        ),
      );
    }
    _applyPending();
  }

  void _applyPending() {
    if (_pending.isEmpty) return;
    final id = _session.sessionId;
    for (final t in List.of(_pending)) {
      if (DateTime.now().difference(t.at) > kPendingTapMaxAge ||
          (t.session != null && id != null && t.session != id)) {
        _pending.remove(t);
        continue;
      }
      if (id == null || !_ready(t.action)) continue;
      _pending.remove(t);
      _action(t.action, t.value);
    }
  }

  bool _ready(String action) =>
      action == 'reps' ? _session.logReps != null : _session.bjjAction != null;

  void _action(String action, String? value) {
    if (action == 'reps') {
      final n = int.tryParse(value ?? '');
      if (n != null) _logReps(n);
    } else {
      _session.bjjAction?.call(action, value);
    }
  }

  void _logReps(int reps) {
    _session.logReps?.call(reps);
  }

  void _changed() {
    _applyPending();
    final id = _session.sessionId;
    if (id == null) {
      _later?.cancel();
      if (_activeId != null) {
        _activeId = null;
        _lastSent = null;
        _lastRestEnd = null;
        _lastKey = null;
        unawaited(_call('end'));
      }
      return;
    }
    final alive =
        _session.logCurrentSet != null ||
        _session.logReps != null ||
        _session.bjjAction != null;
    if (_activeId == null && !alive) return;
    final json = activityJson(_session);
    if (json == null || json == _lastSent) return;
    final restEnd = _session.restEnd;
    final restMoved = restEnd != _lastRestEnd;
    final key =
        '${_session.bjjPhase}|${_session.restStep}|${_session.roundIndex}';
    final keyMoved = key != _lastKey;
    final wait =
        const Duration(seconds: 1) - DateTime.now().difference(_lastSentAt);
    if (_activeId == id && !restMoved && !keyMoved && wait > Duration.zero) {
      _later?.cancel();
      _later = Timer(wait, _changed);
      return;
    }
    _later?.cancel();
    final method = _activeId == id ? 'update' : 'start';
    _activeId = id;
    _lastRestEnd = restEnd;
    _lastKey = key;
    _lastSent = json;
    _lastSentAt = DateTime.now();
    unawaited(_call(method, json));
  }

  Future<Object?> _call(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<Object?>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null; // Live Activities off or unavailable; the app is unaffected.
    }
  }
}

class _Tap {
  _Tap(this.action, this.value, this.at, this.session);
  final String action;
  final String? value;
  final DateTime at;
  final int? session;
}

/// A lock-screen tap saved while the app was closed counts for this long.
const kPendingTapMaxAge = Duration(minutes: 10);

/// The JSON for the native side, or null while the session has nothing to show
/// (no load or set yet).
String? activityJson(LiveSession s) {
  final id = s.sessionId;
  if (id == null) return null;
  final hr = s.hrCurve;
  final bpm = hr.isEmpty ? null : hr.last.round();
  if (s.sport == 'bjj') {
    final end = s.phaseEnd;
    return jsonEncode({
      'sessionId': id,
      'exercise': 'BJJ',
      'state': {
        'kind': 'bjj',
        'exercise': 'BJJ',
        'bpm': bpm,
        'bjjPhase': s.bjjPhase,
        'phaseEnd': end == null ? null : end.millisecondsSinceEpoch / 1000,
        'phaseTotal': s.phaseTotal,
        'roundIndex': s.roundIndex,
        'roundsPlanned': s.roundsPlanned,
        'roundsDone': s.roundsDone,
        'restStep': s.restStep,
        'usualGot': s.usualGot,
        'usualCaught': s.usualCaught,
        'goalText': s.goalText,
        'nextText': s.nextText,
        'sitOutNext': s.sitOutNext,
      },
    });
  }
  final kg = s.kg, exercise = s.exercise;
  if (kg == null || exercise == null) return null;
  final restEnd = s.restEnd;
  return jsonEncode({
    'sessionId': id,
    'exercise': exercise,
    'state': {
      'kind': 'strength',
      'exercise': exercise,
      'setIndex': s.setIndex,
      'setsPlanned': s.setsPlanned < 1 ? 1 : s.setsPlanned,
      'setsDone': s.setsDone,
      'kg': kg,
      'unit': s.unit ?? 'kg',
      'bar': s.bar ?? 20.0,
      'perSide': s.perSide,
      'restEnd': restEnd == null ? null : restEnd.millisecondsSinceEpoch / 1000,
      'restTotal': s.restTotal,
      'feedbackTitle': s.feedbackTitle,
      'feedbackTone': s.feedbackTone,
      'nextText': s.nextText,
      'targetReps': s.targetReps ?? 5,
      'prReps': s.prReps.toList()..sort(),
      'bpm': bpm,
    },
  });
}
