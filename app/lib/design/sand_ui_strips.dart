part of 'sand_ui.dart';

/// A bar against a target tick: the "did I reach it?" picture.
class BulletStrip extends StatelessWidget {
  const BulletStrip({super.key, required this.value, required this.color, this.target, this.max, this.gaps = const []});
  final double value;
  final double? target;
  final double? max;
  final Color color;

  /// Missing stretches in the span this bar counts (the day so far). Any
  /// gap makes the amount a floor: nothing measured is a dashed empty
  /// track; something measured gets a hatched stretch after it, the part
  /// not known. Never drawn as zero.
  final List<GapSpan> gaps;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _BulletPainter(
            value, target, max ?? math.max(value, (target ?? value) * 1.3), color, context.signal.textSecondary,
            gaps.isEmpty ? null : context.signal),
      );
}

class _BulletPainter extends CustomPainter {
  _BulletPainter(this.value, this.target, this.max, this.color, this.tick, this.gapInk);
  final double value;
  final double? target;
  final double max;
  final Color color;
  final Color tick;

  /// Set when the span has gaps.
  final SignalColors? gapInk;

  @override
  void paint(Canvas canvas, Size size) {
    final h = 6.0, y = (size.height - h) / 2;
    final r = Radius.circular(h / 2);
    final w = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0) * size.width;
    if (gapInk != null && w <= 0) {
      paintGapSlot(canvas, Rect.fromLTWH(0, y - 1, size.width, h + 2), gapInk!, radius: (h + 2) / 2);
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, y, size.width, h), r), Paint()..color = color.withValues(alpha: 0.14));
    }
    if (gapInk != null && w > 0 && w < size.width) {
      final end = math.min(size.width, math.max(w, h) + 22);
      paintGapBand(canvas, Rect.fromLTRB(math.max(w, h) - h, y - 2, end, y + h + 2), gapInk!, radius: (h + 4) / 2);
    }
    if (w > 0) canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, y, math.max(w, h), h), r), Paint()..color = color);
    if (target != null && max > 0) {
      final x = (target! / max).clamp(0.0, 1.0) * size.width;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 1, 0, 2, size.height), const Radius.circular(1)), Paint()..color = tick);
    }
  }

  @override
  bool shouldRepaint(_BulletPainter o) =>
      o.value != value || o.target != target || o.max != max || o.color != color || o.gapInk != gapInk;
}

/// A value on a small track with your normal as a band: where today sits.
class RangeStrip extends StatelessWidget {
  const RangeStrip({super.key, required this.value, required this.low, required this.high, required this.color, this.off = false});
  final double value;
  final double low;
  final double high;
  final Color color;

  /// Outside the normal: the dot is drawn in [color] at full strength.
  final bool off;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 64,
        height: 24,
        child: CustomPaint(painter: _RangePainter(value, low, high, color, context.signal.hairline)),
      );
}

class _RangePainter extends CustomPainter {
  _RangePainter(this.value, this.low, this.high, this.color, this.track);
  final double value, low, high;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final span = math.max(high - low, 1e-6);
    // The normal band takes the middle 40 % of the track.
    final lo = low - span * 0.75, hi = high + span * 0.75;
    double x(double v) => ((v - lo) / (hi - lo)).clamp(0.0, 1.0) * size.width;
    final cy = size.height / 2;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - 1, size.width, 2), const Radius.circular(1)), Paint()..color = track);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(x(low), cy - 5, x(high), cy + 5), const Radius.circular(5)), Paint()..color = color.withValues(alpha: 0.18));
    canvas.drawCircle(Offset(x(value), cy), 4.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RangePainter o) => o.value != value || o.low != low || o.high != high || o.color != color;
}

/// A chart's label row: the name on the left, one callout on the right.
class ChartLabel extends StatelessWidget {
  const ChartLabel(this.title, {super.key, this.callout, this.calloutColor, this.top = Gap.s48});
  final String title;
  final String? callout;
  final Color? calloutColor;
  final double top;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: Gap.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(title, style: SandType.headline.copyWith(color: c.text))),
          if (callout != null)
            Flexible(
              child: Text(callout!,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  style: SandType.subhead.copyWith(color: calloutColor ?? c.textSecondary)),
            ),
        ],
      ),
    );
  }
}
