// History records, packet type 0x2F (docs/devices/whoop-protocol.md §6).

import 'dart:typed_data';

import 'frames.dart';
import 'generation.dart';

/// One second from the strap's history.
class StrapSecond {
  const StrapSecond({
    required this.unix,
    required this.layout,
    this.hr,
    this.rrMs = const [],
    this.gravity,
    this.ppgGreen,
    this.opticalRaw,
    this.ambientRaw,
    this.skinTempC,
  });

  final int unix;

  /// The record's layout byte (24 on WHOOP 4.0, 18 on WHOOP 5.0).
  final int layout;

  /// Beats per minute; null when the strap had no reading.
  final int? hr;
  final List<int> rrMs;

  /// x, y, z in g, or null when the record has none that can be trusted.
  final List<double>? gravity;

  /// WHOOP 4.0 optical readings, raw counts.
  final int? ppgGreen;
  final int? opticalRaw;
  final int? ambientRaw;

  /// WHOOP 5.0 skin temperature; null for the strap's −50 °C "unavailable".
  final double? skinTempC;
}

/// A history record SAND recognises.
class HistoryRecord {
  const HistoryRecord(this.layout, this.unix, [this.second]);

  final int layout;
  final int unix;

  /// The per-second sample, for the layouts that are one (24, 12, 18).
  /// Null for waveform and buffer layouts, which are kept raw.
  final StrapSecond? second;
}

ByteData _view(Uint8List b) => ByteData.sublistView(b);

/// Rounds half up to [places] decimals, so stored values do not carry float32
/// noise (0.98712345 → 0.9871).
double _round(double v, int places) {
  if (!v.isFinite) return v;
  var p = 1.0;
  for (var i = 0; i < places; i++) {
    p *= 10;
  }
  return (v * p + 0.5).floorToDouble() / p;
}

/// Beat intervals: [count] at [countAt], up to four i16 from [countAt] + 1.
/// A count over four is not trusted; intervals outside 200–2500 ms (300 and
/// 24 bpm) are not beats.
List<int> _beats(Uint8List inner, ByteData v, int countAt) {
  final n = inner[countAt];
  if (n > 4) return const [];
  final out = <int>[];
  for (var i = 0; i < n; i++) {
    final at = countAt + 1 + 2 * i;
    if (at + 2 > inner.length) break;
    final ms = v.getInt16(at, Endian.little);
    if (ms >= 200 && ms <= 2500) out.add(ms);
  }
  return out;
}

/// Reads one history record (inner bytes, packet type first). Null when it is
/// not a record SAND recognises; the caller keeps those raw.
HistoryRecord? readHistory(StrapGen gen, Uint8List inner) {
  if (inner.length < 11 || inner[0] != Packet.history) return null;
  return gen == StrapGen.whoop5 ? _whoop5(inner) : _whoop4(inner);
}

HistoryRecord? _whoop4(Uint8List inner) {
  final layout = inner[1];
  final v = _view(inner);
  if (layout == 25) {
    // An optical waveform burst. Every one of its seconds also has a layout-24
    // record, so it is not a sample.
    if (inner.length < 75) return null;
    return HistoryRecord(25, v.getUint32(7, Endian.little));
  }
  if (layout != 24 && layout != 12) return null;
  // Every field read ends by offset 72; some straps send shorter records.
  if (inner.length < 72) return null;
  final unix = v.getUint32(7, Endian.little);
  final g = [
    for (final at in const [36, 40, 44]) _round(v.getFloat32(at, Endian.little), 4),
  ];
  // Not a float there: not this layout.
  if (g.any((x) => !x.isFinite)) return null;
  final hr = inner[17];
  return HistoryRecord(
    layout,
    unix,
    StrapSecond(
      unix: unix,
      layout: layout,
      hr: hr > 0 ? hr : null,
      rrMs: _beats(inner, v, 18),
      gravity: g,
      ppgGreen: v.getUint16(29, Endian.little),
      opticalRaw: v.getUint16(64, Endian.little),
      ambientRaw: v.getUint16(70, Endian.little),
    ),
  );
}

const _whoop5MotionBuffer = 1232;

/// WHOOP 5.0's motion buffer (layout 21) is recognised by its length and its
/// two sample counts, not by its layout byte.
bool isWhoop5MotionBuffer(Uint8List inner) {
  if (inner.length != _whoop5MotionBuffer) return false;
  final v = _view(inner);
  final a = v.getUint16(16, Endian.little), b = v.getUint16(622, Endian.little);
  return a >= 1 && a <= 100 && b >= 1 && b <= 100;
}

HistoryRecord? _whoop5(Uint8List inner) {
  final v = _view(inner);
  final unix = v.getUint32(7, Endian.little);
  if (isWhoop5MotionBuffer(inner)) return HistoryRecord(21, unix);
  final layout = inner[1];
  switch (layout) {
    case 18:
      if (inner.length < 109) return null;
      final hr = inner[14];
      final g = [
        for (final at in const [37, 41, 45]) _round(v.getFloat32(at, Endian.little), 4),
      ];
      // Mean acceleration, not normalised gravity: only the part's ±16 g range
      // and finiteness are checked.
      final gOk = g.every((x) => x.isFinite && x.abs() <= 16);
      final t = v.getInt16(65, Endian.little);
      return HistoryRecord(
        18,
        unix,
        StrapSecond(
          unix: unix,
          layout: 18,
          hr: hr >= 25 && hr <= 230 ? hr : null,
          rrMs: _beats(inner, v, 15),
          gravity: gOk ? g : null,
          skinTempC: t == -5000 ? null : t / 100,
        ),
      );
    case 26:
      return inner.length == 76 ? HistoryRecord(26, unix) : null;
    case 20:
      return inner.length == 2128 ? HistoryRecord(20, unix) : null;
    case 22:
      return inner.length == 176 ? HistoryRecord(22, unix) : null;
  }
  return null;
}
