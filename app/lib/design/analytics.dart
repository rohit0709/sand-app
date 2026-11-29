import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../today/today_model.dart' show MethodNote, Contributor, Effect;
import 'components.dart';
import 'sand_icons.dart';
import 'sand_motion_nav.dart';
import 'sand_ui.dart';
import 'signal.dart';

// The "Readings" analytics language: docs/design/analytics-language.md.
// Every measurement screen is built from these parts, in the same order:
// glance (hero, verdict, story) → picture (one chart in a frame) → detail
// (stats, drivers, history, method).

// ---------------------------------------------------------------------------
// Quantities: digits large, units small, durations never as clock times.
// ---------------------------------------------------------------------------

class Quantity {
  const Quantity(this.parts);

  /// One number with an optional unit: `Quantity.of('65', 'ms')`.
  factory Quantity.of(String number, [String? unit]) => Quantity([(number, unit)]);

  /// "5 h 24 m" (or "48 m" under an hour).
  factory Quantity.duration(num seconds) {
    final s = seconds.round();
    final h = s ~/ 3600, m = (s % 3600) ~/ 60;
    return h == 0 ? Quantity([('$m', 'm')]) : Quantity([('$h', 'h'), (m.toString().padLeft(2, '0'), 'm')]);
  }

  static const none = Quantity([('–', null)]);

  final List<(String, String?)> parts;

  InlineSpan span({required TextStyle digits, required TextStyle units}) => TextSpan(children: [
        for (final (i, (n, u)) in parts.indexed) ...[
          TextSpan(text: n, style: digits),
          if (u != null) TextSpan(text: ' $u${i < parts.length - 1 ? '  ' : ''}', style: units),
        ],
      ]);
}

// ---------------------------------------------------------------------------
// Verdicts: one comparison with your own usual, same rules everywhere.
// ---------------------------------------------------------------------------

enum Better { up, down, neither }

enum VerdictTone { good, notable, usual, learning }

class Verdict {
  const Verdict(this.text, this.tone);
  final String text;
  final VerdictTone tone;

  /// Compares [value] with [history] (earlier values, oldest first; nulls
  /// ignored). Usual = median of up to the last 30, from 3 values. "Usual"
  /// when inside your normal (mean ± 0.5 SD, from 7 values) or, before that,
  /// within 5 % of the usual.
  static Verdict compare(
    double value,
    Iterable<double?> history, {
    Better better = Better.neither,
    String unit = '',
    int decimals = 0,
    String Function(double)? format,
  }) {
    final h = history.whereType<double>().toList();
    final recent = h.length > 30 ? h.sublist(h.length - 30) : h;
    if (recent.length < 3) return Verdict('Learning, ${recent.length} of 3', VerdictTone.learning);
    final sorted = [...recent]..sort();
    final usual = sorted[sorted.length ~/ 2];
    bool inside;
    if (recent.length >= 7) {
      final m = recent.reduce((a, b) => a + b) / recent.length;
      final sd = math.sqrt(recent.map((v) => (v - m) * (v - m)).reduce((a, b) => a + b) / (recent.length - 1));
      inside = value >= m - 0.5 * sd && value <= m + 0.5 * sd;
    } else {
      inside = (value - usual).abs() <= 0.05 * usual.abs();
    }
    final diff = value - usual;
    final amount = format != null ? format(diff.abs()) : '${diff.abs().toStringAsFixed(decimals)}$unit';
    // Inside your normal, or a difference too small to show at this precision.
    final zero = format != null ? format(0) : '${0.toStringAsFixed(decimals)}$unit';
    if (inside || amount == zero) return const Verdict('Usual', VerdictTone.usual);
    final up = diff > 0;
    final good = (up && better == Better.up) || (!up && better == Better.down);
    return Verdict('$amount ${up ? 'above' : 'below'} usual', good ? VerdictTone.good : VerdictTone.notable);
  }

  /// Usual (median of up to the last 30, from 3 values), or null.
  static double? usualOf(Iterable<double?> history) {
    final h = history.whereType<double>().toList();
    final recent = h.length > 30 ? h.sublist(h.length - 30) : h;
    if (recent.length < 3) return null;
    final s = [...recent]..sort();
    return s[s.length ~/ 2];
  }
}

class VerdictChip extends StatelessWidget {
  const VerdictChip(this.verdict, {super.key});
  final Verdict verdict;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final (fg, icon) = switch (verdict.tone) {
      VerdictTone.good => (c.positive, verdict.text.contains('above') ? SandIcons.up : SandIcons.down),
      VerdictTone.notable => (c.textSecondary, verdict.text.contains('above') ? SandIcons.up : SandIcons.down),
      VerdictTone.usual => (c.textSecondary, SandIcons.usual),
      VerdictTone.learning => (c.textTertiary, SandIcons.learning),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 3, 9, 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: verdict.tone == VerdictTone.good ? c.positive.withValues(alpha: 0.14) : c.surfaceRaised,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SandIcon(icon, size: 11, color: fg),
          const SizedBox(width: 4),
          Text(verdict.text, style: SignalType.caption.copyWith(color: fg)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Glance.
// ---------------------------------------------------------------------------

/// Eyebrow, hero number, verdict, a time line and the story.
class ReadingHero extends StatelessWidget {
  const ReadingHero({
    super.key,
    required this.eyebrow,
    required this.value,
    required this.color,
    this.verdict,
    this.detail,
    this.story,
    this.shared,
  });

  final String eyebrow;
  final Quantity value;
  final Color color;
  final Verdict? verdict;

  /// A short line under the number, e.g. "03:27 → 09:09".
  final String? detail;
  final String? story;

  /// The [SandShared] tag of the number on the card this was opened from.
  final Object? shared;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final number = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(value.span(
        digits: SignalType.heroNumber.copyWith(color: color),
        units: SignalType.title.copyWith(color: c.textSecondary),
      )),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(eyebrow, style: SandType.title.copyWith(color: c.text)),
        const SizedBox(height: Space.lg),
        shared == null ? number : SandShared(tag: shared!, child: number),
        if (detail != null || verdict != null) ...[
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.md,
            runSpacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (verdict != null) VerdictChip(verdict!),
              if (detail != null) Text(detail!, style: SignalType.smallNumber.copyWith(color: c.textSecondary)),
            ],
          ),
        ],
        if (story != null) ...[
          const SizedBox(height: Space.lg),
          Text(story!, style: SignalType.body.copyWith(color: c.textSecondary)),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Picture.
// ---------------------------------------------------------------------------

enum LegendMark { line, band, dashed, dot, bar }

class LegendItem {
  const LegendItem(this.label, this.color, [this.mark = LegendMark.line]);
  final String label;
  final Color color;
  final LegendMark mark;
}

/// A chart with its title, legend and readout line. [builder] receives the
/// callback a chart uses to report what is under the finger (null to clear).
class ChartFrame extends StatefulWidget {
  const ChartFrame({super.key, required this.title, required this.builder, this.legend = const [], this.hint});
  final String title;
  final List<LegendItem> legend;
  final Widget Function(ValueChanged<String?> onReadout) builder;

  /// Shown in the readout line when nothing is under the finger.
  final String? hint;

  @override
  State<ChartFrame> createState() => _ChartFrameState();
}

class _ChartFrameState extends State<ChartFrame> {
  String? _readout;

  void _set(String? r) {
    if (r != _readout) setState(() => _readout = r);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.title, style: SignalType.bodyStrong.copyWith(color: c.text)),
        if (widget.legend.isNotEmpty) ...[
          const SizedBox(height: Space.sm),
          Wrap(spacing: Space.lg, runSpacing: 4, children: [for (final l in widget.legend) _Legend(l)]),
        ],
        const SizedBox(height: Space.sm),
        SizedBox(
          height: 18,
          child: AnimatedSwitcher(
            duration: Motion.quick,
            child: Text(
              _readout ?? widget.hint ?? '',
              key: ValueKey(_readout == null),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (_readout == null ? SignalType.caption : SignalType.smallNumber)
                  .copyWith(color: _readout == null ? c.textTertiary : c.text),
            ),
          ),
        ),
        const SizedBox(height: Space.sm),
        widget.builder(_set),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.item);
  final LegendItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final col = item.color;
    final Widget mark = switch (item.mark) {
      LegendMark.line => Container(width: 12, height: 2, color: col),
      LegendMark.dashed => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 4, height: 2, color: col.withValues(alpha: 0.7)),
          const SizedBox(width: 2),
          Container(width: 4, height: 2, color: col.withValues(alpha: 0.7)),
        ]),
      LegendMark.band => Container(
          width: 12, height: 8, decoration: BoxDecoration(color: col.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(2))),
      LegendMark.dot => Container(width: 6, height: 6, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
      LegendMark.bar => Container(width: 4, height: 9, decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(1))),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 5),
        Flexible(child: Text(item.label, overflow: TextOverflow.ellipsis, style: SignalType.caption.copyWith(color: c.textSecondary))),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Detail.
// ---------------------------------------------------------------------------

class Stat {
  const Stat(this.label, this.value, this.color, {this.note, this.verdict});
  final String label;
  final Quantity value;
  final Color color;
  final String? note;
  final Verdict? verdict;
}

/// Stats in a two-column grid of tiles.
class StatGrid extends StatelessWidget {
  const StatGrid(this.stats, {super.key});
  final List<Stat> stats;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    Widget tile(Stat s) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.sm, Space.md),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(Radii.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: SignalType.caption.copyWith(color: c.textSecondary)),
                const SizedBox(height: Space.sm),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(s.value.span(
                    digits: SignalType.bigNumber.copyWith(color: c.text),
                    units: SignalType.caption.copyWith(color: c.textSecondary),
                  )),
                ),
                const SizedBox(height: 4),
                if (s.verdict != null)
                  Text(s.verdict!.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SignalType.caption.copyWith(
                          color: s.verdict!.tone == VerdictTone.good ? c.positive : c.textTertiary))
                else
                  Text(s.note ?? '',
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: SignalType.caption.copyWith(color: c.textTertiary)),
              ],
            ),
          ),
        );
    return Column(
      children: [
        for (var i = 0; i < stats.length; i += 2) ...[
          if (i > 0) const SizedBox(height: Space.sm),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tile(stats[i]),
                const SizedBox(width: Space.sm),
                if (i + 1 < stats.length) tile(stats[i + 1]) else const Spacer(),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One driver of a result: its reading, which way it pushed, and how much.
class DriverRow extends StatelessWidget {
  const DriverRow({super.key, required this.driver, required this.maxWeight, this.first = false});
  final Contributor driver;
  final double maxWeight;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final k = driver;
    final col = switch (k.effect) {
      Effect.raises => c.positive,
      Effect.lowers => c.load,
      Effect.neutral => c.textTertiary,
    };
    final sign = switch (k.effect) {
      Effect.raises => 'raises',
      Effect.lowers => 'lowers',
      Effect.neutral => 'no effect',
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(k.name, style: SignalType.body.copyWith(color: c.text))),
              Text(k.reading, style: SignalType.number.copyWith(color: c.text)),
            ],
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => Stack(
                    children: [
                      Container(height: 4, decoration: BoxDecoration(color: c.hairline, borderRadius: BorderRadius.circular(2))),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: maxWeight == 0 ? 0 : k.weight / maxWeight),
                        duration: Motion.still(context) ? Duration.zero : Motion.draw,
                        curve: Motion.drawCurve,
                        builder: (context, v, _) => Container(
                          height: 4,
                          width: box.maxWidth * v,
                          decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(2)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: Space.md),
              SizedBox(width: 64, child: Text(sign, textAlign: TextAlign.right, style: SignalType.caption.copyWith(color: col))),
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(k.explanation, style: SignalType.caption.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}

/// "How it's calculated", collapsed until tapped.
class MethodDisclosure extends StatefulWidget {
  const MethodDisclosure(this.note, {super.key});
  final MethodNote note;

  @override
  State<MethodDisclosure> createState() => _MethodDisclosureState();
}

class _MethodDisclosureState extends State<MethodDisclosure> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: Space.xxl),
        Pressable(
          onTap: () => setState(() => _open = !_open),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: Space.md),
            child: Row(
              children: [
                Flexible(
                  flex: 2,
                  child: Text('How it\'s calculated',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: SignalType.bodyStrong.copyWith(color: c.textSecondary)),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(widget.note.confidence,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SignalType.caption.copyWith(color: c.textTertiary)),
                ),
                const SizedBox(width: Space.sm),
                AnimatedRotation(
                  turns: _open ? 0.25 : 0,
                  duration: Motion.quick,
                  child: SandIcon(SandIcons.forward, size: 14, color: c.textTertiary),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: Motion.base,
          curve: Motion.settle,
          alignment: Alignment.topCenter,
          child: _open ? MethodFooter(widget.note, compact: true) : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// A screen of the Readings language: back link, Measured/Estimate tag, and
/// pull to sync like the tabs.
class ReadingPage extends StatelessWidget {
  const ReadingPage({super.key, required this.children, this.estimate = false});
  final List<Widget> children;
  final bool estimate;

  @override
  Widget build(BuildContext context) => SignalPage(
        leading: const BackLink(),
        trailing: estimate ? const EstimateTag() : const MeasuredTag(),
        onRefresh: pullToSync,
        children: children,
      );
}
