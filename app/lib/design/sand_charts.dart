// SAND's chart kit (docs/design/system.md, "Charts"). Each chart answers one
// question and is drawn in the theme: soft area fills in the metric's hue,
// rounded marks, your normal as a quiet band, the latest point ringed, one
// annotation, and touch to read any value. Numbers stay honest: lines never
// overshoot the data (monotone cubic), totals start at zero.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show Stage, SleepStages, kZoneFloors, kZoneNames;

import 'chart_kit.dart';
import 'charts.dart' show hhmm;
import 'sand_gaps.dart';
import 'sand_ui.dart';
import 'signal.dart';

/// Stage colours: the sleep family, deeper is stronger; REM in its own
/// lilac so it stands apart; awake grey.
Color sandStageColor(SignalColors c, Stage s) => switch (s) {
      Stage.deep => c.sleep,
      Stage.light => Color.lerp(c.sleep, c.canvas, 0.45)!,
      Stage.rem => c.rem,
      Stage.wake => c.textTertiary,
    };

const _stageNames = {Stage.wake: 'Awake', Stage.rem: 'REM', Stage.light: 'Light', Stage.deep: 'Deep'};

String _hm(int seconds) {
  final m = (seconds / 60).round();
  return m >= 60 ? '${m ~/ 60} h ${m % 60} m' : '$m m';
}

/// A value under the finger, shown above the chart while scrubbing.
class _Readout extends StatelessWidget {
  const _Readout(this.text, {required this.hint});
  final String? text;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SizedBox(
      height: 20,
      child: Text(
        text ?? hint,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: SandType.footnote.copyWith(color: text == null ? c.textTertiary : c.text),
      ),
    );
  }
}

/// Wraps a painter with touch-to-read: drag across, see the value.
class _Scrub extends StatefulWidget {
  const _Scrub({required this.height, required this.paint, required this.read, required this.hint});
  final double height;
  final CustomPainter Function(double? x) paint;
  final String? Function(double x, double width) read;
  final String hint;

  @override
  State<_Scrub> createState() => _ScrubState();
}

class _ScrubState extends State<_Scrub> {
  double? _x;
  String? _text;
  int? _lastKey;

  void _at(double x, double w) {
    final t = widget.read(x.clamp(0, w), w);
    final key = t.hashCode;
    if (key != _lastKey) {
      _lastKey = key;
      Feel.choose();
    }
    setState(() {
      _x = x.clamp(0, w);
      _text = t;
    });
  }

  void _clear() => setState(() {
        _x = null;
        _text = null;
      });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Readout(_text, hint: widget.hint),
          const SizedBox(height: Gap.s8),
          LayoutBuilder(
            builder: (context, box) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) => _at(d.localPosition.dx, box.maxWidth),
              onHorizontalDragUpdate: (d) => _at(d.localPosition.dx, box.maxWidth),
              onHorizontalDragEnd: (_) => _clear(),
              onTapDown: (d) => _at(d.localPosition.dx, box.maxWidth),
              onTapUp: (_) => _clear(),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: Motion.still(context) ? 1 : 0, end: 1),
                duration: Motion.draw,
                curve: Motion.drawCurve,
                builder: (context, p, _) => Opacity(
                  opacity: p,
                  child: CustomPaint(size: Size(box.maxWidth, widget.height), painter: widget.paint(_x)),
                ),
              ),
            ),
          ),
        ],
      );
}

// ---------------------------------------------------------------------------
// Sleep stages.
// ---------------------------------------------------------------------------

/// The night's stages: one lane per stage, rounded blocks, soft joins.
class StageChart extends StatelessWidget {
  const StageChart({super.key, required this.stages, this.height = 176, this.gaps = const []});
  final SleepStages stages;
  final double height;

  /// Missing stretches of the night, hatched. A night cut short passes the
  /// gap from the last measured minute to the usual wake; the time axis
  /// reaches out to cover it.
  final List<GapSpan> gaps;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final s = stages;
    final (from, to) = _stageSpan(s, gaps);
    return _Scrub(
      height: height,
      hint: 'Touch the night to read it',
      paint: (x) => _StagePainter(s, c, x, gaps),
      read: (x, w) {
        const left = 52.0;
        if (x < left) return null;
        final t = from + ((x - left) / (w - left) * (to - from)).round();
        final gap = _gapAt(gaps, t);
        if (gap != null) return _gapReading(gap);
        final i = ((t - from) / s.epochSec).floor().clamp(0, s.epochs.length - 1);
        return '${hhmm(DateTime.fromMillisecondsSinceEpoch(t * 1000))}  ${_stageNames[s.epochs[i]]}';
      },
    );
  }
}

/// The night's time axis: the measured epochs, widened to any gap.
(int, int) _stageSpan(SleepStages s, List<GapSpan> gaps) {
  var from = s.start, to = s.start + s.epochs.length * s.epochSec;
  for (final g in gaps) {
    from = math.min(from, g.startSec);
    to = math.max(to, g.endSec);
  }
  return (from, to);
}

/// The gap under unix second [t], if any.
GapSpan? _gapAt(List<GapSpan> gaps, int t) {
  for (final g in gaps) {
    if (t >= g.startSec && t < g.endSec) return g;
  }
  return null;
}

/// What the scrub reads over a gap: "05:10–07:00  strap flat".
String _gapReading(GapSpan g) => '${hhmm(g.start)}–${hhmm(g.end)}  ${g.label ?? 'no data'}';

class _StagePainter extends CustomPainter {
  _StagePainter(this.s, this.c, this.scrub, this.gaps);
  final SleepStages s;
  final SignalColors c;
  final double? scrub;
  final List<GapSpan> gaps;

  static const _lanes = [Stage.wake, Stage.rem, Stage.light, Stage.deep];

  @override
  void paint(Canvas canvas, Size size) {
    const left = 52.0, axis = 22.0;
    final (from, to) = _stageSpan(s, gaps);
    final w = size.width - left, h = size.height - axis;
    final lane = h / _lanes.length;
    double x(num t) => left + (t - from) / math.max(1, to - from) * w;
    double y(Stage st) => _lanes.indexOf(st) * lane + lane / 2;
    final label = SandType.footnote.copyWith(color: c.textTertiary);
    for (final st in _lanes) {
      drawText(canvas, _stageNames[st]!, Offset(0, y(st) - 9), label);
      // A faint lane so empty stages still read as places.
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(left, y(st) - 1, w, 2), const Radius.circular(1)), Paint()..color = c.hairline);
    }
    for (final (a, b, label) in gapsWithin(gaps, from, to)) {
      paintGapBand(canvas, Rect.fromLTRB(x(a), 0, x(b), h), c, label: label, radius: 8);
    }
    final runs = displayRuns(s.runs);
    final join = Paint()
      ..color = c.hairlineStrong.withValues(alpha: 0.7)
      ..strokeWidth = 1.2;
    for (var i = 1; i < runs.length; i++) {
      final xx = x(runs[i].$1);
      canvas.drawLine(Offset(xx, y(runs[i - 1].$3)), Offset(xx, y(runs[i].$3)), join);
    }
    final bar = lane * 0.46;
    for (final (a, b, st) in runs) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTRB(x(a), y(st) - bar / 2, math.max(x(b), x(a) + 3), y(st) + bar / 2),
        const Radius.circular(5),
      );
      canvas.drawRRect(r, Paint()..color = sandStageColor(c, st));
    }
    // Time axis: start, every two hours, end.
    final style = SandType.footnote.copyWith(color: c.textTertiary);
    drawText(canvas, hhmm(DateTime.fromMillisecondsSinceEpoch(from * 1000)), Offset(left, h + 4), style);
    drawText(canvas, hhmm(DateTime.fromMillisecondsSinceEpoch(to * 1000)), Offset(size.width, h + 4), style, right: true);
    var t = DateTime.fromMillisecondsSinceEpoch(from * 1000);
    t = DateTime(t.year, t.month, t.day, t.hour + 1);
    for (; t.millisecondsSinceEpoch ~/ 1000 < to; t = t.add(const Duration(hours: 2))) {
      final xx = x(t.millisecondsSinceEpoch ~/ 1000);
      if (xx < left + 44 || xx > size.width - 44) continue;
      drawText(canvas, t.hour.toString().padLeft(2, '0'), Offset(xx, h + 4), style, center: true);
    }
    if (scrub != null && scrub! >= left) scrubLine(canvas, scrub!, 0, h, c);
  }

  @override
  bool shouldRepaint(_StagePainter o) => o.scrub != scrub || o.s != s || o.gaps != gaps;
}

/// Runs for drawing: stretches under five minutes fold into the stretch
/// before them, so the chart shows the night's shape rather than every
/// 30-second flicker. Totals elsewhere use the full epochs.
List<(int, int, Stage)> displayRuns(List<(int, int, Stage)> runs, {int minSeconds = 300}) {
  final out = <(int, int, Stage)>[];
  for (final r in runs) {
    // Wake-ups of a minute or more always stay visible.
    final short = r.$2 - r.$1 < (r.$3 == Stage.wake ? 60 : minSeconds);
    if (out.isNotEmpty && (short || out.last.$3 == r.$3)) {
      final l = out.removeLast();
      out.add((l.$1, r.$2, l.$3));
    } else {
      out.add(r);
    }
  }
  return out;
}

/// The night made of: one stacked bar, then each stage's time and share.
class StageShares extends StatelessWidget {
  const StageShares({super.key, required this.stages});
  final SleepStages stages;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final order = [Stage.deep, Stage.light, Stage.rem, Stage.wake];
    final total = math.max(1, stages.epochs.length * stages.epochSec);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Row(children: [
              for (final (i, st) in order.indexed) ...[
                if (i > 0) const SizedBox(width: 2),
                Expanded(flex: math.max(1, stages.seconds(st)), child: Container(color: sandStageColor(c, st))),
              ],
            ]),
          ),
        ),
        const SizedBox(height: Gap.s16),
        // Two by two in the bar's order. Each stage leads with its share in
        // its colour on the bar, so the number is the key; the shares sit in
        // a fixed slot so the names line up down each column.
        for (final (r, row) in [order.sublist(0, 2), order.sublist(2)].indexed) ...[
          if (r > 0) const SizedBox(height: Gap.s12),
          Row(children: [
            for (final st in row)
              Expanded(
                child: Row(children: [
                  SizedBox(
                    width: 64,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('${(stages.seconds(st) / total * 100).round()} %',
                          maxLines: 1, style: SandType.title.copyWith(color: sandStageColor(c, st))),
                    ),
                  ),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_stageNames[st]!,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: SandType.footnote.copyWith(color: c.text)),
                      Text(_hm(stages.seconds(st)),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: SandType.footnote.copyWith(color: c.textTertiary)),
                    ]),
                  ),
                ]),
              ),
          ]),
        ],
      ],
    );
  }
}

/// Each stage's share of sleep against the range typical for adults: a
/// track per stage with the typical range shaded and your share as a dot.
/// Ranges: Ohayon et al. 2004 (Sleep 27:1255, meta-analysis of 65 studies)
/// and the AASM manual, for adults 20–60: light (N1 + N2) 50–65 %, deep (N3)
/// 13–23 %, REM 20–25 %.
class StageRanges extends StatelessWidget {
  const StageRanges({super.key, required this.stages});
  final SleepStages stages;

  static const ranges = {Stage.deep: (0.13, 0.23), Stage.light: (0.50, 0.65), Stage.rem: (0.20, 0.25)};

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final st in [Stage.deep, Stage.rem, Stage.light]) ...[
          () {
            final share = stages.shareOfSleep(st);
            final (lo, hi) = ranges[st]!;
            final word = share < lo ? 'below the usual range' : (share > hi ? 'above the usual range' : 'in the usual range');
            return Padding(
              padding: const EdgeInsets.only(bottom: Gap.s16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: sandStageColor(c, st), shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_stageNames[st]!, style: SandType.subhead.copyWith(color: c.text))),
                  Text('${_hm(stages.seconds(st))}, ${(share * 100).round()} %',
                      style: SandType.subhead.copyWith(color: c.text)),
                ]),
                const SizedBox(height: Gap.s8),
                SizedBox(height: 14, child: CustomPaint(size: Size.infinite, painter: _RangePainterS(share, lo, hi, sandStageColor(c, st), c))),
                const SizedBox(height: Gap.s4),
                Text('$word of ${(lo * 100).round()}–${(hi * 100).round()} %',
                    style: SandType.footnote.copyWith(color: c.textTertiary)),
              ]),
            );
          }(),
        ],
      ],
    );
  }
}

class _RangePainterS extends CustomPainter {
  _RangePainterS(this.v, this.lo, this.hi, this.color, this.c);
  final double v, lo, hi;
  final Color color;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    // 0–80 % of sleep across the width, enough for every stage.
    double x(double f) => (f / 0.8).clamp(0.0, 1.0) * size.width;
    final mid = size.height / 2;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, mid - 3, size.width, 6), const Radius.circular(3)),
        Paint()..color = c.hairline);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x(lo), mid - 5, x(hi), mid + 5), const Radius.circular(5)),
        Paint()..color = c.text.withValues(alpha: 0.12));
    canvas.drawCircle(Offset(x(v), mid), 7, Paint()..color = c.surface);
    canvas.drawCircle(Offset(x(v), mid), 5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RangePainterS o) => o.v != v;
}

// ---------------------------------------------------------------------------
// A level through time.
// ---------------------------------------------------------------------------

/// A level through time (heart rate overnight, HRV over weeks): a smooth line
/// with a soft fill in its hue, your normal as a band, the lowest or latest
/// point marked, touch to read.
class AreaLine extends StatelessWidget {
  const AreaLine({
    super.key,
    required this.points,
    required this.color,
    this.normal,
    this.unit = '',
    this.decimals = 0,
    this.mark = AreaMark.lowest,
    this.height = 160,
    this.dateAxis = false,
    this.smoothing = 0,
    this.hint = 'Touch to read any moment',
    this.ticks = const [],
    this.gaps = const [],
  });

  /// Missing stretches, hatched. The line breaks at each and is never drawn
  /// across one; the axis widens to cover them.
  final List<GapSpan> gaps;

  /// Moments marked along the baseline (logged sets, laps).
  final List<int> ticks;

  /// (unix seconds, value or null for a gap), in time order.
  final List<(int, double?)> points;
  final Color color;
  final (double, double)? normal;
  final String unit;
  final int decimals;
  final AreaMark mark;
  final double height;

  /// Dates on the axis (trends) instead of clock times (one night or day).
  final bool dateAxis;

  /// Rolling mean over ± this many points before drawing.
  final int smoothing;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final smoothed = smoothing > 0
        ? [for (final (i, v) in rollingMean([for (final p in points) p.$2], smoothing).indexed) (points[i].$1, v)]
        : points;
    final pts = gaps.isEmpty ? smoothed : _breakAtGaps(smoothed, gaps);
    return _Scrub(
      height: height,
      hint: hint,
      paint: (x) => _AreaPainter(pts, color, normal, mark, c, x, dateAxis, decimals, unit, ticks, gaps),
      read: (x, w) {
        if (pts.isEmpty) return null;
        final (from, to) = _areaSpan(pts, gaps);
        final t = from + (x / w * (to - from)).round();
        final gap = _gapAt(gaps, t);
        if (gap != null) return dateAxis ? (gap.label ?? 'no data') : _gapReading(gap);
        (int, double?)? best;
        for (final p in pts) {
          if (p.$2 == null) continue;
          if (best == null || (p.$1 - t).abs() < (best.$1 - t).abs()) best = p;
        }
        if (best == null) return null;
        final when = DateTime.fromMillisecondsSinceEpoch(best.$1 * 1000);
        return '${dateAxis ? '${when.day}/${when.month}' : hhmm(when)}  ${best.$2!.toStringAsFixed(decimals)} $unit';
      },
    );
  }
}

enum AreaMark { lowest, highest, latest, none }

/// Points inside a gap become breaks, and a break is added at each gap's
/// edges so the line never runs across one.
List<(int, double?)> _breakAtGaps(List<(int, double?)> pts, List<GapSpan> gaps) {
  final out = <(int, double?)>[];
  for (final (i, p) in pts.indexed) {
    final inside = _gapAt(gaps, p.$1) != null;
    if (i > 0 && !inside) {
      final prev = pts[i - 1].$1;
      if (gaps.any((g) => g.startSec < p.$1 && g.endSec > prev && _gapAt(gaps, prev) == null)) out.add((prev, null));
    }
    out.add(inside ? (p.$1, null) : p);
  }
  return out;
}

/// The axis of a level through time: the points, widened to any gap.
(int, int) _areaSpan(List<(int, double?)> pts, List<GapSpan> gaps) {
  var from = pts.first.$1, to = pts.last.$1;
  for (final g in gaps) {
    from = math.min(from, g.startSec);
    to = math.max(to, g.endSec);
  }
  return (from, math.max(to, from + 1));
}

class _AreaPainter extends CustomPainter {
  _AreaPainter(this.pts, this.color, this.normal, this.mark, this.c, this.scrub, this.dateAxis, this.decimals, this.unit,
      this.ticks, this.gaps);
  final List<int> ticks;
  final List<GapSpan> gaps;
  final List<(int, double?)> pts;
  final Color color;
  final (double, double)? normal;
  final AreaMark mark;
  final SignalColors c;
  final double? scrub;
  final bool dateAxis;
  final int decimals;
  final String unit;

  @override
  void paint(Canvas canvas, Size size) {
    final vals = pts.map((p) => p.$2).whereType<double>().toList();
    if (vals.length < 2) return;
    const axis = 22.0, top = 18.0;
    final h = size.height - axis;
    var lo = vals.reduce(math.min), hi = vals.reduce(math.max);
    if (normal != null) {
      lo = math.min(lo, normal!.$1);
      hi = math.max(hi, normal!.$2);
    }
    final pad = math.max((hi - lo) * 0.15, 1e-6);
    // The lowest mark's label hangs under its dot: leave it room above the
    // baseline so it never gets pushed onto the line.
    final room = mark == AreaMark.lowest ? _markRoom : 0.0;
    final span = hi - lo + pad;
    final below = room > 0 ? math.max(pad, room * span / math.max(1, h - top - room)) : pad;
    lo -= below;
    hi += pad;
    final (from, to) = gaps.isEmpty ? (pts.first.$1, math.max(pts.last.$1, pts.first.$1 + 1)) : _areaSpan(pts, gaps);
    double x(num t) => (t - from) / (to - from) * size.width;
    double y(double v) => top + (1 - (v - lo) / (hi - lo)) * (h - top);

    if (normal != null) {
      canvas.drawRect(Rect.fromLTRB(0, y(normal!.$2), size.width, y(normal!.$1)), Paint()..color = color.withValues(alpha: 0.08));
    }
    for (final (a, b, label) in gapsWithin(gaps, from, to)) {
      paintGapBand(canvas, Rect.fromLTRB(x(a), top - 8, x(b), h), c, label: label);
    }
    final offs = [for (final p in pts) p.$2 == null ? null : Offset(x(p.$1), y(p.$2!))];
    final line = smoothPath(offs);
    // The soft fill: the line closed down to the baseline, fading out. With
    // gaps, each measured stretch is filled on its own.
    final fill = gaps.isEmpty ? Path.from(line) : Path();
    if (gaps.isEmpty) {
      final firstPt = offs.firstWhere((o) => o != null)!, lastPt = offs.lastWhere((o) => o != null)!;
      fill
        ..lineTo(lastPt.dx, h)
        ..lineTo(firstPt.dx, h)
        ..close();
    } else {
      var run = <Offset>[];
      void close() {
        if (run.length > 1) {
          final part = Path.from(smoothPath(run))
            ..lineTo(run.last.dx, h)
            ..lineTo(run.first.dx, h)
            ..close();
          fill.addPath(part, Offset.zero);
        }
        run = [];
      }

      for (final o in offs) {
        o == null ? close() : run.add(o);
      }
      close();
      // A lone point between gaps is a dot, not a speck.
      for (final (i, o) in offs.indexed) {
        if (o == null) continue;
        final alone = (i == 0 || offs[i - 1] == null) && (i == offs.length - 1 || offs[i + 1] == null);
        if (alone) canvas.drawCircle(o, 3, Paint()..color = color);
      }
    }
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(0, top, size.width, h - top)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawLine(Offset(0, h), Offset(size.width, h), Paint()..color = c.hairline);
    for (final tk in ticks) {
      if (tk < from || tk > to) continue;
      canvas.drawCircle(Offset(x(tk), h), 3.5, Paint()..color = c.text.withValues(alpha: 0.85));
    }

    // One mark: the lowest, highest or latest point.
    (int, double)? m;
    for (final p in pts) {
      if (p.$2 == null) continue;
      final v = p.$2!;
      m = switch (mark) {
        AreaMark.lowest => m == null || v < m.$2 ? (p.$1, v) : m,
        AreaMark.highest => m == null || v > m.$2 ? (p.$1, v) : m,
        AreaMark.latest => (p.$1, v),
        AreaMark.none => null,
      };
    }
    if (m != null) {
      final o = Offset(x(m.$1), y(m.$2));
      canvas.drawCircle(o, 6, Paint()..color = c.canvas);
      canvas.drawCircle(o, 4, Paint()..color = color);
      final word = switch (mark) {
        AreaMark.lowest => 'lowest ',
        AreaMark.highest => 'highest ',
        _ => '',
      };
      final text = '$word${m.$2.toStringAsFixed(decimals)}';
      final style = SandType.footnote.copyWith(color: c.text);
      final under = mark == AreaMark.lowest;
      // The label sits on a small canvas-coloured pill so the line never
      // runs through it.
      final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();
      final lx = (o.dx - tp.width / 2).clamp(0.0, size.width - tp.width);
      final ly = under ? math.min(o.dy + 10, h - tp.height - 2) : math.max(o.dy - tp.height - 10, 0.0);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(lx - 6, ly - 2, tp.width + 12, tp.height + 4), const Radius.circular(8)),
          Paint()..color = c.canvas.withValues(alpha: 0.9));
      tp.paint(canvas, Offset(lx, ly));
    }

    // Axis: start, middle, end.
    final style = SandType.footnote.copyWith(color: c.textTertiary);
    String at(int t) {
      final d = DateTime.fromMillisecondsSinceEpoch(t * 1000);
      return dateAxis ? '${d.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]}' : hhmm(d);
    }
    drawText(canvas, at(from), Offset(0, h + 4), style);
    drawText(canvas, at((from + to) ~/ 2), Offset(size.width / 2, h + 4), style, center: true);
    drawText(canvas, at(to), Offset(size.width, h + 4), style, right: true);
    if (scrub != null) scrubLine(canvas, scrub!, top - 8, h, c);
  }

  /// Height under the lowest point: gap, label pill, gap.
  static const _markRoom = 10 + 22 + 6.0;

  @override
  bool shouldRepaint(_AreaPainter o) => o.scrub != scrub || o.pts != pts || o.color != color || o.gaps != gaps;
}

// ---------------------------------------------------------------------------
// Amounts per day against a target.
// ---------------------------------------------------------------------------

/// One column per day from zero, the latest in full colour, a dashed target
/// line with its label, touch to read.
class DayColumns extends StatelessWidget {
  const DayColumns({
    super.key,
    required this.days,
    required this.color,
    this.target,
    this.targetLabel,
    this.format,
    this.height = 150,
    this.gaps = const [],
  });

  /// Missing stretches. A day with no value that a gap touches is a dashed
  /// empty slot; a day with a value that a gap touches is partly measured,
  /// and gets a hatched cap for the part not known.
  final List<GapSpan> gaps;

  /// (day, value or null), oldest first.
  final List<(DateTime, double?)> days;
  final Color color;
  final double? target;
  final String? targetLabel;
  final String Function(double)? format;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    String f(double v) => format?.call(v) ?? v.toStringAsFixed(0);
    return _Scrub(
      height: height,
      hint: target == null ? 'Touch a day' : 'Touch a day. Dashed: ${targetLabel ?? 'target'}',
      paint: (x) => _ColumnsPainter(days, color, target, c, x, f, gaps),
      read: (x, w) {
        if (days.isEmpty) return null;
        final i = (x / w * days.length).floor().clamp(0, days.length - 1);
        final (d, v) = days[i];
        const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final gap = _dayGap(gaps, d);
        if (gap != null) {
          final why = gap.label == null ? '' : ': ${gap.label}';
          return '${wd[d.weekday - 1]} ${d.day}  ${v == null ? 'not measured$why' : '${f(v)}, part not measured$why'}';
        }
        return '${wd[d.weekday - 1]} ${d.day}  ${v == null ? 'no data' : f(v)}';
      },
    );
  }
}

/// The first gap that touches calendar day [d].
GapSpan? _dayGap(List<GapSpan> gaps, DateTime d) {
  final from = DateTime(d.year, d.month, d.day), to = DateTime(d.year, d.month, d.day + 1);
  for (final g in gaps) {
    if (g.overlaps(from, to)) return g;
  }
  return null;
}

class _ColumnsPainter extends CustomPainter {
  _ColumnsPainter(this.days, this.color, this.target, this.c, this.scrub, this.f, this.gaps);
  final List<GapSpan> gaps;
  final List<(DateTime, double?)> days;
  final Color color;
  final double? target;
  final SignalColors c;
  final double? scrub;
  final String Function(double) f;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    const axis = 22.0, top = 20.0;
    final h = size.height - axis;
    final vals = days.map((d) => d.$2).whereType<double>();
    final max = [...vals, target ?? 0].fold<double>(0, math.max) * 1.12;
    if (max <= 0) return;
    double y(double v) => h - v / max * (h - top);
    final slot = size.width / days.length, w = math.min(28.0, slot * 0.6);
    final sel = scrub == null ? null : (scrub! / size.width * days.length).floor().clamp(0, days.length - 1);
    for (final (i, (d, v)) in days.indexed) {
      final x0 = slot * i + (slot - w) / 2;
      final gap = gaps.isEmpty ? null : _dayGap(gaps, d);
      if (v == null && gap != null) {
        // Not measured: a dashed place for the column, as tall as the
        // target or half the chart.
        final sy = target == null ? h - (h - top) * 0.5 : y(target!);
        paintGapSlot(canvas, Rect.fromLTRB(x0, sy, x0 + w, h), c, radius: 8);
      } else if (v == null) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x0, h - 3, w, 3), const Radius.circular(1.5)),
            Paint()..color = c.hairline);
      } else {
        final last = i == days.length - 1;
        final strong = sel == null ? last : sel == i;
        // Partly measured: a hatched cap above, the part not known. Drawn
        // first so the column's rounded top sits over its lower edge.
        if (gap != null) paintGapBand(canvas, Rect.fromLTRB(x0, math.max(0, y(v) - 16), x0 + w, y(v) + 8), c, radius: 8);
        final r = RRect.fromRectAndCorners(Rect.fromLTRB(x0, y(v), x0 + w, h),
            topLeft: const Radius.circular(8), topRight: const Radius.circular(8));
        canvas.drawRRect(r, Paint()..color = color.withValues(alpha: strong ? 1 : 0.38));
        if (strong) {
          drawText(canvas, f(v), Offset(x0 + w / 2, y(v) - (gap == null ? 18 : 34)), SandType.footnote.copyWith(color: c.text),
              center: true);
        }
      }
      const wd = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      drawText(canvas, wd[d.weekday - 1], Offset(x0 + w / 2, h + 4),
          SandType.footnote.copyWith(color: i == days.length - 1 && !(v == null && gap != null) ? c.text : c.textTertiary),
          center: true);
    }
    canvas.drawLine(Offset(0, h), Offset(size.width, h), Paint()..color = c.hairline);
    if (target != null) {
      final ty = y(target!);
      final p = Paint()
        ..color = c.textSecondary
        ..strokeWidth = 1.2;
      for (var x = 0.0; x < size.width; x += 7) {
        canvas.drawLine(Offset(x, ty), Offset(math.min(x + 3.5, size.width), ty), p);
      }
    }
  }

  @override
  bool shouldRepaint(_ColumnsPainter o) => o.scrub != scrub || o.days != days || o.gaps != gaps;
}

// ---------------------------------------------------------------------------
// Small pictures for rows.
// ---------------------------------------------------------------------------

/// A row-sized trend: recent values as a soft line, your normal as a band,
/// the latest ringed.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, required this.color, this.normal, this.width = 72, this.height = 28});
  final List<double?> values;
  final Color color;
  final (double, double)? normal;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(width, height), painter: _SparkPainter(values, color, normal, context.signal));
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.v, this.color, this.normal, this.c);
  final List<double?> v;
  final Color color;
  final (double, double)? normal;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final vals = v.whereType<double>().toList();
    if (vals.length < 2) return;
    var lo = vals.reduce(math.min), hi = vals.reduce(math.max);
    if (normal != null) {
      lo = math.min(lo, normal!.$1);
      hi = math.max(hi, normal!.$2);
    }
    final pad = math.max((hi - lo) * 0.2, 1e-6);
    lo -= pad;
    hi += pad;
    double x(int i) => 4 + i / math.max(1, v.length - 1) * (size.width - 8);
    double y(double val) => 4 + (1 - (val - lo) / (hi - lo)) * (size.height - 8);
    if (normal != null) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(0, y(normal!.$2), size.width, y(normal!.$1)), const Radius.circular(3)),
          Paint()..color = color.withValues(alpha: 0.12));
    }
    final path = smoothPath([for (final (i, val) in v.indexed) val == null ? null : Offset(x(i), y(val))]);
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round);
    final li = v.lastIndexWhere((e) => e != null);
    final o = Offset(x(li), y(v[li]!));
    canvas.drawCircle(o, 4, Paint()..color = c.surface);
    canvas.drawCircle(o, 2.8, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter o) => o.v != v || o.color != color;
}

// ---------------------------------------------------------------------------
// When things happened.
// ---------------------------------------------------------------------------

/// Stretches on one time axis, e.g. the day's activities: a rounded block
/// for each, solid for training, faded for the rest.
class TimeStrip extends StatelessWidget {
  const TimeStrip(
      {super.key, required this.from, required this.to, required this.segments, this.height = 44, this.gaps = const []});
  final int from;
  final int to;

  /// (start, end, colour) in unix seconds.
  final List<(int, int, Color)> segments;
  final double height;

  /// Missing stretches, hatched with their cause where it fits.
  final List<GapSpan> gaps;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(double.infinity, height), painter: _StripPainter(from, to, segments, context.signal, gaps));
}

class _StripPainter extends CustomPainter {
  _StripPainter(this.from, this.to, this.segments, this.c, this.gaps);
  final int from, to;
  final List<(int, int, Color)> segments;
  final SignalColors c;
  final List<GapSpan> gaps;

  @override
  void paint(Canvas canvas, Size size) {
    const axis = 22.0;
    final h = size.height - axis;
    double x(num t) => (t - from) / math.max(1, to - from) * size.width;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, h), const Radius.circular(8)),
        Paint()..color = c.surface);
    for (final (a, b, label) in gapsWithin(gaps, from, to)) {
      paintGapBand(canvas, Rect.fromLTRB(x(a), 3, x(b), h - 3), c, label: label);
    }
    for (final (a, b, col) in segments) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(x(a), 3, math.max(x(b), x(a) + 4), h - 3), const Radius.circular(6)),
          Paint()..color = col);
    }
    final style = SandType.footnote.copyWith(color: c.textTertiary);
    drawText(canvas, hhmm(DateTime.fromMillisecondsSinceEpoch(from * 1000)), Offset(0, h + 4), style);
    drawText(canvas, hhmm(DateTime.fromMillisecondsSinceEpoch(((from + to) ~/ 2) * 1000)), Offset(size.width / 2, h + 4),
        style, center: true);
    drawText(canvas, hhmm(DateTime.fromMillisecondsSinceEpoch(to * 1000)), Offset(size.width, h + 4), style, right: true);
  }

  @override
  bool shouldRepaint(_StripPainter o) => o.segments != segments || o.to != to || o.gaps != gaps;
}

/// Minutes in each zone, hardest at the top, each bar with its range.
class ZoneMinutes extends StatelessWidget {
  const ZoneMinutes({super.key, required this.minutes, required this.rest, required this.max});
  final List<int> minutes;
  final double rest;
  final double max;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final top = math.max(1, minutes.reduce(math.max));
    String range(int i) {
      final lo = rest + kZoneFloors[i] * (max - rest);
      final hi = i == 4 ? max : rest + kZoneFloors[i + 1] * (max - rest);
      return '${lo.round()}–${hi.round()}';
    }

    return Column(children: [
      for (var i = 4; i >= 0; i--)
        Padding(
          padding: const EdgeInsets.only(bottom: Gap.s12),
          child: Row(children: [
            SizedBox(
              width: 92,
              child: Text(kZoneNames[i], style: SandType.footnote.copyWith(color: c.textSecondary)),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => Stack(children: [
                  Container(height: 14, decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(7))),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: minutes[i] / top),
                    duration: Motion.still(context) ? Duration.zero : Motion.draw,
                    curve: Motion.drawCurve,
                    builder: (context, f, _) => Container(
                      height: 14,
                      width: math.max(minutes[i] == 0 ? 0 : 6, box.maxWidth * f),
                      decoration: BoxDecoration(
                        color: c.strain.withValues(alpha: 0.35 + 0.65 * i / 4),
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            SizedBox(
              width: 76,
              child: Text('${minutes[i]} min',
                  textAlign: TextAlign.end, style: SandType.subhead.copyWith(color: minutes[i] == 0 ? c.textTertiary : c.text)),
            ),
          ]),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: Text('Zones from your resting ${rest.round()} and max ${max.round()} bpm, e.g. Near max ${range(4)}',
            style: SandType.footnote.copyWith(color: c.textTertiary)),
      ),
    ]);
  }
}
