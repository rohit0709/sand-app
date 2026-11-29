// Missing data (docs/design/data-gaps-and-notifications.md §3, §5). A gap is
// never drawn as zero and never bridged: missing time is one hatch
// (GapBand), a missing day or night is one dashed slot (GapSlot), and the
// day strip marks each day by how much of it was measured (DayMark). The
// Back card and the Last seen block say it in words. Words and times come
// from the caller; these parts only draw them.

import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import 'charts.dart' show hhmm;
import 'sand_icons.dart';
import 'sand_ui.dart';
import 'signal.dart';

/// A stretch with no data, as charts take it. [label] is the cause in plain
/// words ("strap flat", "off wrist"), drawn when it fits. App maps the
/// store's gap records onto these.
class GapSpan {
  const GapSpan({required this.start, required this.end, this.label});
  final DateTime start;
  final DateTime end;
  final String? label;

  int get startSec => start.millisecondsSinceEpoch ~/ 1000;
  int get endSec => end.millisecondsSinceEpoch ~/ 1000;

  /// True when this span covers any of [from, to).
  bool overlaps(DateTime from, DateTime to) => start.isBefore(to) && end.isAfter(from);

  /// True when [t] falls inside the span.
  bool covers(DateTime t) => !t.isBefore(start) && t.isBefore(end);

  @override
  bool operator ==(Object other) =>
      other is GapSpan && other.start == start && other.end == end && other.label == label;

  @override
  int get hashCode => Object.hash(start, end, label);
}

/// A time as the gap words read it (§3.1): "14:10" today, "14:10 yesterday",
/// "08:24 Monday" within the week, "26 Oct" beyond.
String gapTime(DateTime t, {required DateTime now}) {
  final day = DateTime(t.year, t.month, t.day);
  final today = DateTime(now.year, now.month, now.day);
  final back = DateTime.utc(today.year, today.month, today.day).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  if (back <= 0) return hhmm(t);
  if (back == 1) return '${hhmm(t)} yesterday';
  if (back < 7) return '${hhmm(t)} ${_weekdays[t.weekday - 1]}';
  return '${t.day} ${_months[t.month - 1]}';
}

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

// ---------------------------------------------------------------------------
// GapBand: the one hatch for missing time.
// ---------------------------------------------------------------------------

/// The gap's label style: small and quiet, so the hatch carries the meaning.
TextStyle gapLabelStyle(SignalColors c) => SandType.footnote.copyWith(color: c.textTertiary, fontSize: 11, height: 13 / 11);

/// Paints the hatch into [r]: a faint wash, diagonal hairlines in the
/// tertiary ink, and [label] centred on a canvas-coloured pill when it fits.
/// Charts call this inside their painters so a gap looks the same in each.
void paintGapBand(Canvas canvas, Rect r, SignalColors c, {String? label, double radius = 6}) {
  if (r.width <= 0.5 || r.height <= 0.5) return;
  final shape = RRect.fromRectAndRadius(r, Radius.circular(math.min(radius, math.min(r.width, r.height) / 2)));
  canvas.save();
  canvas.clipRRect(shape);
  canvas.drawRect(r, Paint()..color = c.textTertiary.withValues(alpha: 0.07));
  final line = Paint()
    ..color = c.textTertiary.withValues(alpha: 0.34)
    ..strokeWidth = 1
    ..isAntiAlias = true;
  // 45° hairlines, 6 pt apart, anchored to the canvas so neighbouring bands
  // line up as one pattern.
  const step = 6.0;
  final start = ((r.left - r.height) / step).floor() * step;
  for (var x = start; x < r.right; x += step) {
    canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), line);
  }
  canvas.restore();
  if (label == null || label.isEmpty) return;
  final tp = TextPainter(text: TextSpan(text: label, style: gapLabelStyle(c)), textDirection: TextDirection.ltr, maxLines: 1)
    ..layout();
  if (tp.width + 16 > r.width || tp.height + 2 > r.height) return;
  final pill = Rect.fromCenter(center: r.center, width: tp.width + 12, height: tp.height + 2);
  canvas.drawRRect(RRect.fromRectAndRadius(pill, Radius.circular(pill.height / 2)), Paint()..color = c.canvas.withValues(alpha: 0.92));
  tp.paint(canvas, Offset(pill.left + 6, pill.top + 1));
}

/// The hatch as a widget: fills the box it is given.
class GapBand extends StatelessWidget {
  const GapBand({super.key, this.label, this.radius = 6});
  final String? label;
  final double radius;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label == null ? 'No data' : 'No data: $label',
        child: CustomPaint(size: Size.infinite, painter: _BandPainter(label, radius, context.signal)),
      );
}

class _BandPainter extends CustomPainter {
  _BandPainter(this.label, this.radius, this.c);
  final String? label;
  final double radius;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) => paintGapBand(canvas, Offset.zero & size, c, label: label, radius: radius);

  @override
  bool shouldRepaint(_BandPainter o) => o.label != label || o.radius != radius || o.c != c;
}

/// The bands of [gaps] that fall inside [from]–[to] (unix seconds), clipped
/// to it, as (start, end, label).
List<(int, int, String?)> gapsWithin(List<GapSpan> gaps, int from, int to) => [
      for (final g in gaps)
        if (g.endSec > from && g.startSec < to) (math.max(g.startSec, from), math.min(g.endSec, to), g.label),
    ];

// ---------------------------------------------------------------------------
// GapSlot: a missing day or night.
// ---------------------------------------------------------------------------

/// Paints a dashed outline round [r]: the place a day or night would be.
void paintGapSlot(Canvas canvas, Rect r, SignalColors c, {double radius = 6}) {
  if (r.width <= 0.5 || r.height <= 0.5) return;
  final shape = Path()..addRRect(RRect.fromRectAndRadius(r.deflate(0.5), Radius.circular(math.min(radius, math.min(r.width, r.height) / 2))));
  final paint = Paint()
    ..color = c.textTertiary.withValues(alpha: 0.7)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  for (final PathMetric m in shape.computeMetrics()) {
    // Even dashes all round: the count rounds so the outline closes cleanly.
    final n = math.max(2, (m.length / 6).round());
    final dash = m.length / n;
    for (var i = 0; i < n; i++) {
      canvas.drawPath(m.extractPath(i * dash, i * dash + dash * 0.55), paint);
    }
  }
}

/// A dashed empty slot, with the cause in small text under it when given.
/// Fills the width it is given; [height] is the slot's own height.
class GapSlot extends StatelessWidget {
  const GapSlot({super.key, this.label, this.height = 28, this.radius = 8});
  final String? label;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Semantics(
      label: label == null ? 'Not measured' : 'Not measured: $label',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: height, child: CustomPaint(painter: _SlotPainter(radius, c))),
          if (label != null) ...[
            const SizedBox(height: Gap.s4),
            Text(label!, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: gapLabelStyle(c)),
          ],
        ],
      ),
    );
  }
}

class _SlotPainter extends CustomPainter {
  _SlotPainter(this.radius, this.c);
  final double radius;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) => paintGapSlot(canvas, Offset.zero & size, c, radius: radius);

  @override
  bool shouldRepaint(_SlotPainter o) => o.radius != radius || o.c != c;
}

// ---------------------------------------------------------------------------
// DayMark: the dot under a day.
// ---------------------------------------------------------------------------

/// How much of a day or night was measured, as the day strip shows it.
/// Its own enum so the design files never import data; App maps
/// `DayCoverage` onto it.
enum DayMarkKind {
  /// Measured: a filled dot.
  full,

  /// Partly measured (a night cut short): the lower half filled, like a
  /// tank half full.
  half,

  /// Not downloaded yet, still on the strap: a hollow ring, "still coming".
  empty,

  /// Not measured, or the future: no dot. The cell draws its number in
  /// tertiary.
  none,
}

/// The mark under a day in `DaySwitcher` and `showDayCalendar` (§3.9).
class DayMark extends StatelessWidget {
  const DayMark({super.key, required this.kind, required this.color, this.size = 5});
  final DayMarkKind kind;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: kind == DayMarkKind.none ? null : CustomPaint(painter: _MarkPainter(kind, color)),
      );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.kind, this.color);
  final DayMarkKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final o = size.center(Offset.zero);
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, r * 0.36);
    switch (kind) {
      case DayMarkKind.full:
        canvas.drawCircle(o, r, Paint()..color = color);
      case DayMarkKind.half:
        final circle = Rect.fromCircle(center: o, radius: r);
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(circle.left, o.dy, circle.right, circle.bottom));
        canvas.drawCircle(o, r, Paint()..color = color);
        canvas.restore();
        canvas.drawCircle(o, r - ring.strokeWidth / 2, ring);
      case DayMarkKind.empty:
        canvas.drawCircle(o, r - ring.strokeWidth / 2, ring);
      case DayMarkKind.none:
        break;
    }
  }

  @override
  bool shouldRepaint(_MarkPainter o) => o.kind != kind || o.color != color;
}

// ---------------------------------------------------------------------------
// BackCard: what SAND says when the strap comes back.
// ---------------------------------------------------------------------------

/// The §3.3 card: a plain card (never lit) under the status block on Today.
/// While the strap's backlog downloads it says so over a thin progress line;
/// then it says what was lost, in the caller's words, with one link to the
/// gap. Switching state cross-fades in place.
class BackCard extends StatelessWidget {
  /// Downloading what the strap stored. [progress] 0–1, or null when the
  /// total is unknown (the line then runs on its own).
  const BackCard.downloading({super.key, this.progress, this.onTap})
      : body = null,
        onSeeGap = null,
        downloading = true;

  /// Downloaded: [body] says what was lost ("It was flat from 08:24 Monday
  /// to 14:10 today, so those 5 days have no data. Your normals leave them
  /// out."). [onSeeGap] opens the Strap page's Gaps section.
  const BackCard.done({super.key, required String this.body, this.onSeeGap, this.onTap})
      : progress = null,
        downloading = false;

  final bool downloading;
  final double? progress;
  final String? body;
  final VoidCallback? onSeeGap;

  /// Tapping the card (it is then put away).
  final VoidCallback? onTap;

  static const title = 'Your strap is back';
  static const downloadingBody = 'Downloading what it stored. Pull down to check on it.';

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final still = Motion.still(context);
    return SandCard(
      onTap: onTap,
      child: AnimatedSize(
        duration: still ? Duration.zero : Motion.base,
        curve: Motion.settle,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              SandIcon(SandIcons.strap, size: 18, color: c.textSecondary),
              const SizedBox(width: Gap.s8),
              Expanded(child: Text(title, style: SandType.headline.copyWith(color: c.text))),
            ]),
            const SizedBox(height: Gap.s8),
            AnimatedSwitcher(
              duration: still ? Duration.zero : Motion.base,
              switchInCurve: Motion.settle,
              switchOutCurve: Motion.settle,
              layoutBuilder: (current, previous) => Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
              child: downloading
                  ? Column(
                      key: const ValueKey('downloading'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(downloadingBody, style: SandType.subhead.copyWith(color: c.textSecondary)),
                        const SizedBox(height: Gap.s16),
                        _ProgressLine(progress: progress),
                      ],
                    )
                  : Column(
                      key: const ValueKey('done'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(body!, style: SandType.subhead.copyWith(color: c.textSecondary)),
                        if (onSeeGap != null) ...[
                          const SizedBox(height: Gap.s4),
                          _Link('See the gap', onTap: onSeeGap!),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A text link with a chevron, tall enough to tap.
class _Link extends StatelessWidget {
  const _Link(this.text, {required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(text, style: SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500)),
            const SizedBox(width: Gap.s4),
            SandIcon(SandIcons.forward, size: 16, color: c.textTertiary),
          ]),
        ),
      ),
    );
  }
}

/// A 2 pt line: filled to [progress], or a short stretch gliding along it
/// while the total is unknown.
class _ProgressLine extends StatefulWidget {
  const _ProgressLine({this.progress});
  final double? progress;

  @override
  State<_ProgressLine> createState() => _ProgressLineState();
}

class _ProgressLineState extends State<_ProgressLine> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final glide = widget.progress == null && !Motion.still(context);
    if (glide && !_run.isAnimating) _run.repeat();
    if (!glide) _run.stop();
  }

  @override
  void didUpdateWidget(_ProgressLine old) {
    super.didUpdateWidget(old);
    didChangeDependencies();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Semantics(
      label: widget.progress == null ? 'Downloading' : 'Downloaded ${(widget.progress! * 100).round()} %',
      excludeSemantics: true,
      child: SizedBox(
        height: 2,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _run,
          builder: (context, _) => CustomPaint(painter: _LinePainter(widget.progress, _run.value, c)),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.progress, this.t, this.c);
  final double? progress;
  final double t;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = c.hairline);
    final ink = Paint()..color = c.textSecondary;
    final p = progress;
    if (p != null) {
      final w = p.clamp(0.0, 1.0) * size.width;
      if (w > 0) canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, math.max(w, size.height), size.height), r), ink);
      return;
    }
    // A third of the width, eased across and off the end.
    final e = Curves.easeInOut.transform(t);
    final w = size.width * 0.32;
    final x = -w + e * (size.width + w);
    final seg = Rect.fromLTWH(x, 0, w, size.height).intersect(Offset.zero & size);
    if (seg.width > 0) canvas.drawRRect(RRect.fromRectAndRadius(seg, r), ink);
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.progress != progress || o.t != t;
}

// ---------------------------------------------------------------------------
// LastSeen: the Strap page's lead when the strap is away.
// ---------------------------------------------------------------------------

/// §3.7: when the strap is not connected the Strap page leads with contact.
/// [when] is "08:24 Monday" (see [gapTime]); [state] the strap's state then
/// ("At 3 %, on your wrist, not charging."); [advice] what to do. [urgent]
/// (probably flat, or not seen for 6 h or more) turns the mark and the
/// advice ember.
class LastSeen extends StatelessWidget {
  const LastSeen({super.key, required this.when, this.state, this.advice, this.urgent = false});
  final String when;
  final String? state;
  final String? advice;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final tone = urgent ? c.strain : c.textTertiary;
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            DayMark(kind: urgent ? DayMarkKind.empty : DayMarkKind.full, color: tone, size: 8),
            const SizedBox(width: Gap.s8),
            Text('Not connected', style: SandType.footnote.copyWith(color: tone)),
          ]),
          const SizedBox(height: Gap.s8),
          Text('Last seen $when', style: SandType.title.copyWith(color: c.text)),
          if (state != null) ...[
            const SizedBox(height: Gap.s4),
            Text(state!, style: SandType.subhead.copyWith(color: c.textSecondary)),
          ],
          if (advice != null) ...[
            const SizedBox(height: Gap.s12),
            Text(advice!,
                style: SandType.subhead.copyWith(color: urgent ? c.strain : c.textSecondary, fontStyle: FontStyle.italic)),
          ],
        ],
      ),
    );
  }
}
