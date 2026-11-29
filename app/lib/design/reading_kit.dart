// The Reading kit (docs/design/analytics-language.md, "A Reading answers one
// question"): what stands out, compared with, what to do, and the link to
// level 3. A Reading is the answer, one picture, then these, in that order.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/findings.dart';
import 'analytics.dart' show ReadingPage;
import 'chart_kit.dart';
import 'components.dart' show SectionLabel;
import 'sand_icons.dart';
import 'sand_motion_nav.dart' show SandRoute;
import 'signal.dart';

/// The colour a finding's evidence is lit in: attention ember, good sage,
/// a plain change in the metric's own hue.
Color findingColor(SignalColors c, FindingTone t, Color metric) => switch (t) {
      FindingTone.attention => c.load,
      FindingTone.good => c.positive,
      FindingTone.change => metric,
    };

/// "What stands out": up to three findings, ranked, or one quiet line when
/// nothing is notable. [color] is the metric's hue.
class Findings extends StatelessWidget {
  const Findings(this.findings, {super.key, required this.color, this.empty = 'Nothing unusual this week.'});
  final List<Finding?> findings;
  final Color color;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final shown = rankFindings(findings);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('What stands out'),
        if (shown.isEmpty)
          Text(empty, style: SignalType.label.copyWith(color: c.textSecondary))
        else
          for (final (i, f) in shown.indexed) ...[
            if (i > 0) const SizedBox(height: Space.sm),
            FindingCard(f, color: color),
          ],
      ],
    );
  }
}

/// One finding: the sentence, then the small chart that proves it.
class FindingCard extends StatelessWidget {
  const FindingCard(this.finding, {super.key, required this.color});
  final Finding finding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final lit = findingColor(c, finding.tone, color);
    final proof = finding.proof;
    return Semantics(
      label: finding.text,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(Space.lg),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(Radii.md + 4), boxShadow: c.cardShadows()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: Space.sm),
                  child: Container(width: 8, height: 8, decoration: BoxDecoration(color: lit, shape: BoxShape.circle)),
                ),
                Expanded(child: Text(finding.text, style: SignalType.label.copyWith(color: c.text, height: 1.4))),
              ],
            ),
            if (proof != null) ...[
              const SizedBox(height: Space.md),
              SizedBox(height: proof is SplitProof ? 34 : 48, child: ProofView(proof, color: lit, base: color)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Draws a [Proof]. [color] lights the emphasised part; [base] is the
/// metric's hue for the rest.
class ProofView extends StatelessWidget {
  const ProofView(this.proof, {super.key, required this.color, required this.base});
  final Proof proof;
  final Color color;
  final Color base;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final p = proof;
    if (p is SplitProof) return _Split(p, color: color, base: base);
    return CustomPaint(
      size: Size.infinite,
      painter: switch (p) {
        SeriesProof() => _SeriesPainter(p, color, base, c),
        BarsProof() => _BarsPainter(p, color, base, c),
        ClockProof() => _ClockPainter(p, color, base, c),
        StripProof() => _StripPainter(p, color, c),
        SplitProof() => throw StateError('handled above'),
      },
    );
  }
}

class _SeriesPainter extends CustomPainter {
  _SeriesPainter(this.p, this.lit, this.base, this.c);
  final SeriesProof p;
  final Color lit, base;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final v = p.values;
    final vals = [...v.whereType<double>(), ...?p.line?.whereType<double>()];
    if (vals.length < 2) return;
    var lo = vals.reduce(math.min), hi = vals.reduce(math.max);
    if (p.normal != null) {
      lo = math.min(lo, p.normal!.$1);
      hi = math.max(hi, p.normal!.$2);
    }
    if (p.threshold != null) {
      lo = math.min(lo, p.threshold!);
      hi = math.max(hi, p.threshold!);
    }
    final pad = math.max((hi - lo) * 0.15, 1e-6);
    lo -= pad;
    hi += pad;
    const r = 4.0;
    double x(int i) => r + i / math.max(1, v.length - 1) * (size.width - 2 * r);
    double y(double val) => r + (1 - (val - lo) / (hi - lo)) * (size.height - 2 * r);
    if (p.normal != null) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(0, y(p.normal!.$2), size.width, y(p.normal!.$1)), const Radius.circular(4)),
          Paint()..color = c.text.withValues(alpha: 0.06));
    }
    if (p.threshold != null) _dashed(canvas, Offset(0, y(p.threshold!)), Offset(size.width, y(p.threshold!)), c.textTertiary);
    // The values as dots, the emphasised ones lit; the line (7-night average)
    // drawn over them.
    final from = v.length - p.highlight;
    for (final (i, val) in v.indexed) {
      if (val == null) continue;
      final on = i >= from;
      canvas.drawCircle(Offset(x(i), y(val)), on ? 3.5 : 2.5, Paint()..color = on ? lit : base.withValues(alpha: 0.35));
    }
    final line = p.line;
    if (line != null) {
      canvas.drawPath(
          smoothPath([for (final (i, val) in line.indexed) val == null ? null : Offset(x(i), y(val))]),
          Paint()
            ..color = base
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round);
    } else if (p.highlight == 1) {
      // A single lit point: join the dots faintly so the shape reads.
      canvas.drawPath(
          smoothPath([for (final (i, val) in v.indexed) val == null ? null : Offset(x(i), y(val))]),
          Paint()
            ..color = base.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2);
    }
  }

  @override
  bool shouldRepaint(_SeriesPainter o) => o.p != p || o.lit != lit;
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.p, this.lit, this.base, this.c);
  final BarsProof p;
  final Color lit, base;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final v = p.values;
    if (v.isEmpty) return;
    final hi = math.max([...v.whereType<double>(), p.target ?? 0].reduce(math.max), 1e-6) * 1.1;
    const gap = 6.0;
    final w = (size.width - gap * (v.length - 1)) / v.length;
    final from = p.highlight == 0 ? v.length : v.length - p.highlight;
    for (final (i, val) in v.indexed) {
      final h = (val ?? 0) / hi * size.height;
      final left = i * (w + gap);
      final under = p.target != null && val != null && val < p.target! - 1e-9;
      final col = i >= from ? lit : (p.highlight == 0 && under ? lit.withValues(alpha: 0.75) : base.withValues(alpha: 0.35));
      canvas.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTWH(left, size.height - math.max(h, 2), w, math.max(h, 2)),
            topLeft: const Radius.circular(3), topRight: const Radius.circular(3)),
        Paint()..color = val == null ? c.hairline : col,
      );
    }
    if (p.target != null) {
      final ty = size.height - p.target! / hi * size.height;
      _dashed(canvas, Offset(0, ty), Offset(size.width, ty), c.text.withValues(alpha: 0.55));
    }
  }

  @override
  bool shouldRepaint(_BarsPainter o) => o.p != p || o.lit != lit;
}

class _ClockPainter extends CustomPainter {
  _ClockPainter(this.p, this.lit, this.base, this.c);
  final ClockProof p;
  final Color lit, base;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...p.windows, ?p.usual];
    if (all.isEmpty) return;
    final lo = all.map((w) => w.$1).reduce(math.min) - 30;
    final hi = all.map((w) => math.max(w.$2, w.$1 + 1)).reduce(math.max) + 30;
    const axis = 18.0;
    final h = size.height - axis;
    double x(int m) => (m - lo) / (hi - lo) * size.width;
    final u = p.usual;
    if (u != null) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x(u.$1), 0, x(u.$2), h), const Radius.circular(6)),
          Paint()..color = c.text.withValues(alpha: 0.07));
    }
    final n = p.windows.length;
    final bar = math.min(8.0, (h - 2 * (n - 1)) / math.max(1, n));
    final top = (h - (bar * n + 2 * (n - 1))) / 2;
    for (final (i, (a, b)) in p.windows.indexed) {
      final y = top + i * (bar + 2);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x(a), y, x(b), y + bar), Radius.circular(bar / 2)),
          Paint()..color = i == n - 1 ? lit : base.withValues(alpha: 0.35));
    }
    final style = SignalType.axis.copyWith(color: c.textTertiary);
    String clock(int m) {
      final t = (m + 12 * 60) % 1440;
      return '${(t ~/ 60).toString().padLeft(2, '0')}:${(t % 60).toString().padLeft(2, '0')}';
    }
    final first = p.windows.isEmpty ? u! : (u ?? p.windows.last);
    final mark = p.windows.isEmpty ? first : p.windows.last;
    drawText(canvas, clock(mark.$1), Offset(x(mark.$1), h + 4), style, center: true);
    drawText(canvas, clock(mark.$2), Offset(x(mark.$2), h + 4), style, center: true);
  }

  @override
  bool shouldRepaint(_ClockPainter o) => o.p != p || o.lit != lit;
}

class _StripPainter extends CustomPainter {
  _StripPainter(this.p, this.lit, this.c);
  final StripProof p;
  final Color lit;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const axis = 18.0, bar = 12.0;
    final top = (size.height - axis - bar) / 2;
    double x(num t) => (t - p.from) / math.max(1, p.to - p.from) * size.width;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, top, size.width, bar), const Radius.circular(bar / 2)),
        Paint()..color = c.hairline);
    for (final (a, b) in p.stretches) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x(a), top, math.max(x(b), x(a) + 3), top + bar), const Radius.circular(bar / 2)),
          Paint()..color = lit.withValues(alpha: 0.3));
    }
    final (a, b) = p.lit;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x(a), top, math.max(x(b), x(a) + 3), top + bar), const Radius.circular(bar / 2)),
        Paint()..color = lit);
    String clock(int e) {
      final t = DateTime.fromMillisecondsSinceEpoch(e * 1000);
      return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    }
    final style = SignalType.axis.copyWith(color: c.textTertiary);
    drawText(canvas, clock(p.from), Offset(0, size.height - axis + 4), style);
    drawText(canvas, clock(p.to), Offset(size.width, size.height - axis + 4), style, right: true);
  }

  @override
  bool shouldRepaint(_StripPainter o) => o.p != p || o.lit != lit;
}

/// Parts side by side as one bar, each labelled under its share.
class _Split extends StatelessWidget {
  const _Split(this.p, {required this.color, required this.base});
  final SplitProof p;
  final Color color, base;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final total = p.parts.fold<double>(0, (s, e) => s + math.max(0, e.$2));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(
            height: 10,
            child: Row(children: [
              for (final (i, (_, v)) in p.parts.indexed) ...[
                if (i > 0) const SizedBox(width: 2),
                Expanded(
                  flex: math.max(1, (v / math.max(total, 1e-9) * 1000).round()),
                  child: Container(color: i == p.emphasis ? color : base.withValues(alpha: 0.35)),
                ),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 6),
        Row(children: [
          for (final (i, (label, v)) in p.parts.indexed)
            Expanded(
              flex: math.max(1, (v / math.max(total, 1e-9) * 1000).round()),
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: i == p.parts.length - 1 && i > 0 ? TextAlign.right : TextAlign.left,
                  style: SignalType.caption.copyWith(color: i == p.emphasis ? c.text : c.textTertiary)),
            ),
        ]),
      ],
    );
  }
}

void _dashed(Canvas canvas, Offset a, Offset b, Color color) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = 1;
  final len = (b - a).distance;
  final dir = (b - a) / len;
  for (var d = 0.0; d < len; d += 7) {
    canvas.drawLine(a + dir * d, a + dir * math.min(d + 3.5, len), paint);
  }
}

// ---------------------------------------------------------------------------
// Compared with.
// ---------------------------------------------------------------------------

/// "Compared with": this period against your normal, as two marks on one
/// track: the normal as a band, this week as a dot, joined. [format] writes
/// a value with its unit.
class CompareDots extends StatelessWidget {
  const CompareDots({
    super.key,
    required this.now,
    required this.normal,
    required this.color,
    required this.format,
    this.nowLabel = 'This week',
    this.title = 'Compared with your normal',
  });

  final double now;
  final (double, double) normal;
  final Color color;
  final String Function(double v) format;
  final String nowLabel;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title),
        Wrap(alignment: WrapAlignment.spaceBetween, spacing: Space.lg, runSpacing: Space.xs, children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: '$nowLabel ', style: TextStyle(color: c.textSecondary)),
            TextSpan(text: format(now), style: TextStyle(color: c.text)),
          ]), style: SignalType.label),
          Text.rich(TextSpan(children: [
            TextSpan(text: 'Your normal ', style: TextStyle(color: c.textSecondary)),
            TextSpan(text: '${format(normal.$1)} to ${format(normal.$2)}', style: TextStyle(color: c.text)),
          ]), style: SignalType.label),
        ]),
        const SizedBox(height: Space.md),
        SizedBox(height: 28, child: CustomPaint(painter: _DotsPainter(now, normal, color, c))),
      ],
    );
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.now, this.normal, this.color, this.c);
  final double now;
  final (double, double) normal;
  final Color color;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final w = normal.$2 - normal.$1;
    final lo = math.min(now, normal.$1) - math.max(w, 1e-6) * 1.2;
    final hi = math.max(now, normal.$2) + math.max(w, 1e-6) * 1.2;
    double x(double v) => (v - lo) / (hi - lo) * size.width;
    final mid = size.height / 2;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, mid - 1, size.width, 2), const Radius.circular(1)),
        Paint()..color = c.hairline);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x(normal.$1), mid - 8, x(normal.$2), mid + 8), const Radius.circular(8)),
        Paint()..color = c.text.withValues(alpha: 0.10));
    final centre = (normal.$1 + normal.$2) / 2;
    canvas.drawLine(Offset(x(centre), mid), Offset(x(now), mid), Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 2);
    canvas.drawCircle(Offset(x(centre), mid), 4, Paint()
      ..color = c.textSecondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    canvas.drawCircle(Offset(x(now), mid), 7, Paint()..color = color.withValues(alpha: 0.22));
    canvas.drawCircle(Offset(x(now), mid), 4.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_DotsPainter o) => o.now != now || o.normal != normal;
}

// ---------------------------------------------------------------------------
// What to do, and level 3.
// ---------------------------------------------------------------------------

/// "What to do": one line, with a tap when it leads somewhere.
class ActionLine extends StatelessWidget {
  const ActionLine(this.text, {super.key, this.onTap});
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final body = Container(
      margin: const EdgeInsets.only(top: Space.xxl),
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(Radii.md + 4)),
      child: Row(children: [
        SandIcon(SandIcons.next, size: 18, color: c.textSecondary),
        const SizedBox(width: Space.md),
        Expanded(child: Text(text, style: SignalType.label.copyWith(color: c.text, height: 1.4))),
        if (onTap != null) SandIcon(SandIcons.forward, size: 18, color: c.textTertiary),
      ]),
    );
    return onTap == null ? body : GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: body);
  }
}

/// The last row of a Reading: opens level 3 (full statistics, every row,
/// the method) as a page of its own.
class DetailLink extends StatelessWidget {
  const DetailLink({super.key, required this.children, this.title = "Every night and how it's measured", this.estimate = false});

  /// Level 3's content, built when opened.
  final List<Widget> Function() children;
  final String title;
  final bool estimate;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Padding(
      padding: const EdgeInsets.only(top: Space.xxxl),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context)
            .push(SandRoute(builder: (_) => ReadingPage(estimate: estimate, children: children()))),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.lg),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(Radii.md + 4), boxShadow: c.cardShadows()),
          child: Row(children: [
            SandIcon(SandIcons.table, size: 18, color: c.textSecondary),
            const SizedBox(width: Space.md),
            Expanded(child: Text(title, style: SignalType.label.copyWith(color: c.text))),
            SandIcon(SandIcons.forward, size: 18, color: c.textTertiary),
          ]),
        ),
      ),
    );
  }
}
