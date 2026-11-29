// The strap as a thing you can see: its battery ring, on the avatar (44) and
// the You page's Strap card (64) (docs/design/you-page.md §4). These parts
// take finished strings and colours; the page decides the state.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'sand_ui.dart';
import 'signal.dart';
import 'sand_icons.dart';

/// A ring holding [child]: filled to [fraction] in [color], [dashed] when
/// there is no strap yet, a slow [sweep] while looking for one (live, so it
/// loops; it stands still under Reduce Motion). No [fraction]: the empty track.
class BatteryRing extends StatefulWidget {
  const BatteryRing({super.key, this.fraction, required this.color, this.size = 44, this.child, this.dashed = false, this.sweep = false});
  final double? fraction;
  final Color color;
  final double size;
  final Widget? child;
  final bool dashed;
  final bool sweep;

  @override
  State<BatteryRing> createState() => _BatteryRingState();
}

class _BatteryRingState extends State<BatteryRing> with SingleTickerProviderStateMixin {
  static const _lap = Duration(milliseconds: 2400);
  late final _turn = AnimationController(vsync: this, duration: _lap);

  void _run() {
    if (widget.sweep && !Motion.still(context)) {
      if (!_turn.isAnimating) _turn.repeat();
    } else {
      _turn.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(BatteryRing old) {
    super.didUpdateWidget(old);
    _run();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _turn,
        child: Center(child: widget.child),
        builder: (context, child) => CustomPaint(
          painter: _BatteryPainter(
            fraction: widget.fraction,
            color: widget.color,
            track: c.hairlineStrong,
            dashed: widget.dashed,
            sweep: widget.sweep ? _turn.value : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _BatteryPainter extends CustomPainter {
  _BatteryPainter({required this.fraction, required this.color, required this.track, required this.dashed, required this.sweep});
  final double? fraction;
  final Color color, track;
  final bool dashed;
  final double? sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 2.5 / 44;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - stroke);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    if (dashed) {
      const dashes = 16;
      for (var i = 0; i < dashes; i++) {
        canvas.drawArc(rect, 2 * math.pi * i / dashes, math.pi / dashes, false, p..color = track);
      }
      return;
    }
    canvas.drawArc(rect, 0, 2 * math.pi, false, p..color = track);
    final at = sweep;
    if (at != null) {
      canvas.drawArc(rect, 2 * math.pi * at - math.pi / 2, math.pi / 2, false, p..color = color);
    } else if ((fraction ?? 0) > 0) {
      canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * fraction!.clamp(0, 1), false, p..color = color);
    }
  }

  @override
  bool shouldRepaint(_BatteryPainter o) =>
      o.fraction != fraction || o.color != color || o.track != track || o.dashed != dashed || o.sweep != sweep;
}

/// The lead block of You: the ring, the model, two lines of state. [rim] only
/// when it asks for something; [below] holds a thin progress bar; [action] is
/// a button under the words. The whole card opens the Strap page.
class StrapCard extends StatelessWidget {
  const StrapCard({
    super.key,
    this.ring,
    required this.title,
    required this.line1,
    this.line2,
    this.below,
    this.rim,
    this.action,
    this.onAction,
    this.onTap,
  });
  /// None on the web build, where there is no strap to show.
  final Widget? ring;
  final String title;
  final String line1;
  final String? line2;
  final Widget? below;
  final Color? rim;
  final String? action;
  final VoidCallback? onAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Semantics(
      button: onTap != null,
      container: true,
      child: SandCard(
        rim: rim,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (ring != null) ...[ring!, const SizedBox(width: Gap.s16)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: SandType.headline.copyWith(color: c.text)),
                      Text(line1, style: SandType.subhead.copyWith(color: c.textSecondary)),
                      if (line2 != null) Text(line2!, style: SandType.footnote.copyWith(color: c.textTertiary)),
                      if (below != null) ...[const SizedBox(height: Gap.s8), below!],
                    ],
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: Gap.s8),
                  SandIcon(SandIcons.forward, size: 18, color: c.textTertiary),
                ],
              ],
            ),
            if (action != null) ...[
              const SizedBox(height: Gap.s16),
              SandButton(action!, color: c.sand, height: 44, onTap: onAction),
            ],
          ],
        ),
      ),
    );
  }
}
