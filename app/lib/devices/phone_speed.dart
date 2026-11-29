import 'package:flutter/services.dart';

/// Location updates for speed (`AppDelegate.swift`, SandSpeed). Elsewhere
/// every call does nothing, so Android can add its own later.
abstract final class PhoneSpeed {
  static const _channel = MethodChannel('sand/speed');

  /// Starts updates, stopping by themselves after [cap]. Returns null when
  /// they run, else why not: "permission" (Location is off or never asked),
  /// "background" ("While using" only, and SAND is not open), "unavailable".
  static Future<String?> start(Duration cap) async {
    try {
      return await _channel.invokeMethod<String>('start', {'capSeconds': cap.inSeconds});
    } on MissingPluginException {
      return 'unavailable';
    } on PlatformException {
      return 'unavailable';
    }
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  /// Samples recorded since the last call: (unix s, m/s or null, accuracy m).
  static Future<List<({int t, double? speedMps, double accuracyM})>> take() async {
    final List<Object?>? list;
    try {
      list = await _channel.invokeMethod<List<Object?>>('take');
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
    return [
      for (final e in list ?? const [])
        if (e is List && e.length == 3)
          (
            t: (e[0] as num).floor(),
            speedMps: (e[1] as num?)?.toDouble(),
            accuracyM: (e[2] as num).toDouble(),
          ),
    ];
  }
}
