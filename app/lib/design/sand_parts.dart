import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'sand_gaps.dart';
import 'sand_icons.dart';
import 'sand_motion.dart';
import 'sand_motion_nav.dart';
import 'sand_opening.dart';
import 'sand_ui.dart';
import 'signal.dart';

/// The shared status parts of the October redesign (docs/design/redesign-2026-10.md §5).
/// They take plain values and know nothing about the database.

/// A card on the surface colour with the continuous corner SAND uses. [rim]
/// adds the 1 pt top highlight, as `SandCard.rim` does.
class _Surface extends StatelessWidget {
  const _Surface({required this.radius, required this.padding, required this.child, this.rim});
  final double radius;
  final EdgeInsets padding;
  final Widget child;
  final Color? rim;

  @override
  Widget build(BuildContext context) => Container(
    decoration: ShapeDecoration(
      color: context.signal.surface,
      shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(radius * 2)),
      shadows: context.signal.cardShadows(rim: rim),
    ),
    padding: padding,
    child: child,
  );
}

Widget _tappable({required Widget child, VoidCallback? onTap, double minHeight = 0}) {
  if (onTap == null) return child;
  return Semantics(
    button: true,
    container: true,
    child: SandPress(
      onTap: onTap,
      child: ConstrainedBox(constraints: BoxConstraints(minHeight: minHeight), child: child),
    ),
  );
}

/// Strokes [path] as a dashed line.
void _dashed(Canvas canvas, Path path, Paint paint, {double dash = 4, double gap = 3}) {
  for (final m in path.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      canvas.drawPath(m.extractPath(d, math.min(d + dash, m.length)), paint);
      d += dash + gap;
    }
  }
}

// ---------------------------------------------------------------------------
// VerdictBlock

/// The top of every tab: one sentence, one number with its status word, and
/// optionally a bar or track under it.
class VerdictBlock extends StatelessWidget {
  const VerdictBlock({
    super.key,
    required this.sentence,
    this.value,
    this.unit,
    this.valueColor,
    this.label,
    this.word,
    this.wordColor,
    this.below,
    this.onTap,
    this.opening = false,
    this.shared,
  });

  final String sentence;

  /// Today's Reserve, where the overnight refill's number lands.
  final bool opening;

  /// The Display number. A change cross-fades.
  final String? value;

  /// Shown smaller (28 pt) after [value].
  final String? unit;
  final Color? valueColor;

  /// Footnote above [word], beside the number ("Reserve now").
  final String? label;
  final String? word;
  final Color? wordColor;
  final Widget? below;
  final VoidCallback? onTap;

  /// A [SandShared] tag for the number, when its Reading's hero reads the same.
  final Object? shared;

  Widget _heroValue(Widget w) {
    final held = opening ? OpeningHero(child: w) : w;
    return shared == null ? held : SandShared(tag: shared!, child: held);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(sentence, style: SandType.title.copyWith(color: c.text)),
        if (value != null) ...[
          const SizedBox(height: Gap.s16),
          Wrap(
            spacing: 14,
            runSpacing: Gap.s4,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              _heroValue(SandCountText(
                value!,
                id: 'verdict ${label ?? ''}',
                style: SandType.display.copyWith(color: valueColor ?? c.text),
                unit: unit == null ? null : ' $unit',
                unitStyle: const TextStyle(fontSize: 28, height: 1),
              )),
              if (label != null || word != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (label != null) Text(label!, style: SandType.footnote.copyWith(color: c.textSecondary)),
                      if (word != null)
                        Text(word!, style: SandType.subhead.copyWith(color: wordColor ?? c.text, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
            ],
          ),
        ],
        if (below != null) ...[const SizedBox(height: Gap.s12), below!],
      ],
    );
    return _tappable(onTap: onTap, child: SizedBox(width: double.infinity, child: column));
  }
}

// ---------------------------------------------------------------------------
// LevelTrack

/// A 0–100 track: the fill to now, the part used today pale, your usual band,
/// a dashed marker at the bedtime projection and labels under it.
class LevelTrack extends StatelessWidget {
  const LevelTrack({
    super.key,
    required this.now,
    this.woke,
    this.bed,
    this.usual,
    this.rangeLow,
    this.rangeHigh,
    this.leftLabel,
    this.rightLabel,
    this.fill,
    this.semanticLabel,
  });

  final double now;
  final double? woke;
  final double? bed;
  final (double, double)? usual;
  final double? rangeLow;
  final double? rangeHigh;

  /// Under the bed mark ("~30 by bed").
  final String? leftLabel;

  /// Under the woke mark ("woke 54").
  final String? rightLabel;

  /// Defaults to `reserveHigh`, fading to `reserveMid` on the left.
  final Color? fill;
  final String? semanticLabel;

  static const _rail = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final hasUsual = usual != null;
    final labelStyle = SandType.footnote.copyWith(color: c.textSecondary);
    final scaler = MediaQuery.textScalerOf(context);
    final lineH = scaler.scale(18);
    final railTop = hasUsual ? 26.0 : 4.0;
    final labelTop = railTop + (hasUsual ? 14.0 : 12.0);
    final hasLabels = leftLabel != null || rightLabel != null;
    // With nothing under the rail, the track ends 4 pt below it (where the
    // bedtime mark stops), so a card around it has no empty band.
    final bare = railTop + _rail + 4;
    final height = math.max(hasUsual ? 54.0 : bare, hasLabels ? labelTop + lineH : 0.0) + (hasUsual ? lineH - 18 : 0);

    return Semantics(
      label: semanticLabel,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              double x(double v) => w * (v.clamp(0, 100)) / 100;
              Widget label(String text, double at, TextStyle style) {
                final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr, textScaler: scaler)..layout();
                final left = (x(at) - tp.width / 2).clamp(0.0, math.max(0.0, w - tp.width)).toDouble();
                return Positioned(left: left, top: labelTop, child: Text(text, style: style, softWrap: false));
              }

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TrackPainter(
                        c: c,
                        now: now,
                        woke: woke,
                        bed: bed,
                        usual: usual,
                        rangeLow: rangeLow,
                        rangeHigh: rangeHigh,
                        fill: fill ?? c.reserveHigh,
                        railTop: railTop,
                      ),
                    ),
                  ),
                  if (hasUsual)
                    Positioned(
                      left: x(usual!.$1),
                      top: 0,
                      child: Text('your usual', style: SandType.footnote.copyWith(color: c.textTertiary), softWrap: false),
                    ),
                  if (leftLabel != null && bed != null) label(leftLabel!, bed!, labelStyle),
                  if (rightLabel != null && woke != null) label(rightLabel!, woke!, labelStyle),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.c,
    required this.now,
    required this.woke,
    required this.bed,
    required this.usual,
    required this.rangeLow,
    required this.rangeHigh,
    required this.fill,
    required this.railTop,
  });
  final SignalColors c;
  final double now;
  final double? woke;
  final double? bed;
  final (double, double)? usual;
  final double? rangeLow;
  final double? rangeHigh;
  final Color fill;
  final double railTop;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    double x(double v) => w * v.clamp(0, 100) / 100;
    const h = LevelTrack._rail;
    RRect bar(double l, double r) => RRect.fromLTRBR(l, railTop, math.max(l, r), railTop + h, const Radius.circular(h / 2));

    canvas.drawRRect(bar(0, w), Paint()..color = c.surfaceRaised);

    // Expected range (no night yet): hatched.
    if (rangeLow != null && rangeHigh != null) {
      final r = bar(x(rangeLow!), x(rangeHigh!));
      canvas.save();
      canvas.clipRRect(r);
      final p = Paint()
        ..color = fill.withValues(alpha: 0.55)
        ..strokeWidth = 1.5;
      final span = r.outerRect;
      for (var d = -h; d < span.width + h; d += 6) {
        // 135°: stripes run from bottom-left to top-right.
        canvas.drawLine(Offset(span.left + d, span.bottom), Offset(span.left + d + h, span.top), p);
      }
      canvas.restore();
    }

    // Pale part used today: now to woke.
    if (woke != null && woke! > now) {
      final fx = x(now);
      canvas.drawRect(Rect.fromLTRB(fx, railTop, x(woke!), railTop + h), Paint()..color = fill.withValues(alpha: 0.22));
    }

    // The fill, 0 to now.
    final fx = x(now);
    if (fx > 0) {
      canvas.drawRRect(
        bar(0, fx),
        Paint()..shader = LinearGradient(colors: [c.reserveMid, fill]).createShader(Rect.fromLTWH(0, 0, math.max(fx, 1), h)),
      );
    }

    // Your usual: a 3 pt bar 7 pt above the rail.
    if (usual != null) {
      canvas.drawRRect(
        RRect.fromLTRBR(x(usual!.$1), railTop - 10, x(usual!.$2), railTop - 7, const Radius.circular(1.5)),
        Paint()..color = c.hairlineStrong,
      );
    }

    // Bedtime projection: a dashed mark through the rail.
    if (bed != null) {
      final bx = x(bed!).clamp(1.0, w - 1);
      final path = Path()
        ..moveTo(bx, railTop - 4)
        ..lineTo(bx, railTop + h + 4);
      _dashed(
        canvas,
        path,
        Paint()
          ..color = c.surface
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
        dash: 3,
        gap: 2,
      );
    }
  }

  @override
  bool shouldRepaint(_TrackPainter o) =>
      o.c != c || o.now != now || o.woke != woke || o.bed != bed || o.usual != usual || o.rangeLow != rangeLow || o.rangeHigh != rangeHigh || o.fill != fill;
}

// ---------------------------------------------------------------------------
// WhyRow

class WhyItem {
  const WhyItem({required this.label, required this.value, this.note, this.noteColor, this.onTap});
  final String label;
  final String value;
  final String? note;
  final Color? noteColor;
  final VoidCallback? onTap;
}

/// Up to three equal columns saying what set the number above.
class WhyRow extends StatelessWidget {
  const WhyRow({super.key, required this.items}) : assert(items.length <= 3);
  final List<WhyItem> items;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return _Surface(
      radius: 20,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: Gap.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: Gap.s12),
            Expanded(
              child: _tappable(
                onTap: items[i].onTap,
                minHeight: 44,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(items[i].label, style: SandType.footnote.copyWith(color: c.textSecondary)),
                    const SizedBox(height: 2),
                    Text(items[i].value, style: SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500)),
                    if (items[i].note != null)
                      Text(items[i].note!, style: SandType.footnote.copyWith(color: items[i].noteColor ?? c.textSecondary)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// CompactRow

/// A one-line card that opens something: icon tile, two lines, chevron.
class CompactRow extends StatelessWidget {
  const CompactRow({super.key, required this.icon, required this.tint, required this.title, this.detail, this.rim = false, this.onTap, this.trailing});
  final IconData icon;
  final Color tint;
  final String title;
  final String? detail;
  final bool rim;
  final VoidCallback? onTap;

  /// In place of the chevron: the card's one action.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return _tappable(
      onTap: onTap,
      minHeight: 44,
      child: _Surface(
        radius: 24,
        padding: const EdgeInsets.all(Gap.s16),
        rim: rim ? tint : null,
        child: Row(
          children: [
            _IconTile(icon: icon, tint: tint),
            const SizedBox(width: Gap.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500)),
                  if (detail != null) Text(detail!, style: SandType.footnote.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Gap.s12),
              trailing!,
            ] else if (onTap != null) ...[
              const SizedBox(width: Gap.s12),
              SandIcon(SandIcons.forward, size: 18, color: c.textTertiary),
            ],
          ],
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.tint});
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(color: tint.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
    child: SandIcon(icon, size: 18, color: tint),
  );
}

// ---------------------------------------------------------------------------
// WeekChart

/// Seven columns of Load: done solid, still planned dashed at its usual cost,
/// your usual day as a band behind. [marks] says how much of a day was
/// measured, by the same index as [done] (0 is Monday): a day with no Load
/// marked [DayMarkKind.none] or [DayMarkKind.empty] is a dashed slot, never a
/// zero; a day with Load marked anything but [DayMarkKind.full] is partly
/// measured and gets a hatched cap for the part not known. The cap is a fixed
/// height: it says something is missing, not how much.
class WeekChart extends StatelessWidget {
  const WeekChart({
    super.key,
    required this.done,
    required this.planned,
    required this.todayIndex,
    this.usualDay,
    this.height = 110,
    this.letters = true,
    this.semanticLabel,
    this.marks = const {},
  });

  final List<double?> done;
  final List<double?> planned;
  final int todayIndex;
  final (double, double)? usualDay;
  final double height;
  final bool letters;
  final String? semanticLabel;
  final Map<int, DayMarkKind> marks;

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    assert(done.length == 7 && planned.length == 7);
    final c = context.signal;
    final state = [for (var i = 0; i < 7; i++) _WeekDay.of(marks[i], done[i], planned[i], i, todayIndex)];
    final slots = state.where((s) => s == _WeekDay.slot).length;
    final capped = state.where((s) => s == _WeekDay.capped).length;
    final words = [
      ?semanticLabel,
      if (slots > 0) '$slots ${slots == 1 ? 'day' : 'days'} not measured',
      if (capped > 0) '$capped ${capped == 1 ? 'day' : 'days'} partly measured',
    ];
    return Semantics(
      label: words.isEmpty ? null : words.join(', '),
      image: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: CustomPaint(
                painter: _WeekPainter(c: c, done: done, planned: planned, todayIndex: todayIndex, usualDay: usualDay, state: state),
              ),
            ),
          ),
          if (letters) ...[
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++) ...[
                    if (i > 0) const SizedBox(width: _gap),
                    Expanded(
                      child: Text(
                        _days[i],
                        textAlign: TextAlign.center,
                        style: SandType.footnote.copyWith(
                          color: i == todayIndex && state[i] != _WeekDay.slot ? c.text : c.textTertiary,
                          fontWeight: i == todayIndex && state[i] != _WeekDay.slot ? FontWeight.w500 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// How one column of the week is drawn.
enum _WeekDay {
  plain,

  /// Nothing known: a dashed slot. Load on the day beats this (see [capped]),
  /// and so does a plan still to come: today can still be trained.
  slot,

  /// Some known: the column as measured, a hatched cap above.
  capped;

  static _WeekDay of(DayMarkKind? mark, double? done, double? planned, int i, int todayIndex) {
    if (mark == null || mark == DayMarkKind.full) return plain;
    if ((done ?? 0) > 0 || mark == DayMarkKind.half) return capped;
    return i >= todayIndex && (planned ?? 0) > 0 ? plain : slot;
  }
}

class _WeekPainter extends CustomPainter {
  _WeekPainter({
    required this.c,
    required this.done,
    required this.planned,
    required this.todayIndex,
    required this.usualDay,
    required this.state,
  });
  final SignalColors c;
  final List<double?> done;
  final List<double?> planned;
  final int todayIndex;
  final (double, double)? usualDay;
  final List<_WeekDay> state;

  /// A plan on a day that is now a slot isn't drawn, so it takes no room.
  double _plannedOn(int i) => state[i] == _WeekDay.slot ? 0 : planned[i] ?? 0;

  @override
  void paint(Canvas canvas, Size size) {
    // The cap takes room from the chart, not from the scale's meaning: the
    // tallest capped column is scaled to leave it room.
    final cap = math.min(14.0, size.height * 0.18);
    var top = usualDay?.$2 ?? 0.0;
    var capped = 0.0;
    for (var i = 0; i < 7; i++) {
      final v = (state[i] == _WeekDay.slot ? 0 : done[i] ?? 0) + _plannedOn(i);
      top = math.max(top, v);
      if (state[i] == _WeekDay.capped) capped = math.max(capped, v);
    }
    if (top <= 0) top = 1;
    var k = size.height / top;
    if (capped > 0) k = math.min(k, (size.height - cap) / capped);
    final colW = (size.width - 6 * WeekChart._gap) / 7;
    double left(int i) => i * (colW + WeekChart._gap);

    if (usualDay != null) {
      canvas.drawRect(
        Rect.fromLTRB(0, size.height - usualDay!.$2 * k, size.width, size.height - usualDay!.$1 * k),
        Paint()..color = c.hairlineStrong.withValues(alpha: 0.45),
      );
    }

    final dashPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < 7; i++) {
      final l = left(i);
      if (state[i] == _WeekDay.slot) {
        // As tall as a usual day, or half the chart.
        final tall = usualDay == null ? size.height / 2 : (usualDay!.$1 + usualDay!.$2) / 2 * k;
        paintGapSlot(canvas, Rect.fromLTRB(l, size.height - math.max(tall, 16), l + colW, size.height), c, radius: 6);
        continue;
      }
      final d = (done[i] ?? 0) * k;
      final p = (planned[i] ?? 0) * k;
      final capping = state[i] == _WeekDay.capped;
      if (capping) {
        // Drawn first so the column's rounded top sits over its lower edge.
        final y = size.height - math.max(d, 3);
        paintGapBand(canvas, Rect.fromLTRB(l, y - cap, l + colW, math.min(y + 6, size.height)), c, radius: 4);
      }
      if (d <= 0 && p <= 0) {
        canvas.drawRRect(
          RRect.fromLTRBR(l, size.height - 3, l + colW, size.height, const Radius.circular(1.5)),
          Paint()..color = c.hairlineStrong,
        );
        continue;
      }
      if (d > 0) {
        canvas.drawRRect(
          RRect.fromLTRBAndCorners(
            l,
            size.height - d,
            l + colW,
            size.height,
            topLeft: Radius.circular(p > 0 && !capping ? 0 : 4),
            topRight: Radius.circular(p > 0 && !capping ? 0 : 4),
            bottomLeft: const Radius.circular(4),
            bottomRight: const Radius.circular(4),
          ),
          Paint()..color = c.strain,
        );
      }
      if (p > 0) {
        final belowUsual = usualDay != null && ((done[i] ?? 0) + (planned[i] ?? 0)) < usualDay!.$1;
        dashPaint.color = belowUsual ? c.strain.withValues(alpha: 0.55) : c.strain;
        final bottom = size.height - d - (capping ? cap : 0);
        final r = Rect.fromLTRB(l + 0.75, bottom - p + 0.75, l + colW - 0.75, bottom - (d > 0 ? 0 : 0.75));
        final path = Path();
        if (d > 0) {
          // Open at the bottom: it sits on today's done part.
          path
            ..moveTo(r.left, r.bottom)
            ..lineTo(r.left, r.top + 6)
            ..arcToPoint(Offset(r.left + 6, r.top), radius: const Radius.circular(6))
            ..lineTo(r.right - 6, r.top)
            ..arcToPoint(Offset(r.right, r.top + 6), radius: const Radius.circular(6))
            ..lineTo(r.right, r.bottom);
        } else {
          final rad = math.min(6.0, r.height / 2);
          path.addRRect(RRect.fromRectAndRadius(r, Radius.circular(rad)));
        }
        _dashed(canvas, path, dashPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_WeekPainter o) =>
      o.c != c ||
      o.todayIndex != todayIndex ||
      o.usualDay != usualDay ||
      !_same(o.done, done) ||
      !_same(o.planned, planned) ||
      !_same(o.state, state);

  static bool _same<T>(List<T> a, List<T> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

// ---------------------------------------------------------------------------
// SportCard

/// One sport against this week's plan: value, a bar or segments, one line.
class SportCard extends StatelessWidget {
  const SportCard({
    super.key,
    required this.icon,
    required this.sport,
    required this.value,
    this.unit,
    this.progress,
    this.segments,
    required this.line,
    this.lineColor,
    this.onTap,
  });

  final IconData icon;
  final String sport;
  final String value;
  final String? unit;

  /// 0–1 of the plan done.
  final double? progress;

  /// Draw this many 6 pt segments instead of a bar (session counts).
  final int? segments;
  final String line;
  final Color? lineColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final p = (progress ?? 0).clamp(0.0, 1.0);
    Widget? bar;
    if (segments != null && segments! > 0) {
      final lit = (p * segments!).round();
      bar = Row(
        children: [
          for (var i = 0; i < segments!; i++) ...[
            if (i > 0) const SizedBox(width: Gap.s4),
            Expanded(
              child: Container(
                height: 6,
                decoration: BoxDecoration(color: i < lit ? c.strain : c.hairline, borderRadius: BorderRadius.circular(3)),
              ),
            ),
          ],
        ],
      );
    } else if (progress != null) {
      bar = ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: SizedBox(
          height: 6,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: c.hairline)),
              Positioned.fill(
                child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: p, child: ColoredBox(color: c.strain)),
              ),
            ],
          ),
        ),
      );
    }
    return _tappable(
      onTap: onTap,
      child: _Surface(
        radius: 24,
        padding: const EdgeInsets.all(Gap.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                SandIcon(icon, size: 18, color: c.strain),
                const SizedBox(width: Gap.s8),
                Expanded(child: Text(sport, style: SandType.footnote.copyWith(color: c.textSecondary))),
              ],
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                text: value,
                style: SandType.title.copyWith(color: c.text),
                children: [if (unit != null) TextSpan(text: ' $unit', style: SandType.footnote.copyWith(color: c.textSecondary))],
              ),
            ),
            if (bar != null) ...[const SizedBox(height: 10), bar],
            const SizedBox(height: 10),
            Text(line, style: SandType.footnote.copyWith(color: lineColor ?? c.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Reserve's scale on a frosted strip across the foot of Today's window
/// card: 0 to 100, your usual band, a tick where you woke, the day spent
/// since then, a dashed run to bedtime and a dot for now (or the moment
/// slid to). Page colours on glass, so it reads on any sky.
class ReserveGlass extends StatelessWidget {
  const ReserveGlass({super.key, required this.now, this.woke, this.bed, this.usual, this.at});
  final double now;
  final double? woke;
  final double? bed;
  final (double, double)? usual;

  /// Reserve at the moment slid to, when it is not now.
  final double? at;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final small = SandType.footnote.copyWith(color: c.textSecondary, fontSize: 12.5);
    final strong = small.copyWith(color: c.text, fontWeight: FontWeight.w600);
    Widget pair(String label, String value) => Text.rich(TextSpan(text: '$label ', children: [TextSpan(text: value, style: strong)]), style: small);
    final words = [
      if (woke != null) ('woke', '${woke!.round()}'),
      if (usual != null) ('usual', '${usual!.$1.round()}–${usual!.$2.round()}'),
      if (bed != null) ('bed', '~${bed!.round()}'),
    ];
    return Semantics(
      label: 'Reserve ${now.round()} of 100. ${[for (final (l, v) in words) '$l $v'].join(', ')}',
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              color: c.surface.withValues(alpha: c.brightness == Brightness.dark ? 0.62 : 0.66),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 18,
                    child: CustomPaint(painter: _GlassScalePainter(c: c, now: now, woke: woke, bed: bed, usual: usual, at: at)),
                  ),
                  if (words.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: words.length == 1 ? MainAxisAlignment.start : MainAxisAlignment.spaceBetween,
                      children: [for (final (l, v) in words) pair(l, v)],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassScalePainter extends CustomPainter {
  _GlassScalePainter({required this.c, required this.now, this.woke, this.bed, this.usual, this.at});
  final SignalColors c;
  final double now;
  final double? woke, bed, at;
  final (double, double)? usual;

  @override
  void paint(Canvas canvas, Size size) {
    double x(double v) => v.clamp(0, 100) / 100 * size.width;
    final y = size.height / 2;
    canvas.drawRRect(
      RRect.fromLTRBR(0, y - 2, size.width, y + 2, const Radius.circular(2)),
      Paint()..color = c.hairlineStrong.withValues(alpha: 0.7),
    );
    final u = usual;
    if (u != null) {
      canvas.drawRRect(
        RRect.fromLTRBR(x(u.$1), y - 4, x(u.$2), y + 4, const Radius.circular(4)),
        Paint()..color = c.textSecondary.withValues(alpha: 0.28),
      );
    }
    final w = woke;
    // What the day has spent since waking.
    if (w != null && w > now) {
      canvas.drawRect(Rect.fromLTRB(x(now), y - 2, x(w), y + 2), Paint()..color = c.reserveHigh.withValues(alpha: 0.35));
    }
    final b = bed;
    // Where the day is heading, dashed.
    if (b != null && b < now) {
      final dash = Paint()
        ..color = c.reserveHigh
        ..strokeWidth = 2;
      for (var a = x(b); a < x(now); a += 5) {
        canvas.drawLine(Offset(a, y), Offset(math.min(a + 2, x(now)), y), dash);
      }
    }
    if (w != null) {
      canvas.drawRRect(RRect.fromLTRBR(x(w) - 1, y - 6, x(w) + 1, y + 6, const Radius.circular(1)), Paint()..color = c.textSecondary);
    }
    final dot = Offset(x(at ?? now), y);
    canvas.drawCircle(dot, 7.5, Paint()..color = c.surface);
    canvas.drawCircle(dot, 5.5, Paint()..color = c.reserveHigh);
  }

  @override
  bool shouldRepaint(_GlassScalePainter o) =>
      o.now != now || o.woke != woke || o.bed != bed || o.usual != usual || o.at != at || o.c != c;
}

/// Reserve's scale under the number on Today's window: 0 to 100, your usual
/// band, today's level filled, a tick where you woke and a ring where bedtime
/// is heading. One line of words under it. Colours come from the ink around
/// it (`TideInk`), so it reads on any sky.
class ReserveScale extends StatelessWidget {
  const ReserveScale({super.key, required this.now, this.woke, this.bed, this.usual});
  final double now;
  final double? woke;
  final double? bed;
  final (double, double)? usual;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final words = [
      if (woke != null) 'woke ${woke!.round()}',
      if (usual != null) 'usual ${usual!.$1.round()}–${usual!.$2.round()}',
      if (bed != null) 'about ${bed!.round()} by bed',
    ].join(' · ');
    // Light ink on the window sits right above the horizon, the sky's
    // brightest band: a soft halo keeps the small words readable there.
    final light = c.text.computeLuminance() > 0.5;
    final small = SandType.footnote.copyWith(
      color: light ? c.text : c.textSecondary,
      fontSize: 12,
      height: 16 / 12,
      shadows: light ? const [Shadow(color: Color(0x40000000), blurRadius: 2), Shadow(color: Color(0x59000000), blurRadius: 10)] : null,
    );
    return Semantics(
      label: 'Reserve ${now.round()} of 100. $words',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 14, child: CustomPaint(painter: _ScalePainter(c: c, now: now, woke: woke, bed: bed, usual: usual))),
            const SizedBox(height: Gap.s4),
            Row(
              children: [
                Text('0', style: small),
                Expanded(child: Text(words, style: small, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis)),
                Text('100', style: small),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  _ScalePainter({required this.c, required this.now, this.woke, this.bed, this.usual});
  final SignalColors c;
  final double now;
  final double? woke, bed;
  final (double, double)? usual;

  @override
  void paint(Canvas canvas, Size size) {
    const h = 6.0;
    final y = (size.height - h) / 2;
    double x(double v) => size.width * v.clamp(0, 100) / 100;
    RRect bar(double a, double b) => RRect.fromLTRBR(a, y, math.max(b, a + h), y + h, const Radius.circular(h / 2));
    canvas.drawRRect(bar(0, size.width), Paint()..color = c.text.withValues(alpha: 0.16));
    final u = usual;
    if (u != null) canvas.drawRRect(bar(x(u.$1), x(u.$2)), Paint()..color = c.text.withValues(alpha: 0.30));
    canvas.drawRRect(bar(0, x(now)), Paint()..color = c.reserveHigh);
    final w = woke;
    if (w != null) {
      canvas.drawRRect(RRect.fromLTRBR(x(w) - 1, 0, x(w) + 1, size.height, const Radius.circular(1)), Paint()..color = c.text.withValues(alpha: 0.75));
    }
    final b = bed;
    if (b != null) {
      final p = Path()..addOval(Rect.fromCircle(center: Offset(x(b), size.height / 2), radius: 5));
      final dash = Path();
      for (final m in p.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 4) {
          dash.addPath(m.extractPath(d, d + 2.2), Offset.zero);
        }
      }
      canvas.drawPath(dash, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = c.text.withValues(alpha: 0.75));
    }
  }

  @override
  bool shouldRepaint(_ScalePainter o) => o.now != now || o.woke != woke || o.bed != bed || o.usual != usual || o.c != c;
}
