// Apple's SF Symbols in the orb's brushed silver. iOS draws every symbol once into
// one white sheet at launch; here that sheet takes the silver, and SandIcon cuts
// its cell out of it. Without a sheet (tests, a slow launch) SandIcon is the
// Phosphor font. Rules in docs/design/system.md.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'sand_icons.dart';
import 'signal.dart';

/// All the symbols on one image.
class SymbolSheet {
  SymbolSheet._(this.mask, this._cols, this._cells);
  final ui.Image mask;
  final int _cols;
  final Map<IconData, int> _cells;
  final _brushed = <Brightness, ui.Image>{};

  static const _channel = MethodChannel('sand/symbols');
  static const _cell = 120;
  static const _point = 80.0;
  static const _stops = [0.0, 0.45, 0.62, 1.0];

  /// A cell's side against the icon's: symbols stand a little smaller than their
  /// point size says, so a symbol fills the same box a font icon does.
  static const reach = _cell / _point * 0.86;

  static SymbolSheet? current;

  /// Draws the sheet. Called once, before the first frame; a sheet not ready by
  /// [patience] is dropped and this run keeps the Phosphor font.
  static Future<void> load({Duration patience = const Duration(seconds: 1)}) async {
    try {
      final names = SandIcons.symbols.values.toSet().toList();
      final r = await _channel
          .invokeMapMethod<String, Object?>('sheet', {'names': names, 'cell': _cell, 'point': _point})
          .timeout(patience);
      if (r == null) return;
      final done = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        r['bytes']! as Uint8List,
        r['width']! as int,
        r['height']! as int,
        ui.PixelFormat.rgba8888,
        done.complete,
      );
      final mask = await done.future;
      final missing = (r['missing']! as List).cast<int>().map((i) => names[i]).toSet();
      if (missing.isNotEmpty) debugPrint('SF Symbols missing: $missing');
      current = SymbolSheet._(mask, r['cols']! as int, {
        for (final e in SandIcons.symbols.entries)
          if (!missing.contains(e.value)) e.key: names.indexOf(e.value),
      });
    } on Exception {
      // No channel or too slow: the font it is.
    }
  }

  int? cellOf(IconData? icon) => _cells[icon];

  Rect sourceOf(int cell) => Rect.fromLTWH(
    (cell % _cols * _cell).toDouble(),
    (cell ~/ _cols * _cell).toDouble(),
    _cell.toDouble(),
    _cell.toDouble(),
  );

  ui.Image brushed(SignalColors c) => _brushed[c.brightness] ??= _brush(c);

  /// The sheet in metal, the light running down each symbol at a slight lean.
  ui.Image _brush(SignalColors c) {
    final w = mask.width.toDouble(), h = mask.height.toDouble();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.saveLayer(Offset.zero & Size(w, h), Paint());
    for (var y = 0.0; y < h; y += _cell) {
      for (var x = 0.0; x < w; x += _cell) {
        final mid = Offset(x + _cell / 2, y + _cell / 2);
        canvas.drawRect(
          Rect.fromLTWH(x, y, _cell.toDouble(), _cell.toDouble()),
          Paint()
            ..shader = ui.Gradient.linear(
              mid + const Offset(-14, -42),
              mid + const Offset(14, 42),
              c.metal,
              _stops,
            ),
        );
      }
    }
    canvas.drawImage(mask, Offset.zero, Paint()..blendMode = BlendMode.dstIn);
    canvas.restore();
    return recorder.endRecording().toImageSync(mask.width, mask.height);
  }
}

/// An icon in place of Flutter's [Icon]. Text colours and the data hues come out
/// as silver, brighter or dimmer with the colour they stand for; anything else
/// (warnings, ink on a filled button) stays that colour, as does [tinted].
class SandIcon extends StatelessWidget {
  const SandIcon(this.icon, {super.key, this.size, this.color, this.tinted = false});
  final IconData? icon;
  final double? size;
  final Color? color;
  final bool tinted;

  /// How bright the silver is for [ink], or null when [ink] stays a colour.
  static double? _silver(SignalColors c, Color ink) {
    final solid = ink.withValues(alpha: 1);
    if (solid == c.text || solid == c.sand || solid == c.sleep) return ink.a;
    if (solid == c.recovery || solid == c.strain || solid == c.load) return ink.a;
    if (solid == c.textSecondary) return 0.8 * ink.a;
    if (solid == c.textTertiary) return 0.55 * ink.a;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final sheet = SymbolSheet.current;
    final cell = sheet?.cellOf(icon);
    if (sheet == null || cell == null) return Icon(icon, size: size, color: color);
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    final ink = color ?? theme.color ?? context.signal.text;
    final c = context.signal;
    return CustomPaint(
      size: Size.square(side),
      painter: _SymbolPainter(sheet, cell, side, c, ink, tinted ? null : _silver(c, ink)),
    );
  }
}

class _SymbolPainter extends CustomPainter {
  _SymbolPainter(this.sheet, this.cell, this.side, this.c, this.ink, this.silver);
  final SymbolSheet sheet;
  final int cell;
  final double side;
  final SignalColors c;
  final Color ink;
  final double? silver;

  @override
  void paint(Canvas canvas, Size size) {
    // A tight parent can make the box bigger than the icon, as with Icon.
    final reach = side * SymbolSheet.reach;
    final to = Rect.fromCenter(center: size.center(Offset.zero), width: reach, height: reach);
    final paint = Paint()..filterQuality = FilterQuality.medium;
    final level = silver;
    if (level == null) {
      paint.colorFilter = ColorFilter.mode(ink, BlendMode.srcIn);
      canvas.drawImageRect(sheet.mask, sheet.sourceOf(cell), to, paint);
    } else {
      paint.color = Colors.white.withValues(alpha: level);
      canvas.drawImageRect(sheet.brushed(c), sheet.sourceOf(cell), to, paint);
    }
  }

  @override
  bool shouldRepaint(_SymbolPainter old) =>
      old.sheet != sheet || old.cell != cell || old.side != side || old.c != c || old.ink != ink || old.silver != silver;
}
