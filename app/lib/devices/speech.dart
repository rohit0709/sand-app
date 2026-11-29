import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Spoken cues through the iPhone's speech synthesizer (ios/Runner/SandMap.swift),
/// ducking music while it talks. Silent where there is no native side.
abstract final class Speech {
  static const _channel = MethodChannel('sand/speech');

  /// What was said, for tests.
  @visibleForTesting
  static final said = <String>[];

  static Future<void> say(String text) async {
    said.add(text);
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      await _channel.invokeMethod('say', {'text': text});
    } catch (_) {}
  }

  static Future<void> stop() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      await _channel.invokeMethod('stop');
    } catch (_) {}
  }
}
