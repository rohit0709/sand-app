// One strap's day as a single file, so the full-detail data can move to the
// Mac and leave the phone (docs/devices/sync-and-storage.md, step 3).
//
//   "SANDDAY\n"                      8 bytes
//   header length                    4 bytes, little endian
//   header                           JSON, UTF-8 (see [DayFile])
//   parts                            the packed hour blobs, back to back
//
// Each part is an hour chunk exactly as the database holds it (strap_pack.dart),
// with its own CRC32 in the header, so a copy can be checked anywhere.

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart' show getCrc32;

const int kDayFileFormat = 1;
const _magic = 'SANDDAY\n';

/// One hour chunk in a day file: `seconds` (strap_hours) or `raw` (raw_hours).
class DayPart {
  const DayPart({required this.kind, required this.hour, required this.format, required this.count, required this.bytes});

  final String kind;

  /// Unix seconds at the start of the hour.
  final int hour;
  final int format;
  final int count;
  final Uint8List bytes;
}

class DayFile {
  const DayFile({
    required this.device,
    required this.day,
    required this.dayStart,
    required this.dayEnd,
    required this.utcOffsetMin,
    required this.writtenAt,
    required this.parts,
  });

  /// The strap's Bluetooth id.
  final String device;

  /// Local calendar day, "YYYY-MM-DD". It holds the hours that start in it.
  final String day;
  final int dayStart;
  final int dayEnd;
  final int utcOffsetMin;
  final DateTime writtenAt;
  final List<DayPart> parts;

  /// "2026-10-19-00000000.sandday": the day and the strap.
  String get fileName => dayFileName(day, device);

  Uint8List toBytes() {
    final header = utf8.encode(jsonEncode({
      'format': kDayFileFormat,
      'device': device,
      'day': day,
      'dayStart': dayStart,
      'dayEnd': dayEnd,
      'utcOffsetMin': utcOffsetMin,
      'writtenAt': writtenAt.toUtc().toIso8601String(),
      'parts': [
        for (final p in parts)
          {'kind': p.kind, 'hour': p.hour, 'format': p.format, 'count': p.count, 'length': p.bytes.length, 'crc32': getCrc32(p.bytes)},
      ],
    }));
    final out = BytesBuilder(copy: false)
      ..add(ascii.encode(_magic))
      ..add((ByteData(4)..setUint32(0, header.length, Endian.little)).buffer.asUint8List())
      ..add(header);
    for (final p in parts) {
      out.add(p.bytes);
    }
    return out.takeBytes();
  }

  /// Reads a day file, checking every part. Throws [FormatException] if the
  /// file is cut short, damaged, or not a day file.
  static DayFile parse(Uint8List b) {
    if (b.length < 12 || ascii.decode(b.sublist(0, 8), allowInvalid: true) != _magic) {
      throw const FormatException('not a SAND day file');
    }
    final n = ByteData.sublistView(b, 8, 12).getUint32(0, Endian.little);
    if (12 + n > b.length) throw const FormatException('day file header is cut short');
    final h = jsonDecode(utf8.decode(b.sublist(12, 12 + n))) as Map<String, dynamic>;
    if (h['format'] != kDayFileFormat) throw FormatException('day file format ${h['format']} is newer than this reader');
    var at = 12 + n;
    final parts = <DayPart>[];
    for (final p in (h['parts'] as List).cast<Map<String, dynamic>>()) {
      final len = p['length'] as int;
      if (at + len > b.length) throw FormatException('day file is cut short at hour ${p['hour']}');
      final bytes = Uint8List.sublistView(b, at, at + len);
      if (getCrc32(bytes) != p['crc32']) throw FormatException('${p['kind']} hour ${p['hour']} is damaged (checksum)');
      parts.add(DayPart(kind: p['kind'] as String, hour: p['hour'] as int, format: p['format'] as int, count: p['count'] as int, bytes: bytes));
      at += len;
    }
    if (at != b.length) throw const FormatException('day file has bytes after its last part');
    return DayFile(
      device: h['device'] as String,
      day: h['day'] as String,
      dayStart: h['dayStart'] as int,
      dayEnd: h['dayEnd'] as int,
      utcOffsetMin: h['utcOffsetMin'] as int,
      writtenAt: DateTime.parse(h['writtenAt'] as String),
      parts: parts,
    );
  }
}

String dayFileName(String day, String device) =>
    '$day-${device.replaceAll('-', '').toLowerCase().padRight(8, '0').substring(0, 8)}.sandday';
