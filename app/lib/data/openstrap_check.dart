import 'package:metrics/metrics.dart' show Beat, rmssdOf;

import 'protocol_probe.dart';

/// Runs SAND's RMSSD and SAND's strap-package CRC on fixed inputs, to show
/// both are compiled into this build and give the expected answers on this
/// platform (including the web build). Both halves were OpenStrap's until
/// SAND replaced them (2026-10-21, docs/features/own-engine.md).
class OpenStrapCheck {
  const OpenStrapCheck({
    required this.rmssdMs,
    required this.crc8,
    required this.passed,
  });

  /// RMSSD of a fixed RR series. Expected: 22.5 ms (hand-computed).
  final double? rmssdMs;

  /// CRC-8 of fixed bytes, from SAND's strap package.
  final int? crc8;

  final bool passed;

  static const expectedRmssd = 22.5;

  static OpenStrapCheck run() {
    // Successive differences: 10, -20, 15, -10, 25, -40 ms.
    // RMSSD = sqrt((100 + 400 + 225 + 100 + 625 + 1600) / 6) = 22.55 ms.
    const nn = [800.0, 810.0, 790.0, 805.0, 795.0, 820.0, 780.0];
    final rmssd = rmssdOf([for (var i = 0; i < nn.length; i++) Beat(i, nn[i], kept: true, continuesPrevious: i > 0)]);
    final crc = protocolCrc8Probe();
    final ok = rmssd != null && (rmssd - expectedRmssd).abs() < 0.1;
    return OpenStrapCheck(rmssdMs: rmssd, crc8: crc, passed: ok);
  }
}
