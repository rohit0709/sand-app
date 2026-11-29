// The three checksums in a strap frame (docs/devices/whoop-protocol.md §2).
// All are standard; the tests check each against its published check value.

/// CRC-8 with polynomial 0x07, start 0, no reflection: protects the length
/// bytes of a WHOOP 4.0 header.
int crc8(List<int> bytes) {
  var c = 0;
  for (final b in bytes) {
    c ^= b & 0xFF;
    for (var bit = 0; bit < 8; bit++) {
      c = (c & 0x80) != 0 ? ((c << 1) ^ 0x07) & 0xFF : (c << 1) & 0xFF;
    }
  }
  return c;
}

/// CRC-16/MODBUS: protects the first six bytes of a WHOOP 5.0 header.
int crc16Modbus(List<int> bytes) {
  var c = 0xFFFF;
  for (final b in bytes) {
    c ^= b & 0xFF;
    for (var bit = 0; bit < 8; bit++) {
      c = (c & 1) != 0 ? (c >> 1) ^ 0xA001 : c >> 1;
    }
  }
  return c;
}

/// One entry per byte value, built once: the CRC-32 is run over every stored
/// packet, so the bit-by-bit loop would be the slow part of a download.
final List<int> _crc32Table = List<int>.generate(256, (n) {
  var c = n;
  for (var bit = 0; bit < 8; bit++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
}, growable: false);

/// The zlib / IEEE 802.3 CRC-32 over a frame's padded inner bytes. Also the
/// identity of a stored raw packet (`<crc32 hex>-<length>`).
int crc32(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crc32Table[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}
