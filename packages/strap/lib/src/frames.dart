// Frames: header, padded inner bytes, CRC-32 trailer
// (docs/devices/whoop-protocol.md §2).

import 'dart:typed_data';

import 'checksums.dart';
import 'generation.dart';

/// Packet types: the first inner byte.
abstract final class Packet {
  static const command = 0x23;
  static const reply = 0x24;
  static const realtimeHr = 0x28;
  static const realtimeRaw = 0x2B;
  static const history = 0x2F;
  static const event = 0x30;
  static const marker = 0x31;
  static const consoleLog = 0x32;
  static const imuStream = 0x33;

  static String name(int type) => switch (type) {
    command => 'COMMAND',
    reply => 'CMD_RESPONSE',
    realtimeHr => 'REALTIME_DATA',
    realtimeRaw => 'REALTIME_RAW',
    history => 'HISTORICAL',
    event => 'EVENT',
    marker => 'METADATA',
    consoleLog => 'CONSOLE_LOGS',
    imuStream => 'IMU_STREAM',
    _ => 'TYPE_0x${type.toRadixString(16)}',
  };
}

/// One frame from the strap.
class Frame {
  Frame(this.inner, {required this.headerOk, required this.crcOk});

  /// Inner bytes with their zero padding, as the CRC-32 covers them and as
  /// raw packets are stored.
  final Uint8List inner;
  final bool headerOk;
  final bool crcOk;

  bool get valid => headerOk && crcOk;
  int get type => inner.isEmpty ? -1 : inner[0];
  int get opcode => inner.length > 2 ? inner[2] : -1;
}

const int _start = 0xAA;

/// Wraps [inner] (packet type first) in [gen]'s envelope, phone to strap.
Uint8List encodeFrame(StrapGen gen, List<int> inner) {
  final padded = (inner.length + 3) & ~3;
  final length = padded + 4;
  final h = gen.headerLength;
  final out = Uint8List(h + length);
  out[0] = _start;
  if (gen == StrapGen.whoop5) {
    out[1] = 0x01; // frame revision
    out[2] = length & 0xFF;
    out[3] = length >> 8;
    out[4] = 0x00; // direction: phone to strap
    out[5] = 0x01;
    final c = crc16Modbus(out.sublist(0, 6));
    out[6] = c & 0xFF;
    out[7] = c >> 8;
  } else {
    out[1] = length & 0xFF;
    out[2] = length >> 8;
    out[3] = crc8([out[1], out[2]]);
  }
  out.setRange(h, h + inner.length, inner);
  final c = crc32(Uint8List.sublistView(out, h, h + padded));
  ByteData.sublistView(out).setUint32(h + padded, c, Endian.little);
  return out;
}

bool _headerOk(StrapGen gen, List<int> b) =>
    gen == StrapGen.whoop5 ? crc16Modbus(b.sublist(0, 6)) == (b[6] | b[7] << 8) : crc8([b[1], b[2]]) == b[3];

int _declared(StrapGen gen, List<int> b) => gen == StrapGen.whoop5 ? b[2] | b[3] << 8 : b[1] | b[2] << 8;

/// Cuts frames out of one characteristic's notifications. Notifications split
/// frames anywhere and sensor bytes contain 0xAA, so frames are cut by their
/// length field. One reader per characteristic per connection.
class FrameReader {
  FrameReader(this.gen);

  final StrapGen gen;
  final List<int> _buf = [];

  /// Times a byte was skipped to find the next frame start.
  int skips = 0;

  static const _maxFrame = 4096;

  /// Adds one notification; returns every frame now complete, including
  /// frames whose CRC-32 failed (so a history batch can be left unconfirmed).
  List<Frame> add(List<int> chunk) {
    _buf.addAll(chunk);
    final out = <Frame>[];
    final h = gen.headerLength;
    while (_buf.length >= h + 4) {
      if (_buf[0] != _start) {
        _skip();
        continue;
      }
      final declared = _declared(gen, _buf);
      final total = h + declared;
      // A failed header check means the length is not to be trusted.
      if (declared < 4 || total > _maxFrame || !_headerOk(gen, _buf)) {
        _skip();
        continue;
      }
      if (_buf.length < total) break;
      final inner = Uint8List.fromList(_buf.sublist(h, total - 4));
      final stored = _buf[total - 4] | _buf[total - 3] << 8 | _buf[total - 2] << 16 | _buf[total - 1] << 24;
      final ok = stored == crc32(inner);
      out.add(Frame(inner, headerOk: true, crcOk: ok));
      if (!ok) {
        // The length itself may be what was corrupted: step one byte, not
        // the whole frame, so frames packed behind it are not lost.
        _skip();
        continue;
      }
      _buf.removeRange(0, total);
      var zeros = 0;
      while (zeros < _buf.length && _buf[zeros] == 0) {
        zeros++;
      }
      _buf.removeRange(0, zeros);
    }
    if (_buf.length > 2 * _maxFrame) _buf.clear();
    return out;
  }

  void _skip() {
    skips++;
    final next = _buf.indexOf(_start, 1);
    if (next < 0) {
      _buf.clear();
    } else {
      _buf.removeRange(0, next);
    }
  }
}
