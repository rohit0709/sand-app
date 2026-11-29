import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'signal.dart';

// Shared drawing for every chart (docs/design/analytics-language.md, chart
// grammar): smooth lines that never overshoot the data, band label rows,
// time axes, and the scrub line.

/// A smooth path through [pts] (x increasing) using monotone cubic
/// interpolation (Fritsch–Carlson): it passes through every point and never
/// invents a peak or dip the data does not have. Null y breaks the line.
Path smoothPath(List<Offset?> pts) {
  final path = Path();
  final runs = <List<Offset>>[];
  var cur = <Offset>[];
  for (final p in pts) {
    if (p == null) {
      if (cur.isNotEmpty) runs.add(cur);
      cur = [];
    } else {
      cur.add(p);
    }
  }
  if (cur.isNotEmpty) runs.add(cur);

  for (final r in runs) {
    if (r.length == 1) {
      path.addOval(Rect.fromCircle(center: r.first, radius: 0.8));
      continue;
    }
    final n = r.length;
    final d = [for (var i = 0; i < n - 1; i++) (r[i + 1].dy - r[i].dy) / math.max(1e-9, r[i + 1].dx - r[i].dx)];
    final m = List<double>.filled(n, 0);
    m[0] = d[0];
    m[n - 1] = d[n - 2];
    for (var i = 1; i < n - 1; i++) {
      m[i] = d[i - 1] * d[i] <= 0 ? 0 : (d[i - 1] + d[i]) / 2;
    }
    for (var i = 0; i < n - 1; i++) {
      if (d[i] == 0) {
        m[i] = 0;
        m[i + 1] = 0;
        continue;
      }
      final a = m[i] / d[i], b = m[i + 1] / d[i];
      final s = a * a + b * b;
      if (s > 9) {
        final t = 3 / math.sqrt(s);
        m[i] = t * a * d[i];
        m[i + 1] = t * b * d[i];
      }
    }
    path.moveTo(r[0].dx, r[0].dy);
    for (var i = 0; i < n - 1; i++) {
      final h = r[i + 1].dx - r[i].dx;
      path.cubicTo(
        r[i].dx + h / 3, r[i].dy + m[i] * h / 3,
        r[i + 1].dx - h / 3, r[i + 1].dy - m[i + 1] * h / 3,
        r[i + 1].dx, r[i + 1].dy,
      );
    }
  }
  return path;
}

/// Rolling mean over ±[half] neighbours, ignoring nulls (keeps nulls where
/// there was no reading, so gaps stay gaps).
List<double?> rollingMean(List<double?> v, int half) => [
      for (var i = 0; i < v.length; i++)
        v[i] == null
            ? null
            : () {
                var s = 0.0, n = 0;
                for (var j = math.max(0, i - half); j <= math.min(v.length - 1, i + half); j++) {
                  if (v[j] != null) {
                    s += v[j]!;
                    n++;
                  }
                }
                return s / n;
              }(),
    ];

void drawText(Canvas canvas, String s, Offset at, TextStyle style, {bool center = false, bool right = false}) {
  final tp = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();
  final dx = right ? at.dx - tp.width : (center ? at.dx - tp.width / 2 : at.dx);
  tp.paint(canvas, Offset(dx, at.dy));
}

/// A band's label row: its name on the left, its range or callout on the right.
void bandLabel(Canvas canvas, double width, double y, String name, String? note, SignalColors c, {Color? noteColor}) {
  drawText(canvas, name, Offset(0, y), SignalType.caption.copyWith(color: c.textSecondary));
  if (note != null) {
    drawText(canvas, note, Offset(width, y), SignalType.caption.copyWith(color: noteColor ?? c.textTertiary), right: true);
  }
}

/// Hour labels along the bottom: every hour for spans under 6 h, every 2 h
/// under 14 h, else every 3 h. Tiny ticks only, no grid.
void timeAxis(Canvas canvas, Size size, int from, int to, double Function(num) x, SignalColors c) {
  final span = (to - from) / 3600;
  final step = span < 6 ? 1 : (span < 14 ? 2 : 3);
  final start = DateTime.fromMillisecondsSinceEpoch(from * 1000);
  var h = DateTime(start.year, start.month, start.day, start.hour + 1);
  while (h.hour % step != 0) {
    h = h.add(const Duration(hours: 1));
  }
  final style = SignalType.axis.copyWith(color: c.textTertiary);
  final y = size.height - 14;
  canvas.drawLine(Offset(0, y - 5), Offset(size.width, y - 5), Paint()..color = c.hairline);
  for (; h.millisecondsSinceEpoch ~/ 1000 < to; h = h.add(Duration(hours: step))) {
    final hx = x(h.millisecondsSinceEpoch ~/ 1000);
    if (hx < 12 || hx > size.width - 12) continue;
    canvas.drawLine(Offset(hx, y - 5), Offset(hx, y - 2), Paint()..color = c.textTertiary);
    drawText(canvas, h.hour.toString().padLeft(2, '0'), Offset(hx, y), style, center: true);
  }
}

/// The scrub: a thin vertical line from [top] to [bottom].
void scrubLine(Canvas canvas, double x, double top, double bottom, SignalColors c) =>
    canvas.drawLine(Offset(x, top), Offset(x, bottom), Paint()
      ..color = c.text.withValues(alpha: 0.8)
      ..strokeWidth = 1);
