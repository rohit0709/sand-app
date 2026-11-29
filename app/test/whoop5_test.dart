import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:strap/strap.dart';
import 'package:training_os/devices/whoop4_link.dart';

/// A synthetic WHOOP 5.0 per-second record (layout 18), framed as the strap
/// sends it (direction bytes 01 00).
Uint8List _v18Frame() {
  final inner = Uint8List(112);
  ByteData.sublistView(inner)
    ..setUint8(0, Packet.history)
    ..setUint8(1, 18)
    ..setUint32(7, 1780916150, Endian.little)
    ..setUint8(14, 102)
    ..setUint8(15, 2)
    ..setInt16(16, 602, Endian.little)
    ..setInt16(18, 613, Endian.little)
    ..setFloat32(37, 0.1, Endian.little)
    ..setFloat32(41, -0.2, Endian.little)
    ..setFloat32(45, 0.97, Endian.little)
    ..setInt16(65, 3350, Endian.little);
  final f = encodeFrame(StrapGen.whoop5, inner);
  f[4] = 1;
  f[5] = 0;
  final c = crc16Modbus(f.sublist(0, 6));
  f[6] = c & 0xFF;
  f[7] = c >> 8;
  return f;
}

void main() {
  test('a WHOOP 5.0 record arrives in chunks, reassembles and becomes a sample', () {
    final bytes = _v18Frame();
    final r = FrameReader(StrapGen.whoop5);
    // Bluetooth delivers it in pieces.
    final frames = [...r.add(bytes.sublist(0, 40)), ...r.add(bytes.sublist(40))];
    expect(frames, hasLength(1));
    expect(frames.single.valid, isTrue);
    expect(frames.single.type, Packet.history);
    final s = strapSampleOf(readHistory(StrapGen.whoop5, frames.single.inner)!.second!, 'strap');
    expect(s.tsEpoch, 1780916150);
    expect(s.hr, 102);
    expect(s.rrMs, [602, 613]);
    // Gravity: three axes, about 1 g in total.
    final g = [s.accelX!, s.accelY!, s.accelZ!];
    expect(g.fold<double>(0, (a, v) => a + v * v), closeTo(1, 0.2));
    expect(s.skinTempC, 33.5);
    expect(s.layoutVersion, 18);
    expect(s.ppgGreen, isNull);
  });

  test('gen5 commands use the gen5 envelope', () {
    const c = Commands(StrapGen.whoop5);
    // The HELLO a WHOOP 5.0 needs before anything else.
    expect(c.hello(1).bytes, [0xaa, 0x01, 0x08, 0x00, 0x00, 0x01, 0xe6, 0x71, 0x23, 0x01, 0x91, 0x01, 0x36, 0x3e, 0x5c, 0x8d]);
    final ack = c.historyResult(5, List.filled(8, 1)).bytes;
    expect(ack[0], 0xAA);
    expect(ack[1], 0x01); // gen5 header, not gen4's length byte
  });
}
