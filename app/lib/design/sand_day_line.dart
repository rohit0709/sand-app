import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'charts.dart' show hhmm;
import 'sand_icons.dart';
import 'sand_motion.dart';
import 'sand_ui.dart';
import 'signal.dart';

/// One thing on the day's line: a session or nap, done or planned.
typedef DayMoment = ({DateTime start, DateTime end, String name, bool planned});

/// Your day as Reserve through the day (spec `docs/design/your-day-tide.md`,
/// "Your day"): the level from waking to now, the forecast dashed to bed,
/// sessions as capsules under it, the level where you woke and where you are.
class DayLine extends StatelessWidget {
  const DayLine({
    super.key,
    required this.wake,
    required this.bed,
    required this.now,
    required this.past,
    required this.ahead,
    this.moments = const [],
  });

  final DateTime wake, bed, now;

  /// Reserve from waking to now, and from now to bed.
  final List<(DateTime, double)> past, ahead;
  final List<DayMoment> moments;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Semantics(
      image: true,
      label: past.isEmpty ? null : 'Reserve from ${past.first.$2.round()} on waking to ${past.last.$2.round()} now',
      child: SandDrawIn(
        id: 'dayline-${wake.millisecondsSinceEpoch}',
        child: CustomPaint(
          size: const Size(double.infinity, 118),
          painter: _DayLinePainter(line: this, c: c, k: 1),
        ),
      ),
    );
  }
}

class _DayLinePainter extends CustomPainter {
  _DayLinePainter({required this.line, required this.c, required this.k});
  final DayLine line;
  final SignalColors c;
  final double k;

  TextPainter _text(String s, TextStyle st) => TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr)..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final l = line;
    if (l.past.isEmpty) return;
    const top = 22.0, chart = 64.0, base = top + chart + 6, capH = 6.0, capY = base - capH / 2;
    final span = l.bed.difference(l.wake).inSeconds.toDouble();
    double x(DateTime t) => (t.difference(l.wake).inSeconds / span).clamp(0.0, 1.0) * size.width;
    final all = [...l.past, ...l.ahead].map((p) => p.$2);
    final hi = all.reduce(math.max) + 4, lo = math.max(0.0, all.reduce(math.min) - 4);
    double y(double v) => top + (1 - (v - lo) / math.max(hi - lo, 1)) * chart;

    // The day's floor: a hairline from waking to bed, the two times under it.
    canvas.drawRect(Rect.fromLTWH(0, base - 0.25, size.width, 0.5), Paint()..color = c.hairline);
    final small = SandType.tabLabel.copyWith(color: c.textTertiary, fontWeight: FontWeight.w400);
    final woke = _text(hhmm(l.wake), small), bedT = _text(hhmm(l.bed), small);
    const labelY = base + capH / 2 + 6;
    woke.paint(canvas, Offset(0, labelY));
    bedT.paint(canvas, Offset(size.width - bedT.width, labelY));
    var lastLabelEnd = woke.width;
    final labelLimit = size.width - bedT.width - 6;

    // Sessions as faint bands behind the line and capsules on the floor.
    for (final m in l.moments) {
      final a = x(m.start), b = math.max(x(m.end), a + capH);
      canvas.drawRect(Rect.fromLTRB(a, top - 6, b, base), Paint()..color = c.load.withValues(alpha: m.planned ? 0.04 : 0.08));
      final cap = RRect.fromLTRBR(a, capY, b, capY + capH, const Radius.circular(capH / 2));
      if (m.planned) {
        canvas.drawRRect(cap.deflate(0.6), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = c.load.withValues(alpha: 0.7));
      } else {
        canvas.drawRRect(cap, Paint()..color = c.load);
      }
      final t = _text(m.name, small.copyWith(color: c.textSecondary));
      final lx = ((a + b) / 2 - t.width / 2).clamp(0.0, size.width - t.width);
      if (lx > lastLabelEnd + 6 && lx + t.width < labelLimit) {
        t.paint(canvas, Offset(lx, labelY));
        lastLabelEnd = lx + t.width;
      }
    }

    // The level so far, drawn in.
    final nowX = x(l.now) * k;
    final path = Path();
    for (final (i, p) in l.past.indexed) {
      final px = x(p.$1), py = y(p.$2);
      i == 0 ? path.moveTo(px, py) : path.lineTo(px, py);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, nowX + 1, size.height));
    final area = Path.from(path)
      ..lineTo(x(l.past.last.$1), base)
      ..lineTo(x(l.past.first.$1), base)
      ..close();
    canvas.drawPath(area, Paint()
      ..shader = ui.Gradient.linear(Offset(0, top), Offset(0, base), [
        c.reserveHigh.withValues(alpha: 0.22),
        c.reserveHigh.withValues(alpha: 0),
      ]));
    canvas.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = c.reserveHigh);
    canvas.restore();

    // The forecast, dashed.
    if (k >= 1 && l.ahead.length > 1) {
      final f = Path();
      for (final (i, p) in l.ahead.indexed) {
        i == 0 ? f.moveTo(x(p.$1), y(p.$2)) : f.lineTo(x(p.$1), y(p.$2));
      }
      final dash = Path();
      for (final m in f.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 7) {
          dash.addPath(m.extractPath(d, d + 3.5), Offset.zero);
        }
      }
      canvas.drawPath(dash, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..color = c.textTertiary);
    }

    // Woke, and now.
    final value = SandType.footnote.copyWith(color: c.textSecondary, fontFeatures: const [ui.FontFeature.tabularFigures()]);
    final w = l.past.first;
    final wt = _text('${w.$2.round()}', value);
    final wAt = Offset(0, y(w.$2) - 21);
    Rect? nowBox;
    if (k >= 1) {
      final n = l.past.last;
      final p = Offset(x(n.$1), y(n.$2));
      canvas.drawCircle(p, 8, Paint()..color = c.reserveHigh.withValues(alpha: 0.18));
      canvas.drawCircle(p, 4, Paint()..color = c.reserveHigh);
      final t = _text('${n.$2.round()}', value.copyWith(color: c.text, fontWeight: FontWeight.w500));
      final at = Offset((p.dx - t.width / 2).clamp(0.0, size.width - t.width), p.dy - 22);
      t.paint(canvas, at);
      nowBox = at & t.size;
      if (l.ahead.length > 1) {
        final b = l.ahead.last;
        final bt = _text('${b.$2.round()}', value.copyWith(color: c.textTertiary));
        final bAt = Offset(size.width - bt.width, y(b.$2) - 22);
        // Close to bedtime the two would run together: Now wins.
        if (!nowBox.overlaps((bAt & bt.size).inflate(12))) bt.paint(canvas, bAt);
      }
    }
    // Soon after waking the two numbers would touch: Now wins, and the
    // Woke up row below still gives the waking value.
    if (nowBox == null || !nowBox.overlaps((wAt & wt.size).inflate(12))) wt.paint(canvas, wAt);
  }

  @override
  bool shouldRepaint(_DayLinePainter o) => o.line != line || o.c != c || o.k != k;
}

/// A line of the day as a ledger: time, what it was, and what it did to
/// Reserve on the right. No tiles: the colour is in the number.
class LedgerRow extends StatelessWidget {
  const LedgerRow({
    super.key,
    required this.time,
    required this.title,
    this.detail,
    this.effect,
    this.effectColor,
    this.toCome = false,
    this.onTap,
  });
  final String time;
  final String title;
  final String? detail;
  final String? effect;
  final Color? effectColor;
  final bool toCome;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final ink = toCome ? c.textTertiary : c.text;
    const tab = [ui.FontFeature.tabularFigures()];
    return SandPress(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 52,
              child: Text(time, style: SandType.footnote.copyWith(color: toCome ? c.textTertiary : c.textSecondary, height: 22 / 13, fontFeatures: tab)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SandType.subhead.copyWith(color: ink, height: 22 / 15)),
                  if (detail != null)
                    Text(detail!, style: SandType.footnote.copyWith(color: toCome ? c.textTertiary : c.textSecondary)),
                ],
              ),
            ),
            if (effect != null)
              Padding(
                padding: const EdgeInsets.only(left: Gap.s12),
                child: Text(
                  effect!,
                  style: SandType.subhead.copyWith(color: toCome ? c.textTertiary : (effectColor ?? c.text), height: 22 / 15, fontFeatures: tab),
                ),
              ),
            if (onTap != null && !toCome)
              Padding(
                padding: const EdgeInsets.only(left: Gap.s8, top: 3),
                child: SandIcon(SandIcons.forward, size: 14, color: c.textTertiary),
              ),
          ],
        ),
      ),
    );
  }
}

/// Now in the ledger: the time, a hairline, and Reserve now.
class LedgerNow extends StatelessWidget {
  const LedgerNow({super.key, required this.time, required this.label, this.value});
  final String time;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    const tab = [ui.FontFeature.tabularFigures()];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.s8),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(time, style: SandType.footnote.copyWith(color: c.text, fontWeight: FontWeight.w500, fontFeatures: tab)),
          ),
          Text(label, style: SandType.footnote.copyWith(color: c.reserveHigh, fontWeight: FontWeight.w500)),
          const SizedBox(width: Gap.s8),
          Expanded(child: Container(height: 0.5, color: c.reserveHigh.withValues(alpha: 0.5))),
          if (value != null) ...[
            const SizedBox(width: Gap.s8),
            Text(value!, style: SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500, fontFeatures: tab)),
          ],
          // Lines up with the rows' chevrons.
          const SizedBox(width: Gap.s8 + 14),
        ],
      ),
    );
  }
}

/// Hairline between ledger rows, inset past the time.
class LedgerDivider extends StatelessWidget {
  const LedgerDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(left: 52), child: Container(height: 0.5, color: context.signal.hairline));
}
