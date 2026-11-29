// The SAND orb, drawn in code (docs/design/brand.md): the circle split by the
// dune curve, lit in white light on graphite, with fine neutral grain. The
// icon and orb PNGs in assets/brand are rendered from this painter by
// tool/render_brand_art.dart, so the art and the app never drift apart.

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Which picture to draw.
enum OrbArt {
  /// The app icon: the orb on a full-bleed graphite square (iOS masks it).
  icon,

  /// iOS 18 dark icon: the orb on transparent; the system draws the ground.
  iconDark,

  /// iOS 18 tinted icon: the orb in greys on transparent; the system tints it.
  iconTinted,

  /// The orb alone on transparent, for the app (`SandOrb`).
  orb,
}

/// The dune curve across the orb, in a 100-unit square (orb centre 50, 50;
/// radius 30). It reads as an S.
Path _dune(double u) => Path()
  ..moveTo(20.2 * u, 53 * u)
  ..cubicTo(29 * u, 41 * u, 40 * u, 42 * u, 50 * u, 50 * u)
  ..cubicTo(60 * u, 58 * u, 71 * u, 60 * u, 79.8 * u, 49 * u);

class OrbArtPainter extends CustomPainter {
  const OrbArtPainter(this.art, {this.flat = false});
  final OrbArt art;

  /// Two flat tones, no grain or glow: for 29 pt and below.
  final bool flat;

  static const _bg = [Color(0xFF2B2D31), Color(0xFF060708)];
  static const _upper = [Color(0xFFFFFFFF), Color(0xFFC9CCD1), Color(0xFF5C6066), Color(0xFF16171A)];
  static const _lower = [Color(0xFF0E0F11), Color(0xFF3E4146), Color(0xFFAEB2B8), Color(0xFFF3F4F6)];

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide / 100;
    // The orb alone fills more of its square than it does on the icon.
    if (art == OrbArt.orb) {
      canvas.translate(-20 * u * 100 / 60, -20 * u * 100 / 60);
      canvas.scale(100 / 60);
    }
    final rect = Offset.zero & Size(100 * u, 100 * u);
    final tinted = art == OrbArt.iconTinted;
    if (art == OrbArt.icon) {
      canvas.drawRect(
        rect,
        Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment(-0.2, 1), colors: _bg).createShader(rect),
      );
    }
    final c = Offset(50 * u, 50 * u), r = 30 * u;
    final orbRect = Rect.fromCircle(center: c, radius: r);
    if (!flat && art == OrbArt.icon) {
      canvas.drawCircle(
        c,
        38 * u,
        Paint()
          ..shader = RadialGradient(
            colors: [const Color(0xFFDDE3EA).withValues(alpha: 0.22), const Color(0x00DDE3EA)],
            stops: const [0.6, 1],
          ).createShader(Rect.fromCircle(center: c, radius: 38 * u)),
      );
    }
    List<Color> g(List<Color> cs) => tinted ? [for (final x in cs) _grey(x)] : cs;
    // Upper light: from the top-left.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.56),
          radius: 0.78,
          colors: flat ? g([_upper[1], _upper[2]]) : g(_upper),
          stops: flat ? const [0, 1] : const [0, 0.35, 0.7, 1],
        ).createShader(orbRect),
    );
    // The dune: dark under its crest, lit towards the bottom-right.
    final dune = _dune(u)
      ..lineTo(100 * u, 100 * u)
      ..lineTo(0, 100 * u)
      ..close();
    canvas.save();
    canvas.clipPath(Path()..addOval(orbRect));
    final duneBox = Rect.fromLTRB(20 * u, 41 * u, 80 * u, 80 * u);
    canvas.drawPath(
      dune,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-0.7, -0.6),
          end: const Alignment(0.7, 1),
          colors: flat ? g([_lower[1], _lower[2]]) : g(_lower),
          stops: flat ? const [0, 1] : const [0, 0.35, 0.75, 1],
        ).createShader(duneBox),
    );
    canvas.restore();
    if (!flat) {
      // Grain, felt more than seen: light and dark specks, inside the orb.
      canvas.save();
      canvas.clipPath(Path()..addOval(orbRect));
      final rnd = math.Random(7);
      final light = Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.05);
      final dark = Paint()..color = const Color(0xFF000000).withValues(alpha: 0.06);
      final n = (r * r * 0.5).round().clamp(200, 60000);
      final dot = math.max(0.5, u * 0.16);
      for (var i = 0; i < n; i++) {
        final a = rnd.nextDouble() * math.pi * 2, d = math.sqrt(rnd.nextDouble()) * r;
        canvas.drawCircle(c + Offset(math.cos(a) * d, math.sin(a) * d), dot, rnd.nextBool() ? light : dark);
      }
      canvas.restore();
      canvas.drawPath(
        _dune(u),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7 * u
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.45),
      );
    }
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6 * u
        ..color = const Color(0xFFFFFFFF).withValues(alpha: flat ? 0.25 : 0.18),
    );
  }

  static Color _grey(Color x) {
    final l = (0.2126 * x.r + 0.7152 * x.g + 0.0722 * x.b).clamp(0.0, 1.0);
    return Color.from(alpha: x.a, red: l, green: l, blue: l);
  }

  @override
  bool shouldRepaint(OrbArtPainter old) => old.art != art || old.flat != flat;
}

/// The orb as a line drawing, in one colour: empty and learning states.
class OrbLinePainter extends CustomPainter {
  const OrbLinePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide / 100;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, 2.2 * u)
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawCircle(Offset(50 * u, 50 * u), 40 * u, p);
    canvas.drawPath(
      Path()
        ..moveTo(10.5 * u, 54 * u)
        ..cubicTo(22 * u, 38 * u, 37 * u, 39 * u, 50 * u, 50 * u)
        ..cubicTo(63 * u, 61 * u, 78 * u, 63 * u, 89.5 * u, 48 * u),
      p,
    );
  }

  @override
  bool shouldRepaint(OrbLinePainter old) => old.color != color;
}
