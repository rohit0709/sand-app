import 'package:flutter/services.dart';

/// The phone's motion coprocessor (iOS CoreMotion, `AppDelegate.swift`):
/// steps, distance, floors, and the phone's own activity classification.
/// iOS keeps 7 days of both. Elsewhere every call returns null or empty.
abstract final class PhoneMotion {
  static const _channel = MethodChannel('sand/motion');

  /// Why the last step count came back empty, so a screen can say so
  /// instead of a bare dash; null until a count has failed.
  static MotionAccess? missing;

  static Future<PhoneSteps?> steps(DateTime from, DateTime to) async {
    final m = await _call<Map<Object?, Object?>>('steps', from, to);
    if (m == null) {
      missing = await access();
      return null;
    }
    missing = null;
    return PhoneSteps(
      steps: (m['steps'] as num?)?.toInt() ?? 0,
      distanceM: (m['distance'] as num?)?.toDouble(),
      floorsUp: (m['floorsUp'] as num?)?.toInt(),
    );
  }

  /// Activity segments from [from] to [to], oldest first. Each lasts until the
  /// next one starts.
  static Future<List<PhoneActivity>> activities(DateTime from, DateTime to) async {
    final list = await _call<List<Object?>>('activities', from, to);
    if (list == null) return const [];
    final out = <PhoneActivity>[];
    for (final e in list) {
      final m = e as Map<Object?, Object?>;
      bool f(String k) => m[k] == true;
      final kind = f('automotive')
          ? PhoneActivityKind.vehicle
          : f('cycling')
              ? PhoneActivityKind.cycling
              : f('running')
                  ? PhoneActivityKind.running
                  : f('walking')
                      ? PhoneActivityKind.walking
                      : f('stationary')
                          ? PhoneActivityKind.stationary
                          : PhoneActivityKind.unknown;
      out.add(PhoneActivity(
        start: DateTime.fromMillisecondsSinceEpoch(((m['t'] as num) * 1000).round()),
        kind: kind,
        confidence: (m['confidence'] as num?)?.toInt() ?? 0,
      ));
    }
    return out;
  }

  /// The phone's battery, 0–100, or null where unknown (Simulator, web).
  static Future<int?> battery() async {
    try {
      return await _channel.invokeMethod<int>('battery');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Whether the phone counts steps and SAND may read them.
  static Future<MotionAccess> access() async {
    final Map<Object?, Object?>? m;
    try {
      m = await _channel.invokeMethod<Map<Object?, Object?>>('available');
    } on MissingPluginException {
      return MotionAccess.unsupported;
    } on PlatformException {
      return MotionAccess.unsupported;
    }
    if (m == null || m['steps'] != true) return MotionAccess.unsupported;
    // CMAuthorizationStatus: 0 not asked, 1 restricted, 2 denied, 3 allowed.
    return switch ((m['status'] as num?)?.toInt()) {
      1 || 2 => MotionAccess.off,
      0 => MotionAccess.notAsked,
      _ => MotionAccess.allowed,
    };
  }

  static Future<T?> _call<T>(String method, DateTime from, DateTime to) async {
    try {
      return await _channel.invokeMethod<T>(method, {
        'from': from.millisecondsSinceEpoch / 1000,
        'to': to.millisecondsSinceEpoch / 1000,
      });
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

enum MotionAccess {
  allowed,
  notAsked,

  /// Motion & Fitness is turned off for SAND, or restricted.
  off,

  /// No step counter (not an iPhone, or the web build).
  unsupported;

  /// A few words for where the count would be.
  String get why => switch (this) {
        MotionAccess.off => 'Motion & Fitness is off',
        MotionAccess.unsupported => 'this phone has no step counter',
        MotionAccess.notAsked => 'waiting for Motion & Fitness',
        MotionAccess.allowed => 'no steps recorded yet',
      };

  /// The same, short enough for a tile.
  String get short => switch (this) {
        MotionAccess.off => 'Motion off',
        MotionAccess.unsupported => 'no counter',
        MotionAccess.notAsked => 'needs Motion',
        MotionAccess.allowed => 'none yet',
      };
}

class PhoneSteps {
  const PhoneSteps({required this.steps, this.distanceM, this.floorsUp});
  final int steps;
  final double? distanceM;
  final int? floorsUp;
}

enum PhoneActivityKind { stationary, walking, running, cycling, vehicle, unknown }

class PhoneActivity {
  const PhoneActivity({required this.start, required this.kind, required this.confidence});
  final DateTime start;
  final PhoneActivityKind kind;

  /// 0 low, 1 medium, 2 high (CMMotionActivityConfidence).
  final int confidence;
}
