// Dashboard cards (docs/design/dashboard-cards.md): every tab is a grid of
// these, and every card opens its own Reading. A card answers one question
// at a glance: the number, where it sits against your normal, and one
// picture in the metric's hue. Nothing on a card is a list.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'chart_kit.dart';
import 'sand_gaps.dart';
import 'sand_icons.dart';
import 'sand_motion.dart';
import 'sand_motion_nav.dart';
import 'sand_ui.dart';
import 'signal.dart';

// ---------------------------------------------------------------------------
// Status against your normal.
// ---------------------------------------------------------------------------

/// Where a value sits against your normal, in one or two words.
enum DashLevel { usual, littleAbove, littleBelow, above, below, learning, none }

/// Which way is better for a metric, so "above usual" can read as good or
/// not: HRV and refill up, resting heart rate down, breathing neither.
enum DashBetter { up, down, neither }

class DashStatus {
  const DashStatus(this.level, this.word, {this.better = DashBetter.neither});
  final DashLevel level;
  final String word;
  final DashBetter better;

  bool get off => level == DashLevel.above || level == DashLevel.below;

  /// Off in the better direction (null when neither way is better).
  bool? get good => !off || better == DashBetter.neither
      ? null
      : (level == DashLevel.above) == (better == DashBetter.up);

  /// The status word's colour: better than usual in sage, worse in ember,
  /// either way when neither is better in plain text; quiet when usual.
  Color colorIn(SignalColors c) => !off ? c.textSecondary : (good == null ? c.text : (good! ? c.positive : c.load));

  /// [normal] is the band from `normalOf`; [have] counts the nights or days
  /// with a value, [need] the count the normal needs.
  /// [step] is the precision the value is shown at: a difference smaller
  /// than half of it is invisible, so it counts as usual.
  factory DashStatus.of(double? value, (double, double)? normal,
      {int have = 0, int need = 7, DashBetter better = DashBetter.neither, double step = 0}) {
    if (value == null) return const DashStatus(DashLevel.none, 'Not measured');
    if (normal == null) return DashStatus(DashLevel.learning, 'Learning, ${math.min(have, need)} of $need');
    if (value >= normal.$1 - step / 2 && value <= normal.$2 + step / 2) return const DashStatus(DashLevel.usual, 'Usual');
    // Just outside the band is ordinary night-to-night noise; only beyond
    // one band width more counts as off (and gets colour).
    final w = normal.$2 - normal.$1;
    if (value > normal.$2 + w) return DashStatus(DashLevel.above, '↑ Above usual', better: better);
    if (value < normal.$1 - w) return DashStatus(DashLevel.below, '↓ Below usual', better: better);
    if (value > normal.$2) return const DashStatus(DashLevel.littleAbove, 'A little high');
    if (value < normal.$1) return const DashStatus(DashLevel.littleBelow, 'A little low');
    return const DashStatus(DashLevel.usual, 'Usual');
  }
}

// ---------------------------------------------------------------------------
// The card.
// ---------------------------------------------------------------------------

/// One metric: its name with a hue dot, the value, a picture, and a status
/// line. Half the width in a [DashGrid]; [wide] spans both columns and gives
/// the picture more room.
class DashCard extends StatelessWidget {
  const DashCard({
    super.key,
    required this.title,
    required this.color,
    required this.value,
    this.unit,
    this.status,
    this.note,
    this.picture,
    this.aside,
    this.onTap,
    this.wide = false,
    this.shared,
    this.pictureHeight,
    this.learning,
    this.learningUnit = 'nights',
  });

  /// Still learning: (have, need). The number becomes "2 of 7 nights", the
  /// picture becomes progress ticks, and the status line says so.
  final (int, int)? learning;
  final String learningUnit;

  final String title;

  /// The metric's hue: the dot and the picture.
  final Color color;

  /// The number, already formatted ("74", "7 h 42 m", "22:40"); "—" when
  /// there is none.
  final String value;

  /// Small, after the number ("ms", "bpm").
  final String? unit;

  /// Against your normal. Shown before [note].
  final DashStatus? status;

  /// One short line of context ("+6 ms on your normal", "96 % efficient").
  final String? note;
  final Widget? picture;

  /// Wide cards only: up to three facts on the right of the number.
  final List<(String, String)>? aside;
  final VoidCallback? onTap;
  final bool wide;

  /// Defaults to 52 (half) or 88 (wide); 0 means the picture's own height.
  final double? pictureHeight;

  /// A [SandShared] tag for the number, when its Reading's hero reads the same.
  final Object? shared;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final learn = learning;
    final value = learn == null ? this.value : '${math.min(learn.$1, learn.$2)} of ${learn.$2}';
    final unit = learn == null ? this.unit : learningUnit;
    final picture = learn == null ? this.picture : TicksPicture(have: learn.$1, need: learn.$2, color: color);
    final st = learn == null ? status : null;
    final note = learn == null ? this.note : (this.note ?? 'Learning your normal');
    final fitted = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SandDigits(
        value,
        maxLines: 1,
        unit: unit != null && value != '—' ? ' $unit' : null,
        unitStyle: SandType.subhead.copyWith(color: c.textSecondary),
        style: (wide ? SandType.largeTitle : SandType.title.copyWith(fontSize: 28, height: 34 / 28)).copyWith(color: c.text),
      ),
    );
    final number = shared == null ? fitted : SandShared(tag: shared!, child: fitted);
    final statusLine = st == null && note == null
        ? null
        : Text.rich(
            TextSpan(children: [
              if (st != null)
                TextSpan(
                  text: st.word,
                  style: TextStyle(color: st.colorIn(c), fontWeight: st.off ? FontWeight.w500 : null),
                ),
              if (st != null && note != null) const TextSpan(text: '  ·  '),
              if (note != null) TextSpan(text: note),
            ]),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: SandType.footnote.copyWith(color: c.textTertiary),
          );

    return Semantics(
      button: onTap != null,
      label: '$title, $value${unit == null ? '' : ' $unit'}${st == null ? '' : ', ${st.word}'}',
      excludeSemantics: true,
      child: SandCard(
        onTap: onTap,
        padding: Gap.s16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: Gap.s8),
                Expanded(
                  child: Text(title,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: SandType.footnote.copyWith(color: c.textSecondary)),
                ),
                if (onTap != null) SandIcon(SandIcons.forward, size: 16, color: c.textTertiary),
              ],
            ),
            const SizedBox(height: Gap.s8),
            if (wide && aside != null && aside!.isNotEmpty)
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: number),
                  for (final (label, v) in aside!.take(3)) ...[
                    const SizedBox(width: Gap.s16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(v, style: SandType.subhead.copyWith(color: c.text)),
                        Text(label, style: SandType.footnote.copyWith(color: c.textTertiary)),
                      ],
                    ),
                  ],
                ],
              )
            else
              number,
            if (picture != null) ...[
              const SizedBox(height: Gap.s12),
              // A height of 0 lets a picture with its own layout (labels
              // under a bar) take its natural height.
              if (learn == null && pictureHeight == 0)
                SandDrawIn(id: 'dash $title', child: picture)
              else
                SizedBox(height: learn != null ? 20 : pictureHeight ?? (wide ? 88 : 52), child: SandDrawIn(id: 'dash $title', child: picture)),
            ],
            if (statusLine != null) ...[
              const SizedBox(height: Gap.s12),
              statusLine,
            ],
          ],
        ),
      ),
    );
  }
}

/// Marks a card that spans both columns of a [DashGrid].
class DashWide extends StatelessWidget {
  const DashWide(this.child, {super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Cards in two columns with rows of equal height; a [DashWide] child takes a
/// row of its own, and so does a half card left alone at the end of a run.
class DashGrid extends StatelessWidget {
  const DashGrid(this.children, {super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    final pending = <Widget>[];
    void flush() {
      if (pending.isEmpty) return;
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: pending[0]),
            const SizedBox(width: Gap.s12),
            Expanded(child: pending.length > 1 ? pending[1] : const SizedBox.shrink()),
          ],
        ),
      ));
      pending.clear();
    }

    for (final w in children) {
      if (w is DashWide) {
        if (pending.length == 1) rows.add(pending.removeLast());
        flush();
        rows.add(w);
      } else {
        pending.add(w);
        if (pending.length == 2) flush();
      }
    }
    if (pending.length == 1) rows.add(pending.removeLast());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, r) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: Gap.s12),
          SandEntrance(order: i, child: r),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pictures. Each fills the space the card gives it.
// ---------------------------------------------------------------------------

/// Recent nights or days: a soft area under a smooth line, your normal as a
/// quiet band, the latest point lit. Before there are two values it shows
/// how many of the [need] values it has, as ticks.
class TrendPicture extends StatelessWidget {
  const TrendPicture({
    super.key,
    required this.values,
    required this.color,
    this.normal,
    this.need = 7,
    this.gaps = const [],
    this.dates,
  });
  final List<double?> values;
  final Color color;
  final (double, double)? normal;
  final int need;

  /// Missing days, hatched between the values either side. The line breaks
  /// at each and never runs across one; a value alone between gaps is a
  /// dot. A day a gap only partly covers keeps its value. Needs [dates] to
  /// place them; without, gaps are not drawn.
  final List<GapSpan> gaps;

  /// The day each value belongs to, same length as [values].
  final List<DateTime>? dates;

  @override
  Widget build(BuildContext context) {
    // Start at the first value, so a short history fills the width.
    final first = values.indexWhere((v) => v != null);
    final shown = first <= 0 ? values : values.sublist(first);
    final days = dates == null || dates!.length != values.length || gaps.isEmpty
        ? null
        : (first <= 0 ? dates! : dates!.sublist(first));
    return CustomPaint(
      size: Size.infinite,
      painter: _TrendPainter(shown, color, normal, need, context.signal, days == null ? const [] : gaps, days),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.v, this.color, this.normal, this.need, this.c, this.gaps, this.days);
  final List<GapSpan> gaps;
  final List<DateTime>? days;
  final List<double?> v;
  final Color color;
  final (double, double)? normal;
  final int need;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final vals = v.whereType<double>().toList();
    if (vals.length < 2) {
      _ticks(canvas, size, vals.length);
      return;
    }
    var lo = vals.reduce(math.min), hi = vals.reduce(math.max);
    if (normal != null) {
      lo = math.min(lo, normal!.$1);
      hi = math.max(hi, normal!.$2);
    }
    final pad = math.max((hi - lo) * 0.18, 1e-6);
    lo -= pad;
    hi += pad;
    const r = 6.0; // room for the lit point
    double x(int i) => r + i / math.max(1, v.length - 1) * (size.width - 2 * r);
    double y(double val) => r + (1 - (val - lo) / (hi - lo)) * (size.height - 2 * r);

    if (normal != null) {
      final band = Rect.fromLTRB(0, y(normal!.$2), size.width, y(normal!.$1));
      canvas.drawRRect(RRect.fromRectAndRadius(band, const Radius.circular(4)), Paint()..color = c.text.withValues(alpha: 0.06));
    }

    if (days != null) return _paintWithGaps(canvas, size, x, y, r);
    final pts = [for (final (i, val) in v.indexed) val == null ? null : Offset(x(i), y(val))];
    final line = smoothPath(pts);
    // Area: the line closed down to the bottom, faded in the hue.
    final first = pts.firstWhere((p) => p != null)!, last = pts.lastWhere((p) => p != null)!;
    final area = Path.from(smoothPath(pts.whereType<Offset>().toList()))
      ..lineTo(last.dx, size.height)
      ..lineTo(first.dx, size.height)
      ..close();
    _paintLine(canvas, size, line, area, last, r);
  }

  /// With gaps: a day without a value that a gap touches is hatched across
  /// its step, a gap between two values' days is hatched between them, and
  /// each measured run gets its own line and area.
  void _paintWithGaps(Canvas canvas, Size size, double Function(int) x, double Function(double) y, double r) {
    final d = days!;
    final step = v.length > 1 ? x(1) - x(0) : size.width;
    bool missing(int i) => v[i] == null && gaps.any((g) => g.overlaps(d[i], d[i].add(const Duration(days: 1))));
    // A break also falls between two values with a gap between their days.
    bool between(int i) => i > 0 && gaps.any((g) => g.overlaps(d[i - 1].add(const Duration(days: 1)), d[i]));
    final runs = <List<Offset>>[];
    var run = <Offset>[];
    for (var i = 0; i < v.length; i++) {
      final cut = missing(i) || between(i);
      if (cut || v[i] == null) {
        if (run.isNotEmpty) runs.add(run);
        run = [];
      }
      if (missing(i)) {
        String? label;
        for (final g in gaps) {
          if (g.overlaps(d[i], d[i].add(const Duration(days: 1)))) label ??= g.label;
        }
        paintGapBand(canvas, Rect.fromLTRB(x(i) - step / 2, 0, x(i) + step / 2, size.height), c, label: label, radius: 4);
      } else if (between(i)) {
        String? label;
        for (final g in gaps) {
          if (g.overlaps(d[i - 1].add(const Duration(days: 1)), d[i])) label ??= g.label;
        }
        paintGapBand(canvas, Rect.fromLTRB(x(i - 1) + r, 0, x(i) - r, size.height), c, label: label, radius: 4);
      }
      if (v[i] != null) run.add(Offset(x(i), y(v[i]!)));
    }
    if (run.isNotEmpty) runs.add(run);
    if (runs.isEmpty) return;
    final line = Path(), area = Path();
    for (final p in runs) {
      if (p.length == 1) {
        canvas.drawCircle(p.first, 3, Paint()..color = color);
        continue;
      }
      line.addPath(smoothPath(p), Offset.zero);
      area.addPath(
          Path.from(smoothPath(p))
            ..lineTo(p.last.dx, size.height)
            ..lineTo(p.first.dx, size.height)
            ..close(),
          Offset.zero);
    }
    _paintLine(canvas, size, line, area, runs.last.last, r);
  }

  void _paintLine(Canvas canvas, Size size, Path line, Path area, Offset last, double r) {
    canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.26), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size));
    canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    canvas.drawCircle(last, r, Paint()..color = color.withValues(alpha: 0.22));
    canvas.drawCircle(last, 3.5, Paint()..color = color);
  }

  /// Learning: [need] short bars, the ones you have filled.
  void _ticks(Canvas canvas, Size size, int have) {
    const gap = 4.0, h = 6.0;
    final w = (size.width - gap * (need - 1)) / need;
    final top = size.height - h;
    for (var i = 0; i < need; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(i * (w + gap), top, w, h), const Radius.circular(3)),
        Paint()..color = i < have ? color.withValues(alpha: 0.85) : c.hairlineStrong,
      );
    }
  }

  @override
  bool shouldRepaint(_TrendPainter o) =>
      o.v != v || o.color != color || o.normal != normal || o.gaps != gaps || o.days != days;
}

/// Progress while SAND learns your normal: [need] short bars, the ones you
/// have filled in the hue.
class TicksPicture extends StatelessWidget {
  const TicksPicture({super.key, required this.have, required this.need, required this.color});
  final int have;
  final int need;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    // Past 14 steps, ticks get too thin to read: one progress bar instead.
    if (need > 14) {
      final f = (have / need).clamp(0.0, 1.0);
      return Align(
        alignment: Alignment.bottomCenter,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 6,
            width: double.infinity,
            child: Row(children: [
              Expanded(flex: math.max(1, (f * 1000).round()), child: Container(color: color.withValues(alpha: 0.85))),
              if (f < 1) Expanded(flex: math.max(1, ((1 - f) * 1000).round()), child: Container(color: c.hairlineStrong)),
            ]),
          ),
        ),
      );
    }
    return Align(
      alignment: Alignment.bottomCenter,
      child: Row(children: [
        for (var i = 0; i < need; i++) ...[
          if (i > 0) const SizedBox(width: Gap.s4),
          Expanded(
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: i < have ? color.withValues(alpha: 0.85) : c.hairlineStrong,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Several nights from falling asleep to waking on one clock, newest at the
/// bottom in full colour: how regular your sleep is, at a glance.
class WindowsPicture extends StatelessWidget {
  const WindowsPicture({super.key, required this.windows, required this.color, this.gaps = const []});

  /// (onset, wake) in unix seconds, oldest first.
  final List<(int, int)> windows;
  final Color color;

  /// Missing nights, one span each: a dashed row in its place, over the
  /// usual window, with the cause beside it when there is room. Rows never
  /// shift up to close the gap.
  final List<GapSpan> gaps;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _WindowsPainter(windows, color, context.signal, gaps));
}

class _WindowsPainter extends CustomPainter {
  _WindowsPainter(this.w, this.color, this.c, this.gaps);
  final List<GapSpan> gaps;
  final List<(int, int)> w;
  final Color color;
  final SignalColors c;

  /// Minutes after local noon, so a night does not wrap at midnight.
  static int _m(int epoch) {
    final t = DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
    final m = t.hour * 60 + t.minute - 12 * 60;
    return m < 0 ? m + 1440 : m;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (w.isEmpty) return;
    if (gaps.isNotEmpty) return _paintWithGaps(canvas, size);
    final spans = [for (final (a, b) in w) (_m(a), math.max(_m(b), _m(a) + 1))];
    final lo = spans.map((s) => s.$1).reduce(math.min) - 20;
    final hi = spans.map((s) => s.$2).reduce(math.max) + 20;
    double x(int m) => (m - lo) / (hi - lo) * size.width;
    final n = spans.length;
    final gap = n > 5 ? 3.0 : 4.0;
    final bar = math.min(6.0, (size.height - gap * (n - 1)) / n);
    final top = size.height - (bar * n + gap * (n - 1));
    for (final (i, (a, b)) in spans.indexed) {
      final latest = i == n - 1;
      final y = top + i * (bar + gap);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(x(a), y, x(b), y + bar), Radius.circular(bar / 2)),
        Paint()..color = latest ? color : color.withValues(alpha: 0.38),
      );
    }
  }

  /// Measured nights and missing ones in time order. A missing night sits
  /// over the middle of the measured windows (onset and wake medians).
  void _paintWithGaps(Canvas canvas, Size size) {
    final spans = [for (final (a, b) in w) (_m(a), math.max(_m(b), _m(a) + 1))];
    int median(List<int> xs) => (xs.toList()..sort())[xs.length ~/ 2];
    final usual = (median([for (final s in spans) s.$1]), median([for (final s in spans) s.$2]));
    final rows = <(int, (int, int), String?)>[
      for (final (i, (a, _)) in w.indexed) (a, spans[i], null),
      for (final g in gaps) (g.startSec, usual, g.label ?? ''),
    ]..sort((p, q) => p.$1.compareTo(q.$1));
    final lo = spans.map((s) => s.$1).reduce(math.min) - 20;
    final hi = spans.map((s) => s.$2).reduce(math.max) + 20;
    // The causes sit in a left margin kept for them, so they always fit.
    final style = gapLabelStyle(c).copyWith(fontSize: 10, height: 1);
    TextPainter word(String s) => TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();
    final margin = [for (final g in gaps) if ((g.label ?? '').isNotEmpty) word(g.label!).width + 6]
        .fold<double>(0, math.max)
        .clamp(0.0, size.width / 3);
    double x(int m) => margin + (m - lo) / (hi - lo) * (size.width - margin);
    final n = rows.length;
    final gap = n > 5 ? 3.0 : 4.0;
    final bar = math.min(6.0, (size.height - gap * (n - 1)) / n);
    final top = size.height - (bar * n + gap * (n - 1));
    final lastMeasured = rows.lastIndexWhere((r) => r.$3 == null);
    for (final (i, (_, (a, b), label)) in rows.indexed) {
      final y = top + i * (bar + gap);
      final rect = Rect.fromLTRB(x(a), y, x(b), y + bar);
      if (label == null) {
        canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(bar / 2)),
            Paint()..color = i == lastMeasured ? color : color.withValues(alpha: 0.38));
        continue;
      }
      paintGapSlot(canvas, rect, c, radius: bar / 2);
      // The cause once per run of missing nights, at the run's first row.
      if (label.isEmpty || (i > 0 && rows[i - 1].$3 == label)) continue;
      final tp = word(label);
      if (tp.width + 6 <= margin) tp.paint(canvas, Offset(0, y + bar / 2 - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_WindowsPainter o) => o.w != w || o.color != color || o.gaps != gaps;
}

/// Stretches through a day on one track (stress while still, activities):
/// rounded marks on a quiet bar, clock times at both ends.
class StripPicture extends StatelessWidget {
  const StripPicture({super.key, required this.from, required this.to, required this.segments, this.gaps = const []});
  final int from;
  final int to;

  /// (start, end, colour) in unix seconds.
  final List<(int, int, Color)> segments;

  /// Missing stretches, hatched on the track. The track is too thin for a
  /// label inside; the first gap's cause goes under it, between the times.
  final List<GapSpan> gaps;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _StripPainter(from, to, segments, context.signal, gaps));
}

class _StripPainter extends CustomPainter {
  _StripPainter(this.from, this.to, this.segments, this.c, this.gaps);
  final int from, to;
  final List<(int, int, Color)> segments;
  final SignalColors c;
  final List<GapSpan> gaps;

  @override
  void paint(Canvas canvas, Size size) {
    const axis = 20.0, bar = 14.0;
    final top = size.height - axis - bar;
    double x(num t) => (t - from) / math.max(1, to - from) * size.width;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, top, size.width, bar), const Radius.circular(bar / 2)),
        Paint()..color = c.hairline);
    final shown = gapsWithin(gaps, from, to);
    for (final (a, b, _) in shown) {
      paintGapBand(canvas, Rect.fromLTRB(x(a), top, x(b), top + bar), c, radius: bar / 2);
    }
    for (final (a, b, col) in segments) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(x(a), top, math.max(x(b), x(a) + 3), top + bar), const Radius.circular(bar / 2)),
        Paint()..color = col,
      );
    }
    final style = SandType.footnote.copyWith(color: c.textTertiary);
    drawText(canvas, _hhmm(from), Offset(0, top + bar + 4), style);
    drawText(canvas, _hhmm(to), Offset(size.width, top + bar + 4), style, right: true);
    final named = shown.where((g) => g.$3 != null).firstOrNull;
    if (named != null) {
      // Under the gap's middle, kept clear of the two clock times.
      final tp = TextPainter(text: TextSpan(text: named.$3, style: style), textDirection: TextDirection.ltr)..layout();
      const clock = 44.0;
      final mid = (x(named.$1) + x(named.$2)) / 2;
      final lx = (mid - tp.width / 2).clamp(clock, math.max(clock, size.width - clock - tp.width)).toDouble();
      if (lx + tp.width <= size.width - clock) tp.paint(canvas, Offset(lx, top + bar + 4));
    }
  }

  @override
  bool shouldRepaint(_StripPainter o) => o.segments != segments || o.to != to || o.gaps != gaps;
}

/// A level on a track with a marked threshold ("10 % is the healthy dip"):
/// the fill in the hue, the threshold as a tick with its label.
class GaugePicture extends StatelessWidget {
  const GaugePicture({super.key, required this.fraction, required this.color, this.mark, this.markLabel});
  final double fraction;
  final Color color;

  /// 0–1 along the track.
  final double? mark;
  final String? markLabel;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _GaugePainter(fraction, color, mark, markLabel, context.signal));
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.f, this.color, this.mark, this.label, this.c);
  final double f;
  final Color color;
  final double? mark;
  final String? label;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const bar = 10.0, axis = 20.0;
    final top = size.height - axis - bar;
    final track = RRect.fromRectAndRadius(Rect.fromLTWH(0, top, size.width, bar), const Radius.circular(bar / 2));
    canvas.drawRRect(track, Paint()..color = c.hairline);
    final fw = f.clamp(0.0, 1.0) * size.width;
    if (fw > 0) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, top, math.max(fw, bar), bar), const Radius.circular(bar / 2)),
          Paint()..color = color);
    }
    if (mark != null) {
      final mx = mark!.clamp(0.0, 1.0) * size.width;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(mx - 1, top - 4, 2, bar + 8), const Radius.circular(1)),
          Paint()..color = c.text.withValues(alpha: 0.7));
      if (label != null) {
        drawText(canvas, label!, Offset(mx, top + bar + 4), SandType.footnote.copyWith(color: c.textTertiary), center: true);
      }
    }
  }

  @override
  bool shouldRepaint(_GaugePainter o) => o.f != f || o.color != color || o.mark != mark;
}

/// Tonight's need as one bar of its parts (your usual need, debt to repay,
/// extra for today's Load), each labelled with its time; a nap's credit
/// reads after them. Used on the Tonight card and in Sleep need.
class NeedParts extends StatelessWidget {
  const NeedParts({super.key, required this.parts, this.credit = 0});

  /// (label, seconds, colour), in order.
  final List<(String, double, Color)> parts;

  /// Seconds a nap already paid back.
  final double credit;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final shown = [for (final p in parts) if (p.$2 >= 60) p];
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(
            height: 10,
            child: Row(children: [
              for (final (i, (_, v, col)) in shown.indexed) ...[
                if (i > 0) const SizedBox(width: 2),
                Expanded(flex: math.max(1, (v / 60).round()), child: Container(color: col)),
              ],
            ]),
          ),
        ),
        const SizedBox(height: Gap.s8),
        Wrap(spacing: Gap.s16, runSpacing: Gap.s4, children: [
          for (final (label, v, col) in shown)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 7, height: 7, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text('$label ${_hm(v)}', style: SandType.footnote.copyWith(color: c.textSecondary)),
            ]),
          if (credit >= 60)
            Text('less ${_hm(credit)} napped', style: SandType.footnote.copyWith(color: c.textTertiary)),
        ]),
      ],
    );
  }
}

/// Asleep against awake inside the night, for nights without stages.
class AsleepShares extends StatelessWidget {
  const AsleepShares({super.key, required this.asleep, required this.awake});

  /// Seconds.
  final double asleep;
  final double awake;

  @override
  Widget build(BuildContext context) => NeedParts(parts: [
        ('asleep', asleep, context.signal.sleep),
        ('awake', awake, context.signal.textTertiary),
      ]);
}

/// Tonight on one line: wind down, in bed, asleep, wake, each a mark with
/// its time; the stretch you should be asleep lit.
class TonightLine extends StatelessWidget {
  const TonightLine({super.key, required this.windDown, required this.inBed, required this.asleep, required this.wake});
  final DateTime windDown;
  final DateTime inBed;
  final DateTime asleep;
  final DateTime wake;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(double.infinity, 92), painter: _TonightPainter(this, context.signal));
}

class _TonightPainter extends CustomPainter {
  _TonightPainter(this.w, this.c);
  final TonightLine w;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final from = w.windDown.millisecondsSinceEpoch, to = w.wake.millisecondsSinceEpoch;
    double x(DateTime t) => 6 + (t.millisecondsSinceEpoch - from) / math.max(1, to - from) * (size.width - 12);
    const y = 46.0, bar = 10.0;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, y - bar / 2, size.width, bar), const Radius.circular(bar / 2)),
        Paint()..color = c.hairline);
    // Winding down, then in bed falling asleep, then asleep.
    void seg(DateTime a, DateTime b, Color col) => canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(x(a), y - bar / 2, x(b), y + bar / 2), const Radius.circular(bar / 2)),
        Paint()..color = col);
    seg(w.windDown, w.inBed, c.sleep.withValues(alpha: 0.18));
    seg(w.inBed, w.asleep, c.sleep.withValues(alpha: 0.45));
    seg(w.asleep, w.wake, c.sleep);
    final label = SandType.footnote.copyWith(color: c.textSecondary);
    final strong = SandType.footnote.copyWith(color: c.text, fontWeight: FontWeight.w500);
    String t(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    // Wind down and wake under the bar at its ends; in bed above it, at its
    // mark, since it sits close to wind down.
    drawText(canvas, 'wind down', Offset(0, y + 10), label);
    drawText(canvas, t(w.windDown), Offset(0, y + 26), strong);
    drawText(canvas, 'wake', Offset(size.width, y + 10), label, right: true);
    drawText(canvas, t(w.wake), Offset(size.width, y + 26), strong, right: true);
    final at = x(w.inBed);
    canvas.drawLine(Offset(at, y - bar / 2 - 4), Offset(at, y - bar / 2), Paint()
      ..color = c.textTertiary
      ..strokeWidth = 1);
    final mid = at.clamp(36.0, size.width - 36);
    drawText(canvas, 'in bed ${t(w.inBed)}', Offset(mid, y - bar / 2 - 24), strong, center: true);
  }

  @override
  bool shouldRepaint(_TonightPainter o) => o.w.inBed != w.inBed || o.w.wake != w.wake;
}

String _hhmm(int epoch) {
  final t = DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
  return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

String _hm(double seconds) {
  final m = (seconds / 60).round();
  if (m < 60) return '$m min';
  return m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${m % 60} m';
}
