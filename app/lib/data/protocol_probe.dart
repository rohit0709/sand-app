import 'package:strap/strap.dart' show crc8;

/// CRC-8 of fixed bytes from SAND's own strap package (packages/strap), to
/// show it is compiled into this build. Null where unavailable.
int? protocolCrc8Probe() => crc8(const [0xAA, 0x01, 0x02, 0x03]);
