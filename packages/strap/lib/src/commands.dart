// The only commands SAND sends (docs/devices/whoop-protocol.md §3). There is
// deliberately no general "send opcode X" builder.

import 'dart:typed_data';

import 'frames.dart';
import 'generation.dart';

/// Opcodes SAND sends or reads replies to.
abstract final class Op {
  static const toggleRealtimeHr = 0x03;
  static const setClock = 0x0A;
  static const getClock = 0x0B;
  static const hapticsWhoop5 = 0x13;
  static const sendHistory = 0x16;
  static const historyResult = 0x17;
  static const getBattery = 0x1A;
  static const getDataRange = 0x22;
  static const sendEvents = 0x30;
  static const r10r11Realtime = 0x3F;
  static const getName = 0x4C;
  static const setName = 0x4D;
  static const hapticsWhoop4 = 0x4F;
  static const startRawData = 0x51;
  static const stopRawData = 0x52;
  static const getExtendedBattery = 0x62;
  static const imuMode = 0x6A;
  static const hello = 0x91;

  /// Every opcode a [Command] can carry.
  static const sendable = {
    toggleRealtimeHr, setClock, getClock, hapticsWhoop5, sendHistory, historyResult, getBattery, getDataRange, //
    sendEvents, r10r11Realtime, getName, setName, hapticsWhoop4, startRawData, stopRawData, getExtendedBattery,
    imuMode, hello,
  };

  /// Persistent or destructive commands: never sent. Listed so nobody adds
  /// one to [sendable] by accident (forget bonds, force trim, reboot, power
  /// cycle, read pointer, firmware update, config and flag writes, wear
  /// override, LED, signal config, persistent optical and motion saves).
  static const neverSend = {
    0x0E, 0x0F, 0x19, 0x1D, 0x20, 0x21, 0x24, 0x25, 0x26, 0x77, 0x78, 0x8A, 0x8E, 0x8F, 0x90, 0x94, 0x95, //
    0x99, 0x9A,
  };
}

/// A framed command ready to write, with its opcode for the link's checks.
class Command {
  const Command(this.opcode, this.bytes, this.label);

  final int opcode;
  final Uint8List bytes;
  final String label;
}

/// Builds commands in one generation's envelope.
class Commands {
  const Commands(this.gen);

  final StrapGen gen;

  bool get _w5 => gen == StrapGen.whoop5;

  Command _build(int seq, int opcode, List<int> body, String label) {
    assert(Op.sendable.contains(opcode) && !Op.neverSend.contains(opcode));
    return Command(opcode, encodeFrame(gen, [Packet.command, seq & 0xFF, opcode, ...body]), label);
  }

  static List<int> _u32(int v) => [v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF];

  /// The strap's clock to [now]: unix seconds and the fraction in 1/32768 s.
  Command setClock(int seq, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    return _build(seq, Op.setClock, [..._u32(ms ~/ 1000), ..._u32((ms % 1000) * 32768 ~/ 1000)], 'SET_CLOCK');
  }

  Command getClock(int seq) => _build(seq, Op.getClock, const [], 'GET_CLOCK');

  Command realtimeHr(int seq, bool on) =>
      _build(seq, Op.toggleRealtimeHr, [on ? 1 : 0], 'TOGGLE_REALTIME_HR ${on ? 'on' : 'off'}');

  /// WHOOP 4.0: push events as they happen.
  Command sendEvents(int seq) => _build(seq, Op.sendEvents, const [1], 'SEND_EVENT_PACKETS on');

  Command getBattery(int seq) => _build(seq, Op.getBattery, const [], 'GET_BATTERY_LEVEL');

  /// WHOOP 4.0 fuel-gauge record (docs/devices/whoop4-battery.md).
  Command getExtendedBattery(int seq) => _build(seq, Op.getExtendedBattery, const [], 'GET_EXTENDED_BATTERY_INFO');

  /// WHOOP 4.0 advertising name.
  Command getName(int seq) => _build(seq, Op.getName, const [0], 'GET_ADVERTISING_NAME');

  /// WHOOP 4.0 rename, saved on the strap. [name] must be 1–15 printable
  /// ASCII characters; the caller checks.
  Command setName(int seq, String name) =>
      _build(seq, Op.setName, [1, name.length, ...name.codeUnits, 0, 0, 0, 0], 'SET_ADVERTISING_NAME "$name"');

  /// WHOOP 5.0 start-up; it ignores other commands until this is answered.
  Command hello(int seq) => _build(seq, Op.hello, const [1], 'CLIENT_HELLO');

  /// WHOOP 5.0, before each download.
  Command getDataRange(int seq) => _build(seq, Op.getDataRange, _w5 ? const [] : const [0], 'GET_DATA_RANGE');

  Command sendHistory(int seq) => _build(seq, Op.sendHistory, _w5 ? const [] : const [0], 'SEND_HISTORICAL_DATA');

  /// Confirms a saved batch with the 8-byte token from its HISTORY_END marker.
  /// The strap then frees that batch.
  Command historyResult(int seq, List<int> token) {
    if (token.length != 8) throw ArgumentError.value(token.length, 'token', 'must be 8 bytes');
    return _build(seq, Op.historyResult, [1, ...token], 'HISTORY_RESULT ok');
  }

  /// One short buzz.
  Command buzz(int seq) => _w5
      ? _build(seq, Op.hapticsWhoop5, const [1, 47, 152, 0, 0, 0, 0, 0, 0, 0, 0, 1], 'RUN_HAPTIC_PATTERN (gen5)')
      : _build(seq, Op.hapticsWhoop4, const [2, 0, 0, 0, 0], 'RUN_HAPTICS_PATTERN');

  /// WHOOP 4.0 100 Hz motion. Off is the strap's lasting off switch.
  Command r10r11(int seq, bool on) =>
      _build(seq, Op.r10r11Realtime, [on ? 1 : 0], 'SEND_R10_R11_REALTIME ${on ? 'on' : 'off'}');

  Command imuMode(int seq, bool on) =>
      _build(seq, Op.imuMode, _w5 ? [1, on ? 1 : 0] : [on ? 1 : 0], 'TOGGLE_IMU_MODE ${on ? 'on' : 'off'}');

  /// WHOOP 5.0 100 Hz motion for [length] at most (body revision 2; revision
  /// 1 has no duration and streams for a whole day).
  Command startRawData(int seq, Duration length) {
    final ms = length.inMilliseconds;
    if (ms <= 0 || ms > 86400000) throw ArgumentError.value(length, 'length', 'must be within a day');
    return _build(seq, Op.startRawData, [2, ..._u32(ms)], 'START_RAW_DATA ${length.inMinutes} min');
  }

  Command stopRawData(int seq) => _build(seq, Op.stopRawData, const [1], 'STOP_RAW_DATA');
}
