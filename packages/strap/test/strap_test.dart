import 'dart:typed_data';

import 'package:strap/strap.dart';
import 'package:test/test.dart';

Uint8List hex(String s) =>
    Uint8List.fromList([for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)]);

/// Inner bytes of a synthetic record: [size] zero bytes with fields poked in.
Uint8List record(int size, void Function(ByteData v) fill) {
  final b = Uint8List(size);
  fill(ByteData.sublistView(b));
  return b;
}

/// A strap-to-phone frame around [inner] (WHOOP 5.0 marks direction 01 00).
Uint8List fromStrap(StrapGen gen, Uint8List inner) {
  final f = encodeFrame(gen, inner);
  if (gen == StrapGen.whoop5) {
    f[4] = 0x01;
    f[5] = 0x00;
    final c = crc16Modbus(f.sublist(0, 6));
    f[6] = c & 0xFF;
    f[7] = c >> 8;
  }
  return f;
}

void main() {
  group('checksums', () {
    final check = '123456789'.codeUnits;
    test('match their published check values', () {
      expect(crc8(check), 0xF4);
      expect(crc16Modbus(check), 0x4B37);
      expect(crc32(check), 0xCBF43926);
    });
  });

  group('frames', () {
    test('WHOOP 5.0 HELLO has the known 16 bytes', () {
      expect(const Commands(StrapGen.whoop5).hello(1).bytes, hex('aa0108000001e67123019101363e5c8d'));
    });

    test('WHOOP 4.0 header: length then crc8 of it; inner padded to 4', () {
      final f = const Commands(StrapGen.whoop4).getBattery(5).bytes;
      // 23 05 1a + one pad byte, + 4 CRC bytes = 8.
      expect(f.sublist(0, 4), [
        0xAA,
        8,
        0,
        crc8([8, 0]),
      ]);
      expect(f.sublist(4, 8), [0x23, 5, 0x1A, 0]);
      expect(f.length, 12);
    });

    test('a frame split anywhere, with AA inside, comes out whole', () {
      for (final gen in StrapGen.values) {
        final inner = Uint8List.fromList([Packet.reply, 1, 0x1A, 0xAA, 0xAA, 0xAA, 0, 0]);
        final bytes = [...fromStrap(gen, inner), 0, 0, ...fromStrap(gen, inner)];
        for (var cut = 1; cut < bytes.length; cut++) {
          final r = FrameReader(gen);
          final got = [...r.add(bytes.sublist(0, cut)), ...r.add(bytes.sublist(cut))];
          expect(got.length, 2, reason: '$gen cut $cut');
          expect(got.every((f) => f.valid && f.type == Packet.reply), isTrue);
          expect(got.first.inner, inner);
        }
      }
    });

    test('a corrupted payload is reported, and the next frame survives', () {
      final inner = Uint8List.fromList([Packet.history, 24, 0, 0]);
      final bad = fromStrap(StrapGen.whoop4, inner)..[5] ^= 0xFF;
      final got = FrameReader(StrapGen.whoop4).add([...bad, ...fromStrap(StrapGen.whoop4, inner)]);
      expect(got.map((f) => f.valid), [false, true]);
    });

    test('a corrupted header is skipped', () {
      final good = fromStrap(StrapGen.whoop5, Uint8List.fromList([Packet.event, 0, 3, 0]));
      final bad = Uint8List.fromList(good)..[7] ^= 1;
      final got = FrameReader(StrapGen.whoop5).add([...bad, ...good]);
      expect(got.length, 1);
      expect(got.single.valid, isTrue);
    });
  });

  group('commands', () {
    test('every builder uses an allowed opcode, none a forbidden one', () {
      for (final gen in StrapGen.values) {
        final c = Commands(gen);
        final all = [
          c.setClock(1, DateTime.utc(2026)),
          c.getClock(1),
          c.realtimeHr(1, true),
          c.sendEvents(1),
          c.getBattery(1),
          c.getExtendedBattery(1),
          c.getName(1),
          c.setName(1, 'x'),
          c.hello(1),
          c.getDataRange(1),
          c.sendHistory(1),
          c.historyResult(1, List.filled(8, 0)),
          c.buzz(1),
          c.r10r11(1, false),
          c.imuMode(1, false),
          c.startRawData(1, const Duration(minutes: 30)),
          c.stopRawData(1),
        ];
        for (final cmd in all) {
          expect(Op.sendable, contains(cmd.opcode));
          expect(Op.neverSend, isNot(contains(cmd.opcode)));
          final f = FrameReader(gen).add(cmd.bytes).single;
          expect(f.valid, isTrue);
          expect(f.opcode, cmd.opcode);
        }
      }
    });

    test('SET_CLOCK carries seconds and the 1/32768 fraction', () {
      final f = FrameReader(StrapGen.whoop4)
          .add(const Commands(StrapGen.whoop4).setClock(9, DateTime.fromMillisecondsSinceEpoch(1792245755500)).bytes)
          .single;
      final v = ByteData.sublistView(f.inner);
      expect(v.getUint32(3, Endian.little), 1792245755);
      expect(v.getUint32(7, Endian.little), 16384);
    });

    test('the two generations differ where the strap needs it', () {
      Uint8List body(StrapGen g, Command Function(Commands) f) => FrameReader(g).add(f(Commands(g)).bytes).single.inner;
      expect(body(StrapGen.whoop4, (c) => c.sendHistory(1)).sublist(3, 4), [0]);
      expect(body(StrapGen.whoop5, (c) => c.sendHistory(1)).sublist(3, 4), [0]); // padding only
      expect(body(StrapGen.whoop5, (c) => c.imuMode(1, true)).sublist(3, 5), [1, 1]);
      expect(body(StrapGen.whoop4, (c) => c.imuMode(1, true))[3], 1);
      expect(body(StrapGen.whoop5, (c) => c.startRawData(1, const Duration(minutes: 30))).sublist(3, 8), [
        2,
        0x40,
        0x77,
        0x1B,
        0,
      ]);
      expect(body(StrapGen.whoop5, (c) => c.buzz(1))[2], Op.hapticsWhoop5);
      expect(body(StrapGen.whoop4, (c) => c.buzz(1))[2], Op.hapticsWhoop4);
    });

    test('an unbounded raw-data stream cannot be built', () {
      expect(() => const Commands(StrapGen.whoop5).startRawData(1, Duration.zero), throwsArgumentError);
      expect(() => const Commands(StrapGen.whoop5).historyResult(1, [1, 2]), throwsArgumentError);
    });
  });

  group('history', () {
    test('WHOOP 4.0 layout 24 becomes a second', () {
      final inner = record(96, (v) {
        v.setUint8(0, Packet.history);
        v.setUint8(1, 24);
        v.setUint32(7, 1792245755, Endian.little);
        v.setUint8(17, 58);
        v.setUint8(18, 3);
        v.setInt16(19, 1010, Endian.little);
        v.setInt16(21, 150, Endian.little); // not a beat
        v.setInt16(23, 1030, Endian.little);
        v.setUint16(29, 700, Endian.little);
        v.setFloat32(36, 0.123456, Endian.little);
        v.setFloat32(40, -0.5, Endian.little);
        v.setFloat32(44, 0.9, Endian.little);
        v.setUint16(64, 4000, Endian.little);
        v.setUint16(70, 12, Endian.little);
      });
      final s = readHistory(StrapGen.whoop4, inner)!.second!;
      expect(s.unix, 1792245755);
      expect(s.hr, 58);
      expect(s.rrMs, [1010, 1030]);
      expect(s.gravity, [0.1235, -0.5, 0.9]);
      expect([s.ppgGreen, s.opticalRaw, s.ambientRaw], [700, 4000, 12]);
      expect(s.skinTempC, isNull);
    });

    test('WHOOP 4.0: an implausible beat count gives no beats, a NaN axis no record', () {
      final inner = record(96, (v) {
        v.setUint8(0, Packet.history);
        v.setUint8(1, 24);
        v.setUint8(18, 9);
        v.setInt16(19, 1000, Endian.little);
      });
      expect(readHistory(StrapGen.whoop4, inner)!.second!.rrMs, isEmpty);
      expect(readHistory(StrapGen.whoop4, inner)!.second!.hr, isNull);
      ByteData.sublistView(inner).setFloat32(40, double.nan, Endian.little);
      expect(readHistory(StrapGen.whoop4, inner), isNull);
    });

    test('WHOOP 4.0 layout 25 has a time but is not a second', () {
      final inner = record(76, (v) {
        v.setUint8(0, Packet.history);
        v.setUint8(1, 25);
        v.setUint32(7, 1792245000, Endian.little);
      });
      final r = readHistory(StrapGen.whoop4, inner)!;
      expect(r.unix, 1792245000);
      expect(r.second, isNull);
    });

    test('WHOOP 5.0 layout 18 becomes a second with skin temperature', () {
      final inner = record(112, (v) {
        v.setUint8(0, Packet.history);
        v.setUint8(1, 18);
        v.setUint32(7, 1792339091, Endian.little);
        v.setUint8(14, 102);
        v.setUint8(15, 2);
        v.setInt16(16, 602, Endian.little);
        v.setInt16(18, 613, Endian.little);
        v.setFloat32(37, 0.25, Endian.little);
        v.setFloat32(41, -0.75, Endian.little);
        v.setFloat32(45, 1.5, Endian.little);
        v.setInt16(65, 3412, Endian.little);
      });
      final s = readHistory(StrapGen.whoop5, inner)!.second!;
      expect(s.hr, 102);
      expect(s.rrMs, [602, 613]);
      expect(s.gravity, [0.25, -0.75, 1.5]);
      expect(s.skinTempC, 34.12);
      expect(s.ppgGreen, isNull);
      final v = ByteData.sublistView(inner)
        ..setInt16(65, -5000, Endian.little)
        ..setUint8(14, 240)
        ..setFloat32(41, 20, Endian.little);
      expect(v.lengthInBytes, 112);
      final t = readHistory(StrapGen.whoop5, inner)!.second!;
      expect([t.skinTempC, t.hr, t.gravity], [null, null, null]);
    });

    test('WHOOP 5.0 layout 26 is kept raw with its time; unknown layouts are not read', () {
      final pip = record(76, (v) {
        v.setUint8(0, Packet.history);
        v.setUint8(1, 26);
        v.setUint32(7, 5, Endian.little);
      });
      expect(readHistory(StrapGen.whoop5, pip)!.unix, 5);
      expect(readHistory(StrapGen.whoop5, pip)!.second, isNull);
      pip[1] = 99;
      expect(readHistory(StrapGen.whoop5, pip), isNull);
    });
  });

  group('live', () {
    test('realtime heart rate', () {
      final p = hex(
        '2802fb7fd36ac8764702e803fc0300000000'
        '0101',
      );
      final hr = readLiveHr(p.sublist(0, 20))!;
      expect(hr.hr, 0x47);
      expect(hr.rrMs, [1000, 1020]);
      expect(hr.onWrist, isTrue);
      expect(hr.unix, 0x6ad37ffb);
    });

    test('WHOOP 4.0 R10 motion: 100 samples per axis', () {
      final inner = record(1920, (v) {
        v.setUint8(0, Packet.realtimeRaw);
        v.setUint8(1, 10);
        v.setUint32(7, 1792245755, Endian.little);
        v.setInt16(85, -12, Endian.little);
        v.setInt16(285 + 198, 4096, Endian.little);
        v.setInt16(485 + 2, 7, Endian.little);
      });
      final m = readMotion(inner)!;
      expect(m.unix, 1792245755);
      expect([m.x.length, m.y.length, m.z.length], [100, 100, 100]);
      expect([m.x[0], m.y[99], m.z[1]], [-12, 4096, 7]);
      inner[1] = 11; // R11 is not motion
      expect(readMotion(inner), isNull);
    });

    test('WHOOP 5.0 motion buffer reads the declared count', () {
      final inner = record(1232, (v) {
        v.setUint8(0, Packet.realtimeRaw);
        v.setUint8(1, 21);
        v.setUint16(16, 50, Endian.little);
        v.setUint16(622, 50, Endian.little);
        v.setInt16(20, 4096, Endian.little);
      });
      final m = readMotion(inner)!;
      expect(m.x.length, 50);
      expect(m.x.first, 4096);
    });

    test('standard heart rate measurement', () {
      expect(readHeartRateMeasurement([0x10, 72, 0x00, 0x04])!.rrMs, [1000]);
      expect(readHeartRateMeasurement([0x11, 0x2C, 0x01])!.hr, 300);
      expect(readHeartRateMeasurement([0x00, 0]), isNull);
      expect(readHeartRateMeasurement([0x10, 72, 0x00]), isNull); // half an interval
    });
  });

  group('control', () {
    test('a WHOOP 4.0 battery reply (from this strap\'s log)', () {
      final r = readReply(hex('241b1a14011a010000000000'))!;
      expect(r.status, 1);
      expect(r.requestSeq, 0x14);
      expect(batteryNewsOfReply(StrapGen.whoop4, r)!.pct, 28.2);
    });

    test('a WHOOP 5.0 battery reply counts only on success', () {
      expect(batteryNewsOfReply(StrapGen.whoop5, readReply(hex('24011a03012f0000'))!)!.pct, 47);
      expect(batteryNewsOfReply(StrapGen.whoop5, readReply(hex('24011a03022f0000'))!), isNull);
    });

    test('HELLO reply', () {
      final body = Uint8List(104);
      final v = ByteData.sublistView(body);
      v.setUint32(1, 853, Endian.little);
      body[5] = 1;
      v.setUint32(6, 1792341563, Endian.little);
      v.setUint32(10, 16384, Endian.little);
      body.setRange(14, 18, 'AB12'.codeUnits);
      body
        ..[91] = 50
        ..[92] = 42
        ..[93] = 1
        ..[102] = 1;
      final h = Hello.read(body)!;
      expect([h.batteryPct, h.charging, h.serial, h.firmware, h.onWrist], [85, true, 'AB12', '50.42.1', true]);
      expect(h.clockMs, 1792341563500);
      expect(Hello.read(Uint8List(50)), isNull);
    });

    test('history markers carry the batch token', () {
      final end = Uint8List(24)
        ..[0] = Packet.marker
        ..[2] = 2;
      end.setRange(13, 21, [1, 2, 3, 4, 5, 6, 7, 8]);
      final m = readMarker(end)!;
      expect(m.kind, MarkerKind.historyEnd);
      expect(m.token, [1, 2, 3, 4, 5, 6, 7, 8]);
      expect(readMarker(Uint8List.fromList([Packet.marker, 0, 3, 0]))!.kind, MarkerKind.historyComplete);
    });

    test('a battery-level event: percent, millivolts, charging, the strap\'s time', () {
      final inner = Uint8List(32);
      final v = ByteData.sublistView(inner)
        ..setUint8(0, Packet.event)
        ..setUint16(2, EventId.batteryLevel, Endian.little)
        ..setUint32(4, 1792245000, Endian.little)
        ..setUint16(10, 19, Endian.little)
        ..setUint8(12, 2)
        ..setUint16(13, 605, Endian.little)
        ..setUint16(17, 3901, Endian.little)
        ..setUint8(21, 1);
      expect(v.lengthInBytes, 32);
      final e = readEvent(inner)!;
      expect(e.name, 'BATTERY_LEVEL');
      expect(e.body.length, 19);
      final n = batteryNewsOfEvent(e)!;
      expect([n.pct, n.mv, n.charging, n.at], [60.5, 3901, true, 1792245000]);
    });

    test('pack and charging events', () {
      Uint8List ev(int id) => Uint8List.fromList([Packet.event, 0, id, 0, 1, 0, 0, 0, 0, 0, 0, 0]);
      expect(batteryNewsOfEvent(readEvent(ev(EventId.packRemoved))!)!.packOn, isFalse);
      expect(batteryNewsOfEvent(readEvent(ev(EventId.chargingOn))!)!.charging, isTrue);
      expect(batteryNewsOfEvent(readEvent(ev(EventId.wristOn))!), isNull);
    });

    test('name reply (from this strap\'s log)', () {
      expect(replyName(readReply(hex('241a4c130101010c544f532077686f6f7020340000000000'))!), 'TOS whoop 4');
    });
  });
}
