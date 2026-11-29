import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'chart_kit.dart';
import 'signal.dart';

/// One day's value; null when nothing was measured.
class TrendPoint {
  const TrendPoint(this.day, this.value);
  final DateTime day;
  final double? value;
}

/// A metric across days, in the shared chart grammar
/// (docs/design/analytics-language.md): your normal as a band, gaps for
/// missing days, the latest as a ringed dot, scrub to read any day.
class TrendChart extends StatefulWidget {
  const TrendChart({
    super.key,
    required this.points,
    required this.color,
    this.normal,
    this.unit = '',
    this.decimals = 0,
    this.format,
    this.onReadout,
    this.height = 170,
  });

  final List<TrendPoint> points;
  final Color color;
  final (double, double)? normal;
  final String unit;
  final int decimals;

  /// Formats a value for the readout (default: number + unit).
  final String Function(double)? format;
  final ValueChanged<String?>? onReadout;
  final double height;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

class _TrendChartState extends State<TrendChart> with SingleTickerProviderStateMixin {
  late final _draw = AnimationController(vsync: this, duration: Motion.draw);
  int? _at;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_draw.isDismissed) return;
    Motion.still(context) ? _draw.value = 1 : _draw.forward();
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  String _fmt(double v) => widget.format?.call(v) ?? '${v.toStringAsFixed(widget.decimals)}${widget.unit}';

  void _scrub(double x, double w) {
    final n = widget.points.length;
    if (n == 0) return;
    final i = n == 1 ? 0 : (x / w * (n - 1)).round().clamp(0, n - 1);
    if (i != _at) {
      Feel.choose();
      setState(() => _at = i);
      final p = widget.points[i];
      final d = p.day;
      widget.onReadout?.call(
          '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}, ${p.value == null ? 'not measured' : _fmt(p.value!)}');
    }
  }

  void _end() {
    setState(() => _at = null);
    widget.onReadout?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return LayoutBuilder(
      builder: (context, box) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (e) => _scrub(e.localPosition.dx, box.maxWidth),
        onHorizontalDragUpdate: (e) => _scrub(e.localPosition.dx, box.maxWidth),
        onHorizontalDragEnd: (_) => _end(),
        onLongPressStart: (e) => _scrub(e.localPosition.dx, box.maxWidth),
        onLongPressMoveUpdate: (e) => _scrub(e.localPosition.dx, box.maxWidth),
        onLongPressEnd: (_) => _end(),
        child: AnimatedBuilder(
          animation: _draw,
          builder: (context, _) => CustomPaint(
            size: Size(box.maxWidth, widget.height),
            painter: _TrendPainter(
              points: widget.points,
              normal: widget.normal,
              color: widget.color,
              c: c,
              progress: Motion.drawCurve.transform(_draw.value),
              at: _at,
              label: _fmt,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.normal,
    required this.color,
    required this.c,
    required this.progress,
    required this.at,
    required this.label,
  });

  final List<TrendPoint> points;
  final (double, double)? normal;
  final Color color;
  final SignalColors c;
  final double progress;
  final int? at;
  final String Function(double) label;

  static const _top = 26.0, _axis = 20.0;

  @override
  void paint(Canvas canvas, Size size) {
    final vals = [for (final p in points) if (p.value != null) p.value!];
    if (vals.isEmpty) return;
    final w = size.width, bottom = size.height - _axis;
    final minV = vals.reduce(math.min), maxV = vals.reduce(math.max);
    var lo = minV, hi = maxV;
    if (normal != null) {
      lo = math.min(lo, normal!.$1);
      hi = math.max(hi, normal!.$2);
    }
    final pad = hi - lo < 1e-9 ? math.max(1.0, hi.abs() * 0.05) : (hi - lo) * 0.18;
    lo -= pad;
    hi += pad;
    final n = points.length;
    double x(int i) => n == 1 ? w / 2 : 6 + i / (n - 1) * (w - 12);
    double y(double v) => bottom - (v - lo) / (hi - lo) * (bottom - _top);
    final cap = SignalType.caption.copyWith(color: c.textTertiary);

    // Label row: the range of what is drawn.
    drawText(canvas, maxV == minV ? label(maxV) : '${label(minV)} – ${label(maxV)}', Offset(w, 0), cap, right: true);

    // Your normal: a soft band.
    if (normal != null) {
      canvas.drawRRect(
        RRect.fromLTRBR(0, y(normal!.$2), w, y(normal!.$1), const Radius.circular(8)),
        Paint()..color = color.withValues(alpha: 0.09),
      );
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w * progress, size.height));
    final pts = [for (var i = 0; i < n; i++) points[i].value == null ? null : Offset(x(i), y(points[i].value!))];
    final line = smoothPath(pts);
    // Light fill under each continuous run.
    var run = <Offset>[];
    void fill() {
      if (run.length >= 2) {
        final area = smoothPath(run)
          ..lineTo(run.last.dx, bottom)
          ..lineTo(run.first.dx, bottom)
          ..close();
        // The theme's soft fill: the hue fading down to the baseline.
        canvas.drawPath(
          area,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: 0.26), color.withValues(alpha: 0.0)],
            ).createShader(Rect.fromLTRB(0, _top, w, bottom)),
        );
      }
      run = [];
    }

    for (final p in pts) {
      if (p == null) {
        fill();
      } else {
        run.add(p);
      }
    }
    fill();
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (n <= 14) {
      for (final p in pts) {
        if (p != null) canvas.drawCircle(p, 2.4, Paint()..color = color);
      }
    }
    canvas.restore();

    // Latest: ringed dot.
    for (var i = n - 1; i >= 0; i--) {
      final p = pts[i];
      if (p == null) continue;
      if (progress >= 0.98) {
        canvas.drawCircle(p, 6, Paint()..color = c.canvas);
        canvas.drawCircle(p, 4.2, Paint()..color = color);
      }
      break;
    }

    // Axis: a baseline and the dates at the ends (and the middle).
    canvas.drawLine(Offset(0, bottom + 4), Offset(w, bottom + 4), Paint()..color = c.hairline);
    String day(DateTime d) => '${d.day} ${_months[d.month - 1]}';
    final ax = SignalType.axis.copyWith(color: c.textTertiary);
    drawText(canvas, day(points.first.day), Offset(0, size.height - 13), ax);
    if (n > 1) drawText(canvas, day(points.last.day), Offset(w, size.height - 13), ax, right: true);
    if (n >= 10) drawText(canvas, day(points[n ~/ 2].day), Offset(x(n ~/ 2), size.height - 13), ax, center: true);

    // Scrub.
    final a = at;
    if (a != null) {
      scrubLine(canvas, x(a), _top - 4, bottom, c);
      final p = pts[a];
      if (p != null) {
        canvas.drawCircle(p, 6, Paint()..color = c.canvas);
        canvas.drawCircle(p, 4.2, Paint()..color = c.text);
      }
    }
  }



  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.progress != progress || old.at != at || old.points != points || old.c != c || old.normal != normal;
}
