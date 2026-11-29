// Renders the brand PNGs from OrbArtPainter (docs/design/brand.md).
// Run from app/: flutter test tool/render_brand_art.dart
// Writes assets/brand/*.png and build/brand/ (iOS icon variants for Platform).

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_orb_art.dart';

Future<void> _render(OrbArt art, int px, String path, {bool flat = false}) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  OrbArtPainter(art, flat: flat).paint(canvas, Size(px.toDouble(), px.toDouble()));
  final img = await rec.endRecording().toImage(px, px);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('render brand art', () async {
    await _render(OrbArt.icon, 1024, 'assets/brand/sand-icon-1024.png');
    await _render(OrbArt.iconDark, 1024, 'assets/brand/sand-icon-dark-1024.png');
    await _render(OrbArt.iconTinted, 1024, 'assets/brand/sand-icon-tinted-1024.png');
    await _render(OrbArt.orb, 512, 'assets/brand/sand-orb.png');
    await _render(OrbArt.iconDark, 1024, 'assets/brand/sand-orb-adaptive.png');
    // iOS sizes for the AppIcon set (Platform installs them).
    for (final px in [20, 29, 40, 50, 57, 58, 60, 72, 76, 80, 87, 100, 114, 120, 144, 152, 167, 180]) {
      await _render(OrbArt.icon, px, 'build/brand/icon-$px.png', flat: px < 80);
    }
  });
}
