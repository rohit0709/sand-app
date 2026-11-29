import 'package:flutter/services.dart' show rootBundle;
import 'dart:convert';
import 'package:metrics/metrics.dart';

const _asset = 'assets/models/motion-cnn.json';

Future<MotionCnn?>? _loaded;

/// The wrist-motion model, loaded once from the bundled asset; null when the
/// asset is missing or unreadable (SAND then shows no motion guess).
Future<MotionCnn?> motionModel() => _loaded ??= () async {
      try {
        final text = await rootBundle.loadString(_asset);
        return MotionCnn.fromJson(jsonDecode(text) as Map<String, Object?>);
      } catch (_) {
        return null;
      }
    }();
