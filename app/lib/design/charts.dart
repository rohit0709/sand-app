import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../today/today_model.dart';
import 'chart_kit.dart';
import 'signal.dart';

// Chart rules (docs/design/design-language.md):
// - Values sit on a common scale; position carries the data, colour the metric.
// - Forecasts are the same hue as the measured line, drawn as dots.
// - Labels in Geist Mono; no gridlines unless values must be read off them.

String hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Draws a path progressively as [progress] goes 0 → 1.
Path _partial(Path p, double progress) {
  if (progress >= 1) return p;
  final out = Path();
  for (final m in p.computeMetrics()) {
    out.addPath(m.extractPath(0, m.length * progress), Offset.zero);
  }
  return out;
}


void _text(
  Canvas c,
  String s,
  Offset at,
  TextStyle style, {
  Alignment align = Alignment.topLeft,
}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final dx = at.dx - tp.width * (align.x + 1) / 2;
  final dy = at.dy - tp.height * (align.y + 1) / 2;
  tp.paint(c, Offset(dx, dy));
}

/// Animates a chart in once when it first appears.
class _DrawIn extends StatelessWidget {
  const _DrawIn({required this.builder, this.curve = Motion.drawCurve});
  final Widget Function(double progress) builder;
  final Curve curve;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: Motion.still(context) ? 1 : 0, end: 1),
    duration: Motion.draw,
    curve: curve,
    builder: (context, v, _) => builder(v),
  );
}

// ---------------------------------------------------------------------------
// Day line: Reserve from waking to bedtime, measured then forecast.
// ---------------------------------------------------------------------------

class DayLineChart extends StatefulWidget {
  const DayLineChart({super.key, required this.reserve, this.height = 120, this.showLabels = true, this.onReadout});

  final ReserveToday reserve;
  final double height;
  final bool showLabels;

  /// When given, the chart can be scrubbed; it reports time and Reserve.
  final ValueChanged<String?>? onReadout;

  @override
  State<DayLineChart> createState() => _DayLineChartState();
}

class _DayLineChartState extends State<DayLineChart> {
  double? _x;

  void _scrub(double x, double w) {
    final r = widget.reserve;
    final from = r.wake.millisecondsSinceEpoch, to = r.bedtime.millisecondsSinceEpoch;
    final t = DateTime.fromMillisecondsSinceEpoch((from + (x / w).clamp(0.0, 1.0) * (to - from)).round());
    final pts = t.isAfter(r.past.last.time) ? r.forecast : r.past;
    var best = pts.first;
    for (final p in pts) {
      if ((p.time.difference(t)).abs() < (best.time.difference(t)).abs()) best = p;
    }
    setState(() => _x = x.clamp(0.0, w));
    widget.onReadout?.call('${hhmm(t)}, Reserve ${best.value.round()}${t.isAfter(r.past.last.time) ? ', projected' : ''}');
  }

  void _end() {
    setState(() => _x = null);
    widget.onReadout?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final chart = SizedBox(
      height: widget.height,
      width: double.infinity,
      child: _DrawIn(
        builder: (p) => CustomPaint(
          painter: _DayLinePainter(widget.reserve, c, p, widget.showLabels),
          foregroundPainter: _x == null ? null : _ScrubLine(_x!, c.text),
        ),
      ),
    );
    if (widget.onReadout == null) return chart;
    return LayoutBuilder(
      builder: (context, box) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (e) => _scrub(e.localPosition.dx, box.maxWidth),
        onHorizontalDragUpdate: (e) => _scrub(e.localPosition.dx, box.maxWidth),
        onHorizontalDragEnd: (_) => _end(),
        onLongPressStart: (e) => _scrub(e.localPosition.dx, box.maxWidth),
        onLongPressMoveUpdate: (e) => _scrub(e.localPosition.dx, box.maxWidth),
        onLongPressEnd: (_) => _end(),
        child: chart,
      ),
    );
  }
}

class _ScrubLine extends CustomPainter {
  _ScrubLine(this.x, this.color);
  final double x;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawLine(Offset(x, 0), Offset(x, size.height - 14), Paint()..color = color);

  @override
  bool shouldRepaint(_ScrubLine old) => old.x != x || old.color != color;
}

class _DayLinePainter extends CustomPainter {
  _DayLinePainter(this.r, this.c, this.progress, this.showLabels);

  final ReserveToday r;
  final SignalColors c;
  final double progress;
  final bool showLabels;

  @override
  void paint(Canvas canvas, Size size) {
    final top = showLabels ? 26.0 : 6.0;
    final bottom = size.height - (showLabels ? 22 : 2);
    final w = size.width;
    final span = r.bedtime.difference(r.wake).inMinutes.toDouble();
    double x(DateTime t) => (t.difference(r.wake).inMinutes / span).clamp(0, 1) * w;
    // Scale fitted to the day's values, not 0–100, so the shape is visible.
    final all = [for (final p in [...r.past, ...r.forecast]) p.value];
    final lo = all.reduce(math.min) - 6, hi = all.reduce(math.max) + 6;
    double y(double v) => bottom - (v - lo) / (hi - lo) * (bottom - top);
    final color = c.reserve(r.nowValue);
    final cap = SignalType.caption.copyWith(color: c.textTertiary);

    if (showLabels) {
      drawText(canvas, 'Woke at ${r.wakeValue.round()}', Offset(0, 0), cap);
      drawText(canvas, '${r.bedtimeValue.round()} by ${hhmm(r.bedtime)}', Offset(w, 0), cap, right: true);
    }
    if (lo < 0) {
      final zy = y(0);
      for (var dx = 0.0; dx < w; dx += 7) {
        canvas.drawLine(Offset(dx, zy), Offset(dx + 3, zy), Paint()..color = c.hairlineStrong);
      }
    }

    // Planned sessions as soft bands.
    for (final e in r.ledger.where((e) => e.kind == LedgerKind.planned)) {
      canvas.drawRRect(
        RRect.fromLTRBR(x(e.start), top, x(e.end), bottom, const Radius.circular(6)),
        Paint()..color = c.strain.withValues(alpha: 0.08),
      );
    }

    final pastPts = [for (final p in r.past) Offset(x(p.time), y(p.value))];
    final forePts = [for (final p in r.forecast) Offset(x(p.time), y(p.value))];
    final past = smoothPath(pastPts);
    canvas.drawPath(
      _partial(past, progress),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    // Projection: dashed, same hue, lighter.
    final fore = _partial(smoothPath(forePts), progress);
    for (final m in fore.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(
          m.extractPath(d, math.min(d + 3.5, m.length)),
          Paint()
            ..color = color.withValues(alpha: 0.6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Now.
    final now = Offset(x(r.past.last.time), y(r.nowValue));
    canvas.drawCircle(now, 6, Paint()..color = c.canvas);
    canvas.drawCircle(now, 4.2, Paint()..color = color);

    if (!showLabels) return;
    canvas.drawLine(Offset(0, bottom + 4), Offset(w, bottom + 4), Paint()..color = c.hairline);
    final ax = SignalType.axis.copyWith(color: c.textTertiary);
    drawText(canvas, hhmm(r.wake), Offset(0, size.height - 14), ax);
    drawText(canvas, hhmm(r.bedtime), Offset(w, size.height - 14), ax, right: true);
    if (now.dx > 50 && now.dx < w - 50) {
      drawText(canvas, 'now', Offset(now.dx, size.height - 14), ax.copyWith(color: c.textSecondary), center: true);
    }
  }

  @override
  bool shouldRepaint(_DayLinePainter old) =>
      old.progress != progress || old.r != r || old.c != c;
}

// ---------------------------------------------------------------------------
// Ledger: a waterfall of what added to and spent Reserve.
// ---------------------------------------------------------------------------

/// One bar in the ledger waterfall.
class LedgerBar {
  const LedgerBar(this.label, this.from, this.to, this.kind, {this.isTotal = false});
  final String label;
  final double from;
  final double to;
  final LedgerKind kind;
  final bool isTotal;
}

/// Builds the waterfall bars so they always add up: yesterday's end, each
/// entry, the background cost of being awake, now, then planned entries and
/// the projected bedtime value.
List<LedgerBar> ledgerBars(ReserveToday r) {
  final bars = <LedgerBar>[LedgerBar('Last night', 0, r.yesterdayEnd, LedgerKind.added, isTotal: true)];
  var running = r.yesterdayEnd;
  final realised = r.ledger.where((e) => e.kind != LedgerKind.planned).toList();
  for (final e in realised) {
    bars.add(LedgerBar(e.label, running, running + e.amount, e.kind));
    running += e.amount;
  }
  final awake = r.nowValue - running;
  if (awake.abs() >= 0.5) {
    bars.add(LedgerBar('Being awake', running, r.nowValue, LedgerKind.spent));
  }
  bars.add(LedgerBar('Now', 0, r.nowValue, LedgerKind.added, isTotal: true));
  running = r.nowValue;
  final planned = r.ledger.where((e) => e.kind == LedgerKind.planned).toList();
  for (final e in planned) {
    bars.add(LedgerBar(e.label, running, running + e.amount, LedgerKind.planned));
    running += e.amount;
  }
  final rest = r.bedtimeValue - running;
  if (rest.abs() >= 0.5) {
    bars.add(LedgerBar('Evening', running, r.bedtimeValue, LedgerKind.planned));
  }
  bars.add(LedgerBar('Bedtime', 0, r.bedtimeValue, LedgerKind.planned, isTotal: true));
  return bars;
}

class LedgerChart extends StatelessWidget {
  const LedgerChart({super.key, required this.reserve, this.height = 190});

  final ReserveToday reserve;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: _DrawIn(
        curve: Motion.linear,
        builder: (p) => CustomPaint(painter: _LedgerPainter(ledgerBars(reserve), reserve, c, p)),
      ),
    );
  }
}

class _LedgerPainter extends CustomPainter {
  _LedgerPainter(this.bars, this.r, this.c, this.progress);

  final List<LedgerBar> bars;
  final ReserveToday r;
  final SignalColors c;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 18.0;
    const labelSpace = 30.0;
    final bottom = size.height - labelSpace;
    final maxV = bars.map((b) => math.max(b.from, b.to)).reduce(math.max).clamp(40, 100).toDouble();
    double y(double v) => bottom - (v / maxV) * (bottom - top);
    final n = bars.length;
    final slot = size.width / n;
    final w = math.min(slot * 0.62, 26.0);
    final axis = SignalType.axis.copyWith(color: c.textTertiary);

    canvas.drawLine(Offset(0, bottom), Offset(size.width, bottom), Paint()..color = c.hairline);

    for (var i = 0; i < n; i++) {
      final b = bars[i];
      final cx = slot * (i + 0.5);
      // Each column starts 20 ms after the last, at most 300 ms in all.
      final ms = Motion.draw.inMilliseconds;
      final apart = math.min(20.0, 300 / n);
      final grow = Motion.drawCurve.transform(((progress * ms - i * apart) / (ms - (n - 1) * apart)).clamp(0, 1).toDouble());
      final from = b.from;
      final to = from + (b.to - from) * grow;
      final hi = y(math.max(from, to)), lo = y(math.min(from, to));
      final rect = RRect.fromLTRBR(cx - w / 2, hi, cx + w / 2, math.max(lo, hi + 1.5), const Radius.circular(4));

      final Color col;
      if (b.isTotal) {
        col = b.label == 'Last night' ? c.textTertiary : c.reserve(b.to);
      } else if (b.kind == LedgerKind.added) {
        col = c.sleep;
      } else if (b.kind == LedgerKind.planned) {
        col = c.strain;
      } else {
        col = c.load;
      }

      if (b.kind == LedgerKind.planned && !b.isTotal) {
        _dashedRRect(canvas, rect, col);
      } else if (b.kind == LedgerKind.planned && b.isTotal) {
        canvas.drawRRect(rect, Paint()..color = col.withValues(alpha: 0.35));
      } else {
        canvas.drawRRect(rect, Paint()..color = col);
      }

      // Connector to the next bar.
      if (i < n - 1 && grow >= 1) {
        final level = y(b.to);
        canvas.drawLine(
          Offset(cx + w / 2, level),
          Offset(cx + slot - w / 2, level),
          Paint()
            ..color = c.hairlineStrong
            ..strokeWidth = 1,
        );
      }

      // Value above, label below.
      if (grow >= 1) {
        final delta = b.isTotal ? '${b.to.round()}' : '${b.to >= b.from ? '+' : '−'}${(b.to - b.from).abs().round()}';
        _text(canvas, delta, Offset(cx, hi - 3), axis.copyWith(color: b.isTotal ? c.text : c.textSecondary), align: Alignment.bottomCenter);
      }
      // Only the totals are labelled under the chart; every other bar is
      // named in the list below it, in the same colour, so labels never crowd.
      if (b.isTotal) _labelUnder(canvas, b.label, cx, bottom + 6, slot * 1.6, axis);
    }
  }

  void _labelUnder(Canvas canvas, String s, double cx, double y, double slot, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: s.toLowerCase(), style: style),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 2,
    )..layout(maxWidth: slot);
    tp.paint(canvas, Offset(cx - tp.width / 2, y));
  }

  void _dashedRRect(Canvas canvas, RRect r, Color col) {
    final path = Path()..addRRect(r);
    final paint = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 6) {
        canvas.drawPath(m.extractPath(d, math.min(d + 3, m.length)), paint);
      }
    }
    canvas.drawRRect(r, Paint()..color = col.withValues(alpha: 0.10));
  }

  @override
  bool shouldRepaint(_LedgerPainter old) => old.progress != progress || old.r != r || old.c != c;
}

// ---------------------------------------------------------------------------
// Baseline band: 30 days against your normal range.
// ---------------------------------------------------------------------------

class BaselineChart extends StatelessWidget {
  const BaselineChart({
    super.key,
    required this.values,
    required this.normalLow,
    required this.normalHigh,
    required this.color,
    this.height = 140,
    this.unit = '',
    this.decimals = 0,
  });

  final List<double?> values;
  final double normalLow;
  final double normalHigh;
  final Color color;
  final double height;
  final String unit;
  final int decimals;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: _DrawIn(
        builder: (p) => CustomPaint(
          painter: _BaselinePainter(values, normalLow, normalHigh, color, c, p, unit, decimals),
        ),
      ),
    );
  }
}

class _BaselinePainter extends CustomPainter {
  _BaselinePainter(this.v, this.lo, this.hi, this.color, this.c, this.progress, this.unit, this.decimals);

  final List<double?> v;
  final double lo, hi;
  final Color color;
  final SignalColors c;
  final double progress;
  final String unit;
  final int decimals;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 20.0;
    final bottom = size.height - 16;
    final vals = v.whereType<double>().toList();
    if (vals.length < 2) return;
    var minV = math.min(vals.reduce(math.min), lo);
    var maxV = math.max(vals.reduce(math.max), hi);
    // A flat series (all values equal) still needs a scale to draw on.
    final pad = maxV - minV < 1e-9 ? math.max(1.0, maxV.abs() * 0.05) : (maxV - minV) * 0.12;
    minV -= pad;
    maxV += pad;
    double y(double val) => bottom - (val - minV) / (maxV - minV) * (bottom - top);
    double x(int i) => i / (v.length - 1) * (size.width - 6);
    final axis = SignalType.axis.copyWith(color: c.textTertiary);

    // Your normal.
    canvas.drawRRect(
      RRect.fromLTRBR(0, y(hi), size.width, y(lo), const Radius.circular(6)),
      Paint()..color = color.withValues(alpha: 0.10),
    );
    _text(
      canvas,
      'your normal ${lo.toStringAsFixed(decimals)}–${hi.toStringAsFixed(decimals)}$unit',
      Offset(0, 2),
      axis,
    );

    // Line, broken at missing days.
    final path = Path();
    var pen = false;
    for (var i = 0; i < v.length; i++) {
      final val = v[i];
      if (val == null) {
        pen = false;
        continue;
      }
      final o = Offset(x(i), y(val));
      pen ? path.lineTo(o.dx, o.dy) : path.moveTo(o.dx, o.dy);
      pen = true;
    }
    canvas.drawPath(
      _partial(path, progress),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    final lastI = v.lastIndexWhere((e) => e != null);
    if (progress >= 1 && lastI >= 0) {
      final o = Offset(x(lastI), y(v[lastI]!));
      canvas.drawCircle(o, 4, Paint()..color = c.canvas);
      canvas.drawCircle(o, 3.2, Paint()..color = color);
    }
    _text(canvas, '30 days', Offset(0, bottom + 4), axis);
    _text(canvas, 'today', Offset(size.width, bottom + 4), axis, align: Alignment.topRight);
  }

  @override
  bool shouldRepaint(_BaselinePainter old) => old.progress != progress || old.v != v || old.c != c;
}


// ---------------------------------------------------------------------------
// Sparkline: a quiet 30-day trace for rows.
// ---------------------------------------------------------------------------

class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, required this.color, this.width = 64, this.height = 22});

  final List<double?> values;
  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: CustomPaint(painter: _SparkPainter(values, color, context.signal)),
  );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.v, this.color, this.c);
  final List<double?> v;
  final Color color;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final vals = v.whereType<double>();
    if (vals.length < 2) return;
    final lo = vals.reduce(math.min), hi = vals.reduce(math.max);
    final range = (hi - lo).abs() < 1e-6 ? 1 : hi - lo;
    final path = Path();
    var pen = false;
    for (var i = 0; i < v.length; i++) {
      if (v[i] == null) {
        pen = false;
        continue;
      }
      final o = Offset(i / (v.length - 1) * (size.width - 3), size.height - 2 - (v[i]! - lo) / range * (size.height - 4));
      pen ? path.lineTo(o.dx, o.dy) : path.moveTo(o.dx, o.dy);
      pen = true;
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.v != v || old.color != color;
}
