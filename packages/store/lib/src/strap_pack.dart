// Packs an hour of strap seconds (or raw strap packets) into one compressed
// blob, and back. See docs/devices/sync-and-storage.md.
//
// Seconds, format 1: zlib over columns, each value as a zigzag varint of its
// change from the previous second:
//   n · ts · presence mask · hr · rr (count, then each interval) ·
//   accel x, y, z (×10⁴) · ppg green · optical · ambient · skin (×100) · layout
// A missing value repeats the previous one, so it costs one zero byte before
// compression. Lossless for the decoders' output (accel 4 decimals, skin 2).

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'database.dart';

const int kSecondsFormat = 1;
const int kRawFormat = 1;

const _hr = 1, _ax = 2, _ay = 4, _az = 8, _ppg = 16, _opt = 32, _amb = 64, _skin = 128;

class _Out {
  final b = BytesBuilder(copy: false);
  final _tmp = <int>[];
  void uv(int n) {
    _tmp.clear();
    while (n >= 0x80) {
      _tmp.add((n & 0x7f) | 0x80);
      n >>= 7;
    }
    _tmp.add(n);
    b.add(_tmp);
  }

  void sv(int n) => uv(n >= 0 ? n << 1 : ((-n) << 1) - 1);
  void bytes(List<int> v) {
    uv(v.length);
    b.add(v);
  }
}

class _In {
  _In(this.b);
  final Uint8List b;
  int i = 0;
  int uv() {
    var n = 0, shift = 0;
    while (true) {
      final x = b[i++];
      n |= (x & 0x7f) << shift;
      if (x < 0x80) return n;
      shift += 7;
    }
  }

  int sv() {
    final n = uv();
    return n.isEven ? n >> 1 : -((n + 1) >> 1);
  }

  Uint8List bytes() {
    final n = uv();
    final v = Uint8List.sublistView(b, i, i + n);
    i += n;
    return v;
  }
}

/// Writes [values] as changes from the previous one; null repeats it.
void _column(_Out o, Iterable<int?> values, int start) {
  var prev = start;
  for (final v in values) {
    final x = v ?? prev;
    o.sv(x - prev);
    prev = x;
  }
}

List<int> _readColumn(_In r, int n, int start) {
  final out = List<int>.filled(n, 0);
  var prev = start;
  for (var k = 0; k < n; k++) {
    prev += r.sv();
    out[k] = prev;
  }
  return out;
}

int? _fixed(double? v, int scale) => v == null ? null : (v * scale).round();

/// Packs [rows] (one device; any order, any hour) into a compressed blob.
Uint8List packSeconds(List<StrapSampleRow> rows, {required int hourStart}) {
  final s = List<StrapSampleRow>.of(rows)..sort((a, b) => a.tsEpoch.compareTo(b.tsEpoch));
  final o = _Out()..uv(s.length);
  _column(o, s.map((r) => r.tsEpoch), hourStart);
  for (final r in s) {
    o.uv((r.hr != null ? _hr : 0) |
        (r.accelX != null ? _ax : 0) |
        (r.accelY != null ? _ay : 0) |
        (r.accelZ != null ? _az : 0) |
        (r.ppgGreen != null ? _ppg : 0) |
        (r.opticalRaw != null ? _opt : 0) |
        (r.ambientRaw != null ? _amb : 0) |
        (r.skinTempC != null ? _skin : 0));
  }
  _column(o, s.map((r) => r.hr), 0);
  for (final r in s) {
    final rr = r.rrMs.isEmpty ? const <int>[] : r.rrMs.split(',').map(int.parse).toList();
    o.uv(rr.length);
    for (final x in rr) {
      o.uv(x);
    }
  }
  _column(o, s.map((r) => _fixed(r.accelX, 10000)), 0);
  _column(o, s.map((r) => _fixed(r.accelY, 10000)), 0);
  _column(o, s.map((r) => _fixed(r.accelZ, 10000)), 0);
  _column(o, s.map((r) => r.ppgGreen), 0);
  _column(o, s.map((r) => r.opticalRaw), 0);
  _column(o, s.map((r) => r.ambientRaw), 0);
  _column(o, s.map((r) => _fixed(r.skinTempC, 100)), 0);
  _column(o, s.map((r) => r.layoutVersion), 0);
  return Uint8List.fromList(const ZLibEncoder().encodeBytes(o.b.takeBytes(), level: 6));
}

/// The rows of a blob from [packSeconds], oldest first.
List<StrapSampleRow> unpackSeconds(Uint8List blob, {required String deviceId, required int hourStart}) {
  final r = _In(Uint8List.fromList(const ZLibDecoder().decodeBytes(blob)));
  final n = r.uv();
  final ts = _readColumn(r, n, hourStart);
  final mask = [for (var k = 0; k < n; k++) r.uv()];
  final hr = _readColumn(r, n, 0);
  final rr = <String>[];
  for (var k = 0; k < n; k++) {
    final c = r.uv();
    rr.add(c == 0 ? '' : [for (var j = 0; j < c; j++) r.uv()].join(','));
  }
  final ax = _readColumn(r, n, 0), ay = _readColumn(r, n, 0), az = _readColumn(r, n, 0);
  final ppg = _readColumn(r, n, 0), opt = _readColumn(r, n, 0), amb = _readColumn(r, n, 0);
  final skin = _readColumn(r, n, 0), layout = _readColumn(r, n, 0);
  return [
    for (var k = 0; k < n; k++)
      StrapSampleRow(
        deviceId: deviceId,
        tsEpoch: ts[k],
        hr: mask[k] & _hr != 0 ? hr[k] : null,
        rrMs: rr[k],
        accelX: mask[k] & _ax != 0 ? ax[k] / 10000 : null,
        accelY: mask[k] & _ay != 0 ? ay[k] / 10000 : null,
        accelZ: mask[k] & _az != 0 ? az[k] / 10000 : null,
        ppgGreen: mask[k] & _ppg != 0 ? ppg[k] : null,
        opticalRaw: mask[k] & _opt != 0 ? opt[k] : null,
        ambientRaw: mask[k] & _amb != 0 ? amb[k] : null,
        skinTempC: mask[k] & _skin != 0 ? skin[k] / 100 : null,
        layoutVersion: layout[k],
      ),
  ];
}

/// Packs raw strap packets (one device) into a compressed blob. Row by row:
/// key, packet type, received time (change from the previous), whether the
/// strap time is known, strap time (from the hour start), decoded, bytes.
Uint8List packRaw(List<RawStrapRow> rows, {required int hourStart}) {
  final s = List<RawStrapRow>.of(rows)
    ..sort((a, b) => (a.tsEpoch ?? a.receivedAtUtc).compareTo(b.tsEpoch ?? b.receivedAtUtc));
  final o = _Out()..uv(s.length);
  var prevRx = hourStart;
  for (final r in s) {
    o.bytes(utf8.encode(r.key));
    o.uv(r.packetType);
    o.sv(r.receivedAtUtc - prevRx);
    prevRx = r.receivedAtUtc;
    o.uv(r.tsEpoch == null ? 0 : 1);
    if (r.tsEpoch != null) o.sv(r.tsEpoch! - hourStart);
    o.uv(r.decoded ? 1 : 0);
    o.bytes(r.bytes);
  }
  return Uint8List.fromList(const ZLibEncoder().encodeBytes(o.b.takeBytes(), level: 6));
}

List<RawStrapRow> unpackRaw(Uint8List blob, {required String deviceId, required int hourStart}) {
  final r = _In(Uint8List.fromList(const ZLibDecoder().decodeBytes(blob)));
  final n = r.uv();
  var prevRx = hourStart;
  final out = <RawStrapRow>[];
  for (var k = 0; k < n; k++) {
    final key = utf8.decode(r.bytes());
    final type = r.uv();
    prevRx += r.sv();
    final ts = r.uv() == 1 ? hourStart + r.sv() : null;
    final decoded = r.uv() == 1;
    out.add(RawStrapRow(
      deviceId: deviceId,
      key: key,
      packetType: type,
      receivedAtUtc: prevRx,
      tsEpoch: ts,
      decoded: decoded,
      bytes: Uint8List.fromList(r.bytes()),
    ));
  }
  return out;
}

// Seconds, format 2 ("thin", for hours older than 90 days): heart rate and
// beat gaps every second as in format 1; motion and skin temperature as one
// mean per minute, which every second of that minute reads back; no optical
// values. Full detail of these hours lives in the Mac's day files.
//   n · ts · presence mask (hr) · hr · rr ·
//   minutes m · minute index · motion presence · x, y, z (×10⁴) · skin presence · skin (×100) · layout
const int kThinFormat = 2;

Uint8List packThin(List<StrapSampleRow> rows, {required int hourStart}) {
  final s = List<StrapSampleRow>.of(rows)..sort((a, b) => a.tsEpoch.compareTo(b.tsEpoch));
  final o = _Out()..uv(s.length);
  _column(o, s.map((r) => r.tsEpoch), hourStart);
  for (final r in s) {
    o.uv(r.hr != null ? 1 : 0);
  }
  _column(o, s.map((r) => r.hr), 0);
  for (final r in s) {
    final rr = r.rrMs.isEmpty ? const <int>[] : r.rrMs.split(',').map(int.parse).toList();
    o.uv(rr.length);
    for (final x in rr) {
      o.uv(x);
    }
  }
  // Per-minute means.
  final byMinute = <int, List<StrapSampleRow>>{};
  for (final r in s) {
    byMinute.putIfAbsent((r.tsEpoch - hourStart) ~/ 60, () => []).add(r);
  }
  final minutes = byMinute.keys.toList()..sort();
  int? mean(List<StrapSampleRow> rs, double? Function(StrapSampleRow) f, int scale) {
    final v = [for (final r in rs) ?f(r)];
    return v.isEmpty ? null : (v.reduce((a, b) => a + b) / v.length * scale).round();
  }

  final motion = [for (final m in minutes) [for (final f in [(StrapSampleRow r) => r.accelX, (StrapSampleRow r) => r.accelY, (StrapSampleRow r) => r.accelZ]) mean(byMinute[m]!, f, 10000)]];
  final skin = [for (final m in minutes) mean(byMinute[m]!, (r) => r.skinTempC, 100)];
  o.uv(minutes.length);
  _column(o, minutes, 0);
  for (final x in motion) {
    o.uv(x[0] != null && x[1] != null && x[2] != null ? 1 : 0);
  }
  for (var axis = 0; axis < 3; axis++) {
    _column(o, motion.map((x) => x[axis]), 0);
  }
  for (final x in skin) {
    o.uv(x != null ? 1 : 0);
  }
  _column(o, skin, 0);
  _column(o, s.map((r) => r.layoutVersion), 0);
  return Uint8List.fromList(const ZLibEncoder().encodeBytes(o.b.takeBytes(), level: 6));
}

List<StrapSampleRow> unpackThin(Uint8List blob, {required String deviceId, required int hourStart}) {
  final r = _In(Uint8List.fromList(const ZLibDecoder().decodeBytes(blob)));
  final n = r.uv();
  final ts = _readColumn(r, n, hourStart);
  final hasHr = [for (var k = 0; k < n; k++) r.uv() == 1];
  final hr = _readColumn(r, n, 0);
  final rr = <String>[];
  for (var k = 0; k < n; k++) {
    final c = r.uv();
    rr.add(c == 0 ? '' : [for (var j = 0; j < c; j++) r.uv()].join(','));
  }
  final m = r.uv();
  final minutes = _readColumn(r, m, 0);
  final hasMotion = [for (var k = 0; k < m; k++) r.uv() == 1];
  final ax = _readColumn(r, m, 0), ay = _readColumn(r, m, 0), az = _readColumn(r, m, 0);
  final hasSkin = [for (var k = 0; k < m; k++) r.uv() == 1];
  final skin = _readColumn(r, m, 0);
  final layout = _readColumn(r, n, 0);
  final at = {for (var k = 0; k < m; k++) minutes[k]: k};
  return [
    for (var k = 0; k < n; k++)
      () {
        final j = at[(ts[k] - hourStart) ~/ 60]!;
        return StrapSampleRow(
          deviceId: deviceId,
          tsEpoch: ts[k],
          hr: hasHr[k] ? hr[k] : null,
          rrMs: rr[k],
          accelX: hasMotion[j] ? ax[j] / 10000 : null,
          accelY: hasMotion[j] ? ay[j] / 10000 : null,
          accelZ: hasMotion[j] ? az[j] / 10000 : null,
          skinTempC: hasSkin[j] ? skin[j] / 100 : null,
          layoutVersion: layout[k],
        );
      }(),
  ];
}

/// Seconds from a chunk of either format.
List<StrapSampleRow> unpackHour(int format, Uint8List blob, {required String deviceId, required int hourStart}) =>
    switch (format) {
      kSecondsFormat => unpackSeconds(blob, deviceId: deviceId, hourStart: hourStart),
      kThinFormat => unpackThin(blob, deviceId: deviceId, hourStart: hourStart),
      _ => throw FormatException('strap hour format $format is newer than this app'),
    };

// Motion capture seconds (spec 44), for day files: row by row, ts (change
// from the previous), count, counts per g (×1000), samples.
const int kMotionFormat = 1;

Uint8List packMotion(List<MotionSecondRow> rows, {required int hourStart}) {
  final s = List<MotionSecondRow>.of(rows)..sort((a, b) => a.tsEpoch.compareTo(b.tsEpoch));
  final o = _Out()..uv(s.length);
  var prev = hourStart;
  for (final r in s) {
    o.sv(r.tsEpoch - prev);
    prev = r.tsEpoch;
    o.uv(r.count);
    o.uv((r.countsPerG * 1000).round());
    o.bytes(r.samples);
  }
  return Uint8List.fromList(const ZLibEncoder().encodeBytes(o.b.takeBytes(), level: 6));
}

List<MotionSecondRow> unpackMotion(Uint8List blob, {required String deviceId, required int hourStart}) {
  final r = _In(Uint8List.fromList(const ZLibDecoder().decodeBytes(blob)));
  final n = r.uv();
  var prev = hourStart;
  return [
    for (var k = 0; k < n; k++)
      MotionSecondRow(
        deviceId: deviceId,
        tsEpoch: prev += r.sv(),
        count: r.uv(),
        countsPerG: r.uv() / 1000,
        samples: Uint8List.fromList(r.bytes()),
      ),
  ];
}
