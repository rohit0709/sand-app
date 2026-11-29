/// Which WHOOP the link is talking to. The two speak the same commands and
/// records in a different envelope (docs/devices/whoop-protocol.md §1, §2).
enum StrapGen {
  whoop4,
  whoop5;

  String get label => this == whoop5 ? 'WHOOP 5.0' : 'WHOOP 4.0';

  /// The strap's Bluetooth service and characteristics.
  StrapUuids get uuids => this == whoop5 ? StrapUuids._whoop5 : StrapUuids._whoop4;

  /// Bytes before the inner bytes of a frame.
  int get headerLength => this == whoop5 ? 8 : 4;
}

/// Service and characteristic UUIDs, lower case. Both generations use the same
/// four-digit suffixes on their own base.
class StrapUuids {
  const StrapUuids._(this._prefix, this._base);

  final String _prefix;
  final String _base;

  static const _whoop4 = StrapUuids._('6108', '-8d6d-82b8-614a-1c8cb0f8dcc6');
  static const _whoop5 = StrapUuids._('fd4b', '-cce1-4033-93ce-002d5875f58a');

  String _uuid(String suffix) => '$_prefix$suffix$_base';

  /// First eight characters of the service UUID, as a scan sees it.
  String get scanPrefix => '${_prefix}0001';
  String get service => _uuid('0001');

  /// Commands, written with response.
  String get commands => _uuid('0002');

  /// Command replies (notify).
  String get replies => _uuid('0003');

  /// Events (notify).
  String get events => _uuid('0004');

  /// Realtime, history and motion packets (notify).
  String get data => _uuid('0005');
}

/// Standard Bluetooth services the strap also exposes.
const String heartRateService = '0000180d-0000-1000-8000-00805f9b34fb';
const String heartRateMeasurement = '00002a37-0000-1000-8000-00805f9b34fb';
const String batteryService = '0000180f-0000-1000-8000-00805f9b34fb';
const String batteryLevel = '00002a19-0000-1000-8000-00805f9b34fb';
