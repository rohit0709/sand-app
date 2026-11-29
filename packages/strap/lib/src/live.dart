// Live packets: realtime heart rate, 100 Hz motion and the standard Heart
// Rate Measurement (docs/devices/whoop-protocol.md §6).

import 'dart:typed_data';

import 'frames.dart';
import 'history.dart' show isWhoop5MotionBuffer;

/// WHOOP 4.0's realtime heart-rate packet (0x28), about once a second.
class LiveHr {
  const LiveHr(this.unix, this.hr, this.rrMs, this.onWrist);

  final int unix;

  /// Beats per minute as sent; 0 when the strap has no reading.
  final int hr;
  final List<int> rrMs;

  /// Null when the packet is too short to say.
  final bool? onWrist;
}

LiveHr? readLiveHr(Uint8List inner) {
  if (inner.length < 9 || inner[0] != Packet.realtimeHr) return null;
  final v = ByteData.sublistView(inner);
  final unix = v.getUint32(2, Endian.little);
  final rr = <int>[];
  // Up to four intervals at 10, 12, 14, 16; only with a set clock.
  final n = inner.length >= 12 ? inner[9] : 0;
  if (unix > 0 && n <= 4) {
    for (var i = 0; i < n && 12 + 2 * i <= inner.length; i++) {
      final ms = v.getInt16(10 + 2 * i, Endian.little);
      if (ms >= 200 && ms <= 2500) rr.add(ms);
    }
  }
  return LiveHr(unix, inner[8], rr, inner.length > 18 ? inner[18] == 1 : null);
}

/// One packet of 100 Hz motion: raw accelerometer counts, 4096 per g.
class MotionSecond {
  const MotionSecond(this.unix, this.x, this.y, this.z, {this.index = 0});

  /// The strap's second, or 0 when it did not say.
  final int unix;
  final List<int> x, y, z;

  /// Order within the second (live IMU stream only).
  final int index;

  static const countsPerG = 4096;
}

List<int> _axis(ByteData v, int from, int n) => [for (var i = 0; i < n; i++) v.getInt16(from + 2 * i, Endian.little)];

/// Reads a motion packet: WHOOP 4.0 R10 or WHOOP 5.0's motion buffer (0x2B),
/// or the live IMU stream (0x33). Null for anything else (R11 included).
MotionSecond? readMotion(Uint8List inner) {
  if (inner.length < 32) return null;
  final v = ByteData.sublistView(inner);
  if (inner[0] == Packet.realtimeRaw && isWhoop5MotionBuffer(inner)) {
    final n = v.getUint16(16, Endian.little);
    return MotionSecond(v.getUint32(7, Endian.little), _axis(v, 20, n), _axis(v, 220, n), _axis(v, 420, n));
  }
  if (inner[0] == Packet.imuStream) {
    if (inner.length < 84) return null;
    final unix = v.getUint32(4, Endian.little);
    if (unix == 0) return null;
    return MotionSecond(
      unix,
      _axis(v, 24, 10),
      _axis(v, 44, 10),
      _axis(v, 64, 10),
      index: v.getUint16(14, Endian.little),
    );
  }
  // R10: 100 samples per axis at 85, 285 and 485.
  if (inner[1] == 10 && inner.length >= 685) {
    final unix = v.getUint32(7, Endian.little);
    if (unix == 0) return null;
    return MotionSecond(unix, _axis(v, 85, 100), _axis(v, 285, 100), _axis(v, 485, 100));
  }
  return null;
}

/// The standard Bluetooth Heart Rate Measurement (0x2A37).
class HrsReading {
  const HrsReading(this.hr, this.rrMs);

  final int hr;
  final List<int> rrMs;
}

/// Reads a Heart Rate Measurement, per the Bluetooth SIG Heart Rate Service:
/// flags, then the rate (u8, or u16 when bit 0 is set), a 2-byte energy field
/// when bit 3 is set, then beat intervals in 1/1024 s when bit 4 is set.
/// Null for a rate of 0 (no reading) or a malformed value.
HrsReading? readHeartRateMeasurement(List<int> value) {
  if (value.length < 2) return null;
  final flags = value[0];
  var at = 1;
  final int hr;
  if (flags & 0x01 != 0) {
    if (value.length < 3) return null;
    hr = value[1] | value[2] << 8;
    at = 3;
  } else {
    hr = value[1];
    at = 2;
  }
  if (hr == 0 || hr > 300) return null;
  if (flags & 0x08 != 0) {
    if (at + 2 > value.length) return null;
    at += 2;
  }
  final rr = <int>[];
  if (flags & 0x10 != 0) {
    if ((value.length - at).isOdd) return null;
    for (; at + 1 < value.length; at += 2) {
      final ticks = value[at] | value[at + 1] << 8;
      if (ticks > 0) rr.add((ticks * 1000 + 512) ~/ 1024);
    }
  }
  return HrsReading(hr, rr);
}
