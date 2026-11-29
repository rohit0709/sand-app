// Command replies, history markers and events
// (docs/devices/whoop-protocol.md §3–§6).

import 'dart:typed_data';

import 'commands.dart';
import 'frames.dart';
import 'generation.dart';

int _u16(List<int> b, int at) => b[at] | b[at + 1] << 8;
int _u32(List<int> b, int at) => (b[at] | b[at + 1] << 8 | b[at + 2] << 16 | b[at + 3] << 24) & 0xFFFFFFFF;

/// A reply to a command (0x24).
class Reply {
  const Reply(this.opcode, this.inner);

  final int opcode;
  final Uint8List inner;

  /// The phone's sequence number, echoed.
  int? get requestSeq => inner.length > 3 ? inner[3] : null;

  /// 0 failed, 1 done, 2 accepted (the real reply follows), 3 not supported.
  int? get status => inner.length > 4 ? inner[4] : null;

  /// WHOOP 5.0 first answers "accepted", then again with the payload.
  bool get interim => status == 2;

  /// The reply body, from inner offset 5.
  Uint8List get body => inner.length > 5 ? Uint8List.sublistView(inner, 5) : Uint8List(0);
}

Reply? readReply(Uint8List inner) => inner.length < 3 || inner[0] != Packet.reply ? null : Reply(inner[2], inner);

/// WHOOP 5.0's HELLO reply.
class Hello {
  const Hello({
    required this.batteryPct,
    required this.charging,
    required this.clockSeconds,
    required this.clockFraction,
    required this.serial,
    required this.firmware,
    required this.onWrist,
  });

  final int? batteryPct;
  final bool charging;
  final int clockSeconds;

  /// 1/32768 s.
  final int clockFraction;
  final String serial;

  /// Major.minor.build.
  final String firmware;
  final bool onWrist;

  /// The strap's clock in milliseconds since 1970.
  int get clockMs => clockSeconds * 1000 + clockFraction * 1000 ~/ 32768;

  /// Reads the body of a status-1 HELLO reply ([Reply.body]).
  static Hello? read(Uint8List body) {
    if (body.length < 104) return null;
    final serial = StringBuffer();
    for (var i = 14; i < 25 && body[i] != 0; i++) {
      if (body[i] < 0x20 || body[i] > 0x7E) {
        serial.clear();
        break;
      }
      serial.writeCharCode(body[i]);
    }
    final pct = _u32(body, 1) ~/ 10;
    return Hello(
      batteryPct: pct <= 100 ? pct : null,
      charging: body[5] & 1 != 0,
      clockSeconds: _u32(body, 6),
      clockFraction: _u32(body, 10),
      serial: serial.toString(),
      firmware: '${body[91]}.${body[92]}.${body[93]}',
      onWrist: body[102] == 1,
    );
  }
}

enum MarkerKind { historyStart, historyEnd, historyComplete, other }

/// A history marker (0x31).
class HistoryMarker {
  const HistoryMarker(this.kind, this.token);

  final MarkerKind kind;

  /// HISTORY_END only: the 8 bytes that confirm the batch.
  final Uint8List? token;

  String get name => switch (kind) {
    MarkerKind.historyStart => 'HISTORY_START',
    MarkerKind.historyEnd => 'HISTORY_END',
    MarkerKind.historyComplete => 'HISTORY_COMPLETE',
    MarkerKind.other => 'META',
  };
}

HistoryMarker? readMarker(Uint8List inner) {
  if (inner.length < 3 || inner[0] != Packet.marker) return null;
  final kind = switch (inner[2]) {
    1 => MarkerKind.historyStart,
    2 => MarkerKind.historyEnd,
    3 => MarkerKind.historyComplete,
    _ => MarkerKind.other,
  };
  final token = kind == MarkerKind.historyEnd && inner.length >= 21 ? Uint8List.fromList(inner.sublist(13, 21)) : null;
  return HistoryMarker(kind, token);
}

/// Event ids SAND acts on.
abstract final class EventId {
  static const batteryLevel = 3;
  static const chargingOn = 7;
  static const chargingOff = 8;
  static const wristOn = 9;
  static const wristOff = 10;
  static const packConnected = 21;
  static const packRemoved = 22;
  static const realtimeHrOn = 33;
  static const realtimeHrOff = 34;
  static const extendedBattery = 63;

  static String name(int id) => switch (id) {
    batteryLevel => 'BATTERY_LEVEL',
    chargingOn => 'CHARGING_ON',
    chargingOff => 'CHARGING_OFF',
    wristOn => 'WRIST_ON',
    wristOff => 'WRIST_OFF',
    packConnected => 'BATTERY_PACK_CONNECTED',
    packRemoved => 'BATTERY_PACK_REMOVED',
    realtimeHrOn => 'BLE_REALTIME_HR_ON',
    realtimeHrOff => 'BLE_REALTIME_HR_OFF',
    extendedBattery => 'EXTENDED_BATTERY_INFORMATION',
    _ => 'EVENT_$id',
  };
}

/// An event (0x30): id, the strap's time, and its body.
class StrapEvent {
  const StrapEvent(this.id, this.unix, this.body);

  final int id;
  final int unix;
  final Uint8List body;

  String get name => EventId.name(id);
}

StrapEvent? readEvent(Uint8List inner) {
  if (inner.length < 4 || inner[0] != Packet.event) return null;
  final unix = inner.length >= 8 ? _u32(inner, 4) : 0;
  var body = Uint8List(0);
  if (inner.length >= 12) {
    final end = 12 + _u16(inner, 10);
    body = Uint8List.sublistView(inner, 12, end < inner.length ? end : inner.length);
  }
  return StrapEvent(_u16(inner, 2), unix, body);
}

/// What one packet says about the battery. [at] is the strap's time for an
/// event (which may be replayed history) and null for a reply (now).
class BatteryNews {
  const BatteryNews({this.pct, this.mv, this.charging, this.packOn, this.at});

  final double? pct;
  final int? mv;
  final bool? charging;
  final bool? packOn;
  final int? at;

  bool get isEmpty => pct == null && mv == null && charging == null && packOn == null;
}

/// Battery facts in an event, or null when it has none.
BatteryNews? batteryNewsOfEvent(StrapEvent e) {
  final news = switch (e.id) {
    EventId.chargingOn || EventId.chargingOff => BatteryNews(charging: e.id == EventId.chargingOn, at: e.unix),
    EventId.packConnected || EventId.packRemoved => BatteryNews(packOn: e.id == EventId.packConnected, at: e.unix),
    // Tenths of a percent at 1, millivolts at 5, charging flag at 9.
    EventId.batteryLevel when e.body.length >= 12 => BatteryNews(
      pct: _pct(_u16(e.body, 1) / 10),
      mv: _u16(e.body, 5),
      charging: e.body[9] != 0,
      at: e.unix,
    ),
    _ => null,
  };
  return news;
}

double? _pct(double v) => v >= 0 && v <= 100 ? v : null;

/// Battery percentage in a GET_BATTERY_LEVEL reply: tenths of a percent on
/// WHOOP 4.0, a whole percent (and only on success) on WHOOP 5.0.
BatteryNews? batteryNewsOfReply(StrapGen gen, Reply r) {
  if (r.opcode != Op.getBattery) return null;
  final b = r.inner;
  if (gen == StrapGen.whoop5) {
    if (b.length < 6 || r.status != 1) return null;
    return BatteryNews(pct: _pct(b[5].toDouble()));
  }
  if (b.length < 7) return null;
  return BatteryNews(pct: _pct(_u16(b, 5) / 10));
}

/// Cell millivolts from a WHOOP 4.0 extended battery body (the 0x62 reply
/// body, or event 63's body). Null when the body is not that record.
int? extendedBatteryMv(Uint8List body) => body.length < 21 || body[0] != 1 ? null : _u16(body, 5);

/// The text of a console log packet (0x32), trailing zeros dropped.
String consoleText(Uint8List inner) {
  if (inner.length < 12) return '';
  final end = (12 + _u16(inner, 10)).clamp(12, inner.length);
  var stop = end;
  while (stop > 12 && inner[stop - 1] == 0) {
    stop--;
  }
  return String.fromCharCodes(inner.sublist(12, stop).map((c) => c >= 0x20 && c < 0x7F ? c : 0x20));
}

/// The printable name in a WHOOP 4.0 GET_ADVERTISING_NAME reply.
String? replyName(Reply r) {
  if (r.opcode != Op.getName || r.inner.length < 9) return null;
  final n = r.inner[7];
  final end = (8 + n).clamp(8, r.inner.length);
  final chars = r.inner.sublist(8, end).takeWhile((c) => c != 0);
  return String.fromCharCodes(chars);
}
