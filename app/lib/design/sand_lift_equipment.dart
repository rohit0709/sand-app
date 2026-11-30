// Lift equipment drawn as the real object (docs/design/session-logging.md §3):
// the bar with sand plates, the iron plate rack, dumbbell and kettlebell with
// their pickers, and the machine pin stack.
//
// Equipment colours are the objects' own, so they are fixed constants here
// (light/dark only where the doc gives both) and not part of SignalColors.
// This is the one place shading is allowed.

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

import 'signal.dart';

/// Dumbbell weights, per hand.
const kDumbbells = <double>[
  2.5, 5, 7.5, 10, 12.5, 15, 17.5, 20, 22.5, 25, 27.5, 30, 32.5, 35, 37.5, 40, 42.5, 45, 47.5, 50, //
];

/// Kettlebell weights.
const kKettlebells = <double>[4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 32, 36, 40, 48];

enum WeightShape { hex, bell }

/// [v] in [unit] as kg, for sizing the drawings: a 45 lb plate is drawn as
/// big as a 20 kg one.
double _asKg(double v, String unit) => unit == 'lb' ? v * 0.45359237 : v;

/// The index of the value in [values] closest to [v] (a weight logged in the
/// other unit, or on other steps, still lands somewhere).
int _nearest(List<double> values, double v) {
  var best = 0;
  for (var i = 1; i < values.length; i++) {
    if ((values[i] - v).abs() < (values[best] - v).abs()) best = i;
  }
  return best;
}

/// "25", "2.5", "1.25".
String _kg(double v) {
  if (v % 1 == 0) return v.toStringAsFixed(0);
  final s = v.toStringAsFixed(2);
  return s.endsWith('0') ? s.substring(0, s.length - 1) : s;
}

// ---------------------------------------------------------------- colours

const _k = 0.62; // perspective

const _metalStops = [Color(0xFFB1B2B5), Color(0xFF757679), Color(0xFF414245), Color(0xFF26272A)];
const _metalAt = [0.0, 0.35, 0.7, 1.0];
const _metalFaceA = Color(0xFF97989B);
const _metalFaceB = Color(0xFF454649);
const _endCap = Color(0xFFB1B2B5);
const _bandStops = [Color(0xFFE6CBA6), Color(0xFFC8A57A), Color(0xFF8E6C47), Color(0xFF5E452B)];
const _bandAt = [0.0, 0.25, 0.75, 1.0];
const _faceStops = [Color(0xFFF6E3C8), Color(0xFFE3C49F), Color(0xFFC6A276)];
const _faceAt = [0.0, 0.6, 1.0];
const _faceEdge = Color(0x805E452B);
const _faceGroove = Color(0x4D5E452B);
const _hub = Color(0xFF3A2C1C);
const _base = Color(0xFF5E452B);
const _stampFill = Color(0x996E5236);
const _stampStroke = Color(0x80FFF0D7);
const _bandText = Color(0xBF4E3A24);
const _ironNumber = Color(0xFFD8D9DC);

class _Pal {
  const _Pal(this.dark);
  factory _Pal.of(BuildContext c) => _Pal(Theme.of(c).brightness == Brightness.dark);
  final bool dark;
  Color get shadow => dark ? const Color(0x99000000) : const Color(0x382E2F32);
  Color get ironHi => dark ? const Color(0xFF444548) : const Color(0xFF646568);
  Color get ironLo => dark ? const Color(0xFF222326) : const Color(0xFF353639);
  Color get ironEdge => dark ? const Color(0xFF4E4F52) : const Color(0xFF757679);
  Color get token => dark ? const Color(0xFF26272A) : const Color(0xFFD8D9DC);
  Color get tokenText => dark ? _ironNumber : const Color(0xFF353639);
}

const _pickedText = Color(0xFF1A1B1E);

TextStyle _geist(double size, double weight, {Color? color, Paint? foreground, double tracking = 0}) => TextStyle(
  fontFamily: 'Geist',
  fontSize: size,
  height: 1.0,
  letterSpacing: tracking,
  fontWeight: FontWeight.w500,
  fontVariations: [FontVariation('wght', weight)],
  fontFeatures: const [FontFeature.tabularFigures()],
  color: foreground == null ? color : null,
  foreground: foreground,
);

/// Paints [text] centred on the current origin.
void _text(Canvas c, String text, TextStyle style) {
  final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();
  tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
}

/// The stamped weight: a light outline under a warm fill, squeezed by the
/// perspective so it sits on the face.
void _stamp(Canvas c, String text, Offset at, double size, {double sx = _k}) {
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(sx, 1);
  _text(c, text, _geist(size, 600, foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = _stampStroke));
  _text(c, text, _geist(size, 600, color: _stampFill));
  c.restore();
}

// ------------------------------------------------------------ cylinders

Path _side(double x0, double x1, double cy, double r) {
  final arc = Radius.elliptical(r * _k, r);
  return Path()
    ..moveTo(x0, cy - r)
    ..lineTo(x1, cy - r)
    ..arcToPoint(Offset(x1, cy + r), radius: arc, clockwise: true)
    ..lineTo(x0, cy + r)
    ..arcToPoint(Offset(x0, cy - r), radius: arc, clockwise: true)
    ..close();
}

Rect _faceRect(double x, double cy, double r) => Rect.fromCenter(center: Offset(x, cy), width: 2 * r * _k, height: 2 * r);

Paint _vertical(double cy, double r, List<Color> colors, List<double> stops) => Paint()
  ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors, stops: stops).createShader(Rect.fromLTWH(0, cy - r, 1, 2 * r));

void _metalCylinder(Canvas c, double x0, double x1, double cy, double r, {Color? faceColor}) {
  c.drawPath(_side(x0, x1, cy, r), _vertical(cy, r, _metalStops, _metalAt));
  final face = _faceRect(x1, cy, r);
  c.drawOval(
    face,
    faceColor != null
        ? (Paint()..color = faceColor)
        : (Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_metalFaceA, _metalFaceB]).createShader(face)),
  );
  c.drawOval(face, Paint()..style = PaintingStyle.stroke..strokeWidth = 0.8..color = const Color(0x59000000));
}

void _knurl(Canvas c, double x0, double x1, double cy, double r) {
  c.save();
  c.clipRect(Rect.fromLTRB(x0, cy - r, x1, cy + r));
  final p = Paint()..strokeWidth = 0.8..color = const Color(0x59000000);
  for (var x = x0 - 2 * r; x < x1 + 2 * r; x += 3) {
    c.drawLine(Offset(x, cy + r), Offset(x + 2 * r, cy - r), p);
  }
  c.restore();
}

void _shadow(Canvas c, _Pal pal, Offset centre, double rx) {
  c.drawOval(
    Rect.fromCenter(center: centre, width: 2 * rx, height: 12),
    Paint()..color = pal.shadow..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
  );
}

/// Plate face: radial sand with edge, groove and hub.
void _plateFace(Canvas c, double x, double cy, double r, {double hub = 16}) {
  final face = _faceRect(x, cy, r);
  c.drawOval(face, Paint()..shader = const RadialGradient(center: Alignment(-0.4, -0.5), radius: 1.0, colors: _faceStops, stops: _faceAt).createShader(face));
  c.drawOval(face, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = _faceEdge);
  c.drawOval(_faceRect(x, cy, r * 0.86), Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = _faceGroove);
  final h = math.min(hub, r * 0.3);
  c.drawOval(_faceRect(x, cy, h), Paint()..color = _hub);
}

// -------------------------------------------------------------- the bar

const _plateKg = [25.0, 20, 15, 10, 5, 2.5, 1.25];
const _plateR = <double>[70, 66, 57, 48, 36, 28, 23];
const _plateT = <double>[24, 21, 18, 15, 11, 9, 7];

int _row(double kg) {
  var best = 0;
  for (var i = 1; i < _plateKg.length; i++) {
    if ((kg - _plateKg[i]).abs() < (kg - _plateKg[best]).abs()) best = i;
  }
  return best;
}

double _radius(double kg) => _plateR[_row(kg)];
double _thick(double kg) => _plateT[_row(kg)];

const _barW = 361.0;
const _barH = 188.0;
const _cy = 100.0;
const _sleeveEnd = 342.0;
const _slide = 60.0;
const _inTime = Duration(milliseconds: 340);
const _outTime = Duration(milliseconds: 170);
const _bumpTime = Duration(milliseconds: 300);
const _overshoot = Cubic(0.22, 1.0, 0.36, 1.1);

class _Plate {
  _Plate(this.kg, this.born, this.size);
  final double kg;

  /// [kg] as kg, which sets how big it is drawn.
  final double size;
  final Duration? born; // null: already in place
  Duration? died;
  double x0 = 128;
}

/// The bar in perspective with the plates on one sleeve.
class BarLoad extends StatefulWidget {
  const BarLoad({super.key, required this.bar, required this.perSide, required this.onBarTap, required this.onTakeOff, this.unit = 'kg'});

  /// Weights are in [unit], 'kg' or 'lb'.
  final String unit;
  final double bar;
  final List<double> perSide;
  final VoidCallback onBarTap;
  final VoidCallback onTakeOff;

  @override
  State<BarLoad> createState() => _BarLoadState();
}

class _BarLoadState extends State<BarLoad> with SingleTickerProviderStateMixin {
  final _plates = <_Plate>[];
  final _now = ValueNotifier<Duration>(Duration.zero);
  late final Ticker _ticker = createTicker(_tick);
  Duration _offset = Duration.zero;
  double _outerX = 124;

  @override
  void initState() {
    super.initState();
    _sync(widget.perSide, instant: true);
  }

  @override
  void didUpdateWidget(BarLoad old) {
    super.didUpdateWidget(old);
    _sync(widget.perSide, instant: Motion.still(context));
  }

  @override
  void dispose() {
    _ticker.dispose();
    _now.dispose();
    super.dispose();
  }

  void _sync(List<double> next, {required bool instant}) {
    final alive = _plates.where((p) => p.died == null).toList();
    var i = 0;
    while (i < alive.length && i < next.length && alive[i].kg == next[i]) {
      i++;
    }
    for (var j = i; j < alive.length; j++) {
      instant ? _plates.remove(alive[j]) : alive[j].died = _now.value;
    }
    for (var j = i; j < next.length; j++) {
      _plates.add(_Plate(next[j], instant ? null : _now.value, _asKg(next[j], widget.unit)));
    }
    var x = 128.0;
    for (final p in _plates.where((p) => p.died == null)) {
      p.x0 = x;
      x += _thick(p.size) + 1;
    }
    _outerX = x - 1;
    if (_plates.any((p) => p.died != null || p.born != null) && !_ticker.isActive) {
      _offset = _now.value;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    _now.value = _offset + elapsed;
    _plates.removeWhere((p) => p.died != null && _now.value - p.died! >= _outTime);
    final busy = _plates.any((p) => p.died != null || (p.born != null && _now.value - p.born! < _inTime));
    if (!busy) _ticker.stop();
  }

  void _tap(Offset p) {
    final loaded = widget.perSide.isNotEmpty;
    if (loaded && p.dx >= 96 && p.dx <= _outerX + 8 && (p.dy - _cy).abs() <= 74) {
      widget.onTakeOff();
    } else if (p.dx < 112 || !loaded) {
      widget.onBarTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    // A bar of 0 is a plate-loaded machine: only the plates count.
    final sled = widget.bar == 0;
    final barText = sled ? 'Plates only' : 'Bar ${_kg(widget.bar)} ${widget.unit}';
    final line = widget.perSide.isEmpty ? (sled ? 'No plates' : 'Empty bar') : '${widget.perSide.map(_kg).join(' + ')} each side';
    final label = '$barText with ${widget.perSide.isEmpty ? 'no plates' : '${widget.perSide.map(_kg).join(' + ')} each side'}';
    final pal = _Pal.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth.isFinite ? box.maxWidth : _barW;
        final s = w / _barW;
        return Semantics(
          label: label,
          button: true,
          excludeSemantics: true,
          onTap: widget.onBarTap,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tap(d.localPosition / s),
            child: SizedBox(
              width: w,
              height: _barH * s,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _BarPainter(plates: _plates, now: _now, pal: pal, outerX: _outerX)),
                  ),
                  Positioned(left: 6 * s, top: (_cy + 16) * s, child: Text(barText, style: SignalType.caption.copyWith(color: c.textTertiary))),
                  Positioned(right: 0, bottom: 0, child: Text(line, style: SignalType.caption.copyWith(color: c.textSecondary))),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.plates, required this.now, required this.pal, required this.outerX}) : super(repaint: now);

  final List<_Plate> plates;
  final ValueListenable<Duration> now;
  final _Pal pal;
  final double outerX;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / _barW);
    c.clipRect(const Rect.fromLTWH(0, 0, _barW, _barH));
    final t = now.value;
    final alive = plates.where((p) => p.died == null).toList();

    var maxR = 23.0;
    for (final p in plates) {
      maxR = math.max(maxR, _radius(p.size));
    }
    _shadow(c, pal, Offset(_sleeveEnd / 2, _cy + maxR + 4), _sleeveEnd * 0.46);

    // Shaft, collar, sleeve.
    _metalCylinder(c, -10, 112, _cy, 7);
    _knurl(c, 0, 100, _cy, 7);
    _metalCylinder(c, 112, 124, _cy, 23);
    _metalCylinder(c, 124, _sleeveEnd, _cy, 13, faceColor: _endCap);

    for (final p in plates) {
      final dying = p.died != null;
      final since = dying ? t - p.died! : (p.born == null ? _inTime : t - p.born!);
      final double dx;
      final double alpha;
      if (dying) {
        final u = (since.inMicroseconds / _outTime.inMicroseconds).clamp(0.0, 1.0);
        dx = _slide * Curves.easeIn.transform(u);
        alpha = 1 - u;
      } else {
        final u = (since.inMicroseconds / _inTime.inMicroseconds).clamp(0.0, 1.0);
        dx = _slide * (1 - _overshoot.transform(u));
        alpha = Curves.easeOut.transform(math.min(1, u * 2));
      }
      double? next;
      final i = alive.indexOf(p);
      if (i >= 0 && i + 1 < alive.length) next = alive[i + 1].size;
      if (alpha < 1) c.saveLayer(null, Paint()..color = Color.fromRGBO(255, 255, 255, alpha));
      c.save();
      c.translate(dx, 0);
      _drawPlate(c, p, next);
      c.restore();
      if (alpha < 1) c.restore();
    }

    // The sleeve passes through the hubs.
    final tipFrom = alive.isEmpty ? 124.0 : outerX;
    _metalCylinder(c, tipFrom, _sleeveEnd, _cy, 13, faceColor: _endCap);
  }

  void _drawPlate(Canvas c, _Plate p, double? nextKg) {
    final r = _radius(p.size);
    final x0 = p.x0;
    final x1 = x0 + _thick(p.size);
    c.drawPath(_side(x0, x1, _cy, r), _vertical(_cy, r, _bandStops, _bandAt));
    c.drawPath(_side(x0, x1, _cy, r), Paint()..style = PaintingStyle.stroke..strokeWidth = 0.8..color = _faceEdge);
    _plateFace(c, x1, _cy, r);

    final label = _kg(p.kg);
    if (nextKg == null) {
      _stamp(c, label, Offset(x1, _cy - 0.56 * r), math.min(20, 0.32 * r) * 1.4);
    } else {
      final rn = _radius(nextKg);
      if (rn < 0.82 * r) {
        _stamp(c, label, Offset(x1, _cy - (rn + 0.48 * (r - rn))), math.min(15, 0.5 * (r - rn)) * 1.4);
      } else if (_thick(p.size) >= 11) {
        c.save();
        c.translate((x0 + x1) / 2, _cy);
        c.rotate(-math.pi / 2);
        _text(c, label, _geist(11, 600, color: _bandText));
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) => true;
}

// ---------------------------------------------------------- plate rack

/// Face-on iron plates in a scrolling row. A tap adds a pair.
class PlateRack extends StatelessWidget {
  const PlateRack({super.key, required this.onAdd, this.plates = const [25, 20, 15, 10, 5, 2.5, 1.25], this.unit = 'kg'});

  final ValueChanged<double> onAdd;
  final List<double> plates;

  /// [plates] are in [unit], 'kg' or 'lb'.
  final String unit;

  static const _w = 80.0;
  static const _gap = 2.0;

  @override
  Widget build(BuildContext context) {
    final pal = _Pal.of(context);
    return SizedBox(
      height: 88,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const _SnapPhysics(extent: _w + _gap),
        itemCount: plates.length,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (context, i) {
          final kg = plates[i];
          final r = _rackRadius(_asKg(kg, unit));
          final size = r >= 33 ? 20.0 : (r >= 26 ? 16.0 : 13.0);
          return Semantics(
            label: 'Add ${_kg(kg)} $unit each side',
            button: true,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onAdd(kg),
              child: SizedBox(
                width: _w,
                height: 88,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(size: const Size(_w, 88), painter: _IronPainter(r, pal)),
                    Transform.translate(offset: Offset(0, -0.22 * r), child: Text(_kg(kg), style: _geist(size, 700, color: _ironNumber))),
                    Transform.translate(
                      offset: Offset(0, 0.5 * r),
                      child: Text(unit.toUpperCase(), style: _geist(9, 600, color: _ironNumber.withValues(alpha: 0.6), tracking: 1)),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  static double _rackRadius(double kg) => const <double>[38, 36, 33, 30, 26, 23, 21][_row(kg)];
}

class _IronPainter extends CustomPainter {
  _IronPainter(this.r, this.pal);
  final double r;
  final _Pal pal;

  @override
  void paint(Canvas c, Size size) {
    final mid = size.center(Offset.zero);
    final disc = Rect.fromCircle(center: mid, radius: r);
    c.drawCircle(mid, r, Paint()..shader = RadialGradient(center: const Alignment(-0.4, -0.5), radius: 1.0, colors: [pal.ironHi, pal.ironLo]).createShader(disc));
    c.drawCircle(mid, r - 0.5, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = pal.ironEdge);
    c.drawCircle(mid, r * 0.8, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = const Color(0x73000000));
    c.drawCircle(mid + Offset(0, 0.18 * r), r * 0.11, Paint()..color = const Color(0xCC111215));
  }

  @override
  bool shouldRepaint(_IronPainter old) => old.r != r || old.pal.dark != pal.dark;
}

// ---------------------------------------------- dumbbell and kettlebell

/// Bumps its child up and back whenever [value] changes.
class _Bump extends StatefulWidget {
  const _Bump({required this.value, required this.child});
  final double value;
  final Widget child;

  @override
  State<_Bump> createState() => _BumpState();
}

class _BumpState extends State<_Bump> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: _bumpTime);

  @override
  void didUpdateWidget(_Bump old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !Motion.still(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.translate(offset: Offset(0, -6 * math.sin(math.pi * Motion.settle.transform(_c.value))), child: child),
    child: widget.child,
  );
}

class DumbbellPicture extends StatelessWidget {
  const DumbbellPicture({super.key, required this.kg, this.unit = 'kg'});
  final double kg;

  /// [kg] is in [unit], 'kg' or 'lb'.
  final String unit;

  @override
  Widget build(BuildContext context) {
    final pal = _Pal.of(context);
    return Semantics(
      label: 'Dumbbell ${_kg(kg)} $unit',
      image: true,
      excludeSemantics: true,
      child: _Bump(
        value: kg,
        child: AspectRatio(aspectRatio: 361 / 168, child: CustomPaint(painter: _DumbbellPainter(kg, pal, _asKg(kg, unit)))),
      ),
    );
  }
}

class _DumbbellPainter extends CustomPainter {
  _DumbbellPainter(this.kg, this.pal, this.drawn);
  final double kg, drawn;
  final _Pal pal;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 361);
    const cy = 84.0;
    final r = 30 + 0.75 * drawn;
    final t = 28 + 0.5 * drawn;
    const h0 = 180.5 - 42;
    const h1 = 180.5 + 42;
    _shadow(c, pal, Offset(180.5, cy + r + 2), (h1 - h0) / 2 + t + 10);
    _head(c, h0 - t, h0, cy, r);
    _metalCylinder(c, h0, h1, cy, 3.5);
    _knurl(c, h0 + 6, h1 - 6, cy, 3.5);
    _head(c, h1, h1 + t, cy, r);
    _stamp(c, _kg(kg), Offset(h1 + t, cy), 0.5 * r);
  }

  void _head(Canvas c, double x0, double x1, double cy, double r) {
    _metalCylinder(c, x0, x1, cy, r);
  }

  @override
  bool shouldRepaint(_DumbbellPainter old) => old.kg != kg || old.pal.dark != pal.dark;
}

class KettlebellPicture extends StatelessWidget {
  const KettlebellPicture({super.key, required this.kg, this.unit = 'kg'});
  final double kg;

  /// [kg] is in [unit], 'kg' or 'lb'.
  final String unit;

  @override
  Widget build(BuildContext context) {
    final pal = _Pal.of(context);
    return Semantics(
      label: 'Kettlebell ${_kg(kg)} $unit',
      image: true,
      excludeSemantics: true,
      child: _Bump(
        value: kg,
        child: AspectRatio(aspectRatio: 361 / 168, child: CustomPaint(painter: _KettlebellPainter(kg, pal, _asKg(kg, unit)))),
      ),
    );
  }
}

class _KettlebellPainter extends CustomPainter {
  _KettlebellPainter(this.kg, this.pal, this.drawn);
  final double kg, drawn;
  final _Pal pal;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 361);
    final r = 28 + 0.6 * drawn;
    final cx = 180.5;
    final cy = 84 + 0.275 * r;
    _shadow(c, pal, Offset(cx, cy + r), r * 0.9);

    // Handle first, so the body sits over its feet.
    final w = 0.2 * r;
    final handle = Path()
      ..moveTo(cx - 0.6 * r, cy - 0.55 * r)
      ..cubicTo(cx - 0.75 * r, cy - 1.75 * r, cx + 0.75 * r, cy - 1.75 * r, cx + 0.6 * r, cy - 0.55 * r);
    final hb = Rect.fromLTRB(cx - r, cy - 1.5 * r, cx + r, cy - 0.5 * r);
    c.drawPath(
      handle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _bandStops, stops: _bandAt).createShader(hb),
    );

    // Flat base and body.
    c.drawOval(Rect.fromCenter(center: Offset(cx, cy + r * 0.97), width: r * 0.9, height: r * 0.16), Paint()..color = _base);
    final body = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    c.drawCircle(Offset(cx, cy), r, Paint()..shader = const RadialGradient(center: Alignment(-0.4, -0.5), radius: 1.0, colors: _faceStops, stops: _faceAt).createShader(body));
    c.drawCircle(Offset(cx, cy), r, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = _faceEdge);
    _stamp(c, _kg(kg), Offset(cx, cy + 0.08 * r), 0.5 * r, sx: 1);
  }

  @override
  bool shouldRepaint(_KettlebellPainter old) => old.kg != kg || old.pal.dark != pal.dark;
}

// --------------------------------------------------------------- picker

/// A row of 48 pt tokens (hexagons for dumbbells, bells for kettlebells).
class WeightPicker extends StatefulWidget {
  const WeightPicker({super.key, required this.values, required this.value, required this.onPick, required this.shape, this.unit = 'kg'});

  /// [values] are in [unit], 'kg' or 'lb'.
  final String unit;

  final List<double> values;
  final double value;
  final ValueChanged<double> onPick;
  final WeightShape shape;

  @override
  State<WeightPicker> createState() => _WeightPickerState();
}

class _WeightPickerState extends State<WeightPicker> {
  static const _w = 50.0;
  final _scroll = ScrollController();
  bool _placed = false;

  int get _index => _nearest(widget.values, widget.value);

  void _centre({required bool animate}) {
    if (!_scroll.hasClients) return;
    final to = (_index * _w).clamp(0.0, _scroll.position.maxScrollExtent);
    if (animate) {
      _scroll.animateTo(to, duration: Motion.base, curve: Motion.move);
    } else {
      _scroll.jumpTo(to);
    }
  }

  @override
  void didUpdateWidget(WeightPicker old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value || old.unit != widget.unit || old.values.length != widget.values.length) {
      final still = Motion.still(context);
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _centre(animate: !still) : null);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final pal = _Pal.of(context);
    final picked = _index;
    return LayoutBuilder(
      builder: (context, box) {
        final pad = math.max(0.0, (box.maxWidth - _w) / 2);
        if (!_placed) {
          _placed = true;
          WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _centre(animate: false) : null);
        }
        return SizedBox(
          height: 56,
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Row(
              children: [
                for (final (i, v) in widget.values.indexed)
                  Semantics(
                    label: '${_kg(v)} ${widget.unit}',
                    button: true,
                    selected: i == picked,
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => widget.onPick(v),
                      child: SizedBox(
                        width: _w,
                        height: 56,
                        child: Center(
                          child: _Token(
                            shape: widget.shape,
                            fill: i == picked ? c.sand : pal.token,
                            child: Text(_kg(v), style: _geist(v % 1 == 0 ? 17 : 14, 600, color: i == picked ? _pickedText : pal.tokenText)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Token extends StatelessWidget {
  const _Token({required this.shape, required this.fill, required this.child});
  final WeightShape shape;
  final Color fill;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (shape == WeightShape.bell) {
      return AnimatedContainer(
        duration: Motion.quick,
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(48 * 0.46),
            topRight: Radius.circular(48 * 0.46),
            bottomLeft: Radius.circular(48 * 0.38),
            bottomRight: Radius.circular(48 * 0.38),
          ),
        ),
        child: child,
      );
    }
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: fill),
      duration: Motion.quick,
      builder: (context, color, child) => CustomPaint(
        size: const Size(48, 48),
        painter: _HexPainter(color ?? fill),
        child: SizedBox(width: 48, height: 48, child: Center(child: child)),
      ),
      child: child,
    );
  }
}

class _HexPainter extends CustomPainter {
  _HexPainter(this.color);
  final Color color;

  @override
  void paint(Canvas c, Size size) {
    final mid = size.center(Offset.zero);
    final r = size.width / 2;
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 6 + i * math.pi / 3;
      final p = mid + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    c.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HexPainter old) => old.color != color;
}

// ------------------------------------------------------------ pin stack

/// A machine's weight stack: tap where the pin goes.
class PinStack extends StatefulWidget {
  const PinStack({super.key, required this.step, required this.max, required this.value, required this.onPick, this.unit = 'kg'});

  /// [step], [max] and [value] are in [unit], 'kg' or 'lb'.
  final String unit;

  final double step;
  final double max;
  final double value;
  final ValueChanged<double> onPick;

  @override
  State<PinStack> createState() => _PinStackState();
}

class _PinStackState extends State<PinStack> {
  static const _row = 44.0;
  static const _pitch = 48.0;
  static const _height = 200.0;
  static const _pad = (_height - _row) / 2;

  late final _scroll = ScrollController(initialScrollOffset: _index * _pitch);

  List<double> get _values {
    final n = (widget.max / widget.step + 1e-9).floor();
    final out = [for (var i = 1; i <= n; i++) double.parse((i * widget.step).toStringAsFixed(4))];
    // A weight that is not on these steps (set before the stack was, or in
    // the other unit) still gets its own plate, so the pin and the number
    // always agree.
    final v = widget.value;
    if (v > 0 && !out.any((x) => (x - v).abs() < 1e-6)) {
      out
        ..add(v)
        ..sort();
    }
    return out;
  }

  int get _index => _nearest(_values, widget.value);

  @override
  void didUpdateWidget(PinStack old) {
    super.didUpdateWidget(old);
    if ((old.value != widget.value || old.step != widget.step || old.unit != widget.unit) && _scroll.hasClients) {
      final to = (_index * _pitch).clamp(0.0, _scroll.position.maxScrollExtent);
      if (Motion.still(context)) {
        _scroll.jumpTo(to);
      } else {
        _scroll.animateTo(to, duration: Motion.base, curve: Motion.move);
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final pal = _Pal.of(context);
    final values = _values;
    final idx = _index;
    final still = Motion.still(context);
    return Semantics(
      label: 'Weight stack, pin at ${_kg(widget.value)} ${widget.unit}',
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth.isFinite ? box.maxWidth : 280.0;
              final pw = math.min(240.0, w - 32);
              final left = (w - pw) / 2;
              return SizedBox(
                width: w,
                height: _height,
                child: ClipRect(
                  child: Stack(
                    children: [
                      for (final x in [left + 16, left + pw - 56]) Positioned(left: x, top: 0, bottom: 0, width: 6, child: _Rod()),
                      SingleChildScrollView(
                        controller: _scroll,
                        physics: const _SnapPhysics(extent: _pitch),
                        child: SizedBox(
                          width: w,
                          height: 2 * _pad + values.length * _pitch - (_pitch - _row),
                          child: Stack(
                            children: [
                              for (var i = 0; i < values.length; i++)
                                Positioned(
                                  left: left,
                                  width: pw,
                                  top: _pad + i * _pitch,
                                  height: _row,
                                  child: Semantics(
                                    label: '${_kg(values[i])} ${widget.unit}',
                                    button: true,
                                    selected: i == idx,
                                    excludeSemantics: true,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => widget.onPick(values[i]),
                                      child: _StackPlate(label: _kg(values[i]), lifted: i <= idx, pal: pal, sand: c.sand),
                                    ),
                                  ),
                                ),
                              AnimatedPositioned(
                                duration: still ? Duration.zero : Motion.base,
                                curve: Motion.move,
                                left: left + pw - 20,
                                top: _pad + idx * _pitch + (_row - 12) / 2,
                                width: 30,
                                height: 12,
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: c.sand,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: const Color(0x66000000), width: 0.8),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: Space.sm),
          Text('Tap where the pin goes', style: SignalType.caption.copyWith(color: c.textTertiary)),
        ],
      ),
    );
  }
}

class _Rod extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xFF26272A), Color(0xFFB1B2B5), Color(0xFF414245)]),
    ),
  );
}

class _StackPlate extends StatelessWidget {
  const _StackPlate({required this.label, required this.lifted, required this.pal, required this.sand});
  final String label;
  final bool lifted;
  final _Pal pal;
  final Color sand;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: Motion.quick,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(6),
      color: lifted ? sand : null,
      gradient: lifted ? null : LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [pal.ironHi, pal.ironLo]),
      border: Border.all(color: lifted ? const Color(0x33000000) : pal.ironEdge, width: 0.8),
    ),
    child: Text(label, style: _geist(15, 600, color: lifted ? _pickedText : _ironNumber)),
  );
}

// ------------------------------------------------------------- snapping

/// Settles on multiples of [extent] after a fling.
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics({super.parent, required this.extent});
  final double extent;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) => _SnapPhysics(parent: buildParent(ancestor), extent: extent);

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) || (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tol = toleranceFor(position);
    var item = position.pixels / extent;
    if (velocity > tol.velocity) {
      item = item.ceilToDouble();
    } else if (velocity < -tol.velocity) {
      item = item.floorToDouble();
    } else {
      item = item.roundToDouble();
    }
    final target = (item * extent).clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < tol.distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tol);
  }

  @override
  bool get allowImplicitScrolling => false;
}
