// Renders the GitHub link preview (1280 × 640): the name on the left, Today in a phone on the right.
// Run from app/: flutter test tool/render_social_preview.dart
// Reads ../tools/public/.github/assets/screen-today.png (synthetic data) and writes build/brand/social-preview.png;
// upload it in the repository's Settings › Social preview.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/sand_orb_art.dart';

// Brand image, not a screen: fixed graphite and silver, independent of the theme.
const _ground = Color(0xFF08090B);
const _glow = Color(0xFF223340); // the Today sky, dimmed
const _ink = Color(0xFFEDEEF0);
const _soft = Color(0xFFC4C6CB);
const _muted = Color(0xFF878A90);
const _bezel = Color(0xFF2C2E33);

const _w = 1280.0, _h = 640.0;
const _margin = 112.0; // left of the words, and right of the phone

TextPainter _line(String s, double size, Color color,
        {double spacing = 0, FontWeight weight = FontWeight.w400, double height = 1}) =>
    TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              fontFamily: 'Geist', fontSize: size, color: color, letterSpacing: spacing, fontWeight: weight, height: height)),
      textDirection: TextDirection.ltr,
    )..layout();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('render social preview', () async {
    final font = FontLoader('Geist')..addFont(rootBundle.load('assets/fonts/Geist.ttf'));
    await font.load();
    final shot = await _loadImage('../tools/public/.github/assets/screen-today.png');

    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.drawRect(const Rect.fromLTWH(0, 0, _w, _h), Paint()..color = _ground);

    // Phone on the right: its right edge at the margin, running off the bottom.
    const pw = 340.0;
    final ph = pw * shot.height / shot.width;
    const px = _w - _margin - pw, py = 76.0;
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _w, _h),
      Paint()..shader = ui.Gradient.radial(const Offset(px + pw / 2, 320), 560, [_glow, _ground.withValues(alpha: 0)]),
    );
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(px - 9, py - 9, pw + 18, ph + 18), const Radius.circular(62));
    canvas.drawRRect(body.shift(const Offset(0, 24)),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40));
    canvas.drawRRect(body, Paint()..color = _bezel);
    canvas.drawRRect(body.deflate(1.5), Paint()..color = const Color(0xFF111215));
    final screen = RRect.fromRectAndRadius(Rect.fromLTWH(px, py, pw, ph), const Radius.circular(54));
    canvas.save();
    canvas.clipRRect(screen);
    canvas.drawImageRect(shot, Rect.fromLTWH(0, 0, shot.width.toDouble(), shot.height.toDouble()), screen.outerRect,
        Paint()..filterQuality = FilterQuality.high);
    canvas.restore();

    // Words on the left: a lockup (orb beside the name), the tagline, two short lines.
    // Every line starts at the margin; the block is centred vertically.
    const orb = 88.0, orbGap = 26.0;
    final name = _line('SAND', 92, _ink, spacing: 18, weight: FontWeight.w300);
    final tag = _line('SLEEP  ·  ACTIVITY  ·  NUTRITION  ·  DATA', 17, _muted, spacing: 2.8);
    final say = _line('Your WHOOP strap, read on your iPhone.\nOpen source. Your data stays on your phone.', 25, _soft,
        height: 1.45);
    final lockup = orb > name.height ? orb : name.height;
    const gapTag = 40.0, gapSay = 26.0;
    final total = lockup + gapTag + tag.height + gapSay + say.height;
    var y = (_h - total) / 2;

    canvas.save();
    canvas.translate(_margin, y + (lockup - orb) / 2);
    const OrbArtPainter(OrbArt.orb).paint(canvas, const Size(orb, orb));
    canvas.restore();
    name.paint(canvas, Offset(_margin + orb + orbGap, y + (lockup - name.height) / 2));
    y += lockup + gapTag;
    tag.paint(canvas, Offset(_margin + 2, y));
    y += tag.height + gapSay;
    say.paint(canvas, Offset(_margin, y));

    final img = await rec.endRecording().toImage(_w.toInt(), _h.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/brand/social-preview.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<ui.Image> _loadImage(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}
