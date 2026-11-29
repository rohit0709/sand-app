// Parts of the BJJ live session: setup, rest log, recap, drilled moves, tweaks.
// Spec: docs/design/bjj-session.md (§2, §3, §5, §7–§9, §11, §12). Parts only
// draw what they are given and report taps; state, timers and the tap cycle
// (1 → ×2 → clear) live on the screens. Motion is skipped under Reduce Motion.
//
// Conventions shared by the callbacks:
//  - rounds are 0-based in `satOut`, `next`, `selected` and `RoundStrip.rounds`;
//  - `by` is 'me' for subs you got and 'them' for subs you were caught in;
//  - `place` is 'top', 'even' or 'bottom'.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'components.dart';
import 'sand_icons.dart';
import 'sand_motion.dart';
import 'signal.dart';

bool _still(BuildContext context) => Motion.still(context);

TextStyle _num(BuildContext context, double size, {double weight = 500, Color? color, double tracking = 0}) =>
    SignalType.number.copyWith(
      fontSize: size,
      height: 1.1,
      letterSpacing: tracking,
      fontWeight: weight >= 500 ? FontWeight.w500 : FontWeight.w400,
      fontVariations: [FontVariation('wght', weight)],
      color: color ?? context.signal.text,
    );

String _clock(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// "1 minute 30 seconds", for VoiceOver.
String _spoken(int seconds) {
  final m = seconds ~/ 60, s = seconds % 60;
  final parts = [
    if (m > 0) '$m ${m == 1 ? 'minute' : 'minutes'}',
    if (s > 0) '$s seconds',
  ];
  return parts.join(' ');
}

String _countText(int? count) => count == null ? '∞' : '$count';

/// Minutes of rounds and rests in a plan; null for an open count.
int? planMinutes(int? count, int roundSec, int restSec) =>
    count == null ? null : ((count * roundSec + (count - 1) * restSec) / 60).round();

Color _tint(Color c, double a) => c.withValues(alpha: a);

// ─────────────────────────────────────────────────────────────── Shared bits

/// A tile with a label: the one shape behind chips, effort buttons and part
/// tiles. A tap target of at least 44 × 44 around the visual.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
    this.height = 48,
    this.radius = 14,
    this.semantics,
    this.sub,
    this.pop = false,
    this.style,
  });
  final String label;
  final bool selected;

  /// Text and border colour when selected; the fill is this at a low alpha.
  final Color color;
  final VoidCallback? onTap;
  final double height, radius;
  final String? semantics, sub;
  final bool pop;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final fg = selected ? color : c.textSecondary;
    final body = AnimatedContainer(
      duration: _still(context) ? Duration.zero : Motion.quick,
      height: height,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: selected ? _tint(color, 0.16) : c.surfaceRaised,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: selected ? _tint(color, 0.5) : Colors.transparent),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, style: (style ?? SignalType.label).copyWith(color: fg)),
          ),
          if (sub != null)
            Text(
              sub!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SignalType.caption.copyWith(color: selected ? color : c.textTertiary),
            ),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: semantics ?? label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: pop ? _Pop(on: selected, child: body) : body,
        ),
      ),
    );
  }
}

/// §11: a tile that just became selected pops (1 → 1.06 → 1, 160 ms).
class _Pop extends StatefulWidget {
  const _Pop({required this.on, required this.child});
  final bool on;
  final Widget child;
  @override
  State<_Pop> createState() => _PopState();
}

class _PopState extends State<_Pop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Motion.quick);

  @override
  void didUpdateWidget(_Pop old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on && !_still(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.06), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.06, end: 1.0), weight: 1),
    ]).animate(_c),
    child: widget.child,
  );
}

/// §2: sat-out rounds are hatched, 45°, 2 pt on and 4 pt off.
class _Hatch extends CustomPainter {
  _Hatch(this.color, this.radius);
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    // Lines 6 pt apart along the axis, so 2 pt on and 4 pt off across the stripes.
    final step = 6 * math.sqrt2;
    for (var x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(_Hatch old) => old.color != color || old.radius != radius;
}

class _Ring extends CustomPainter {
  _Ring({required this.progress, required this.stroke, required this.track, required this.color});
  final double progress, stroke;
  final Color track, color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: r);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(rect.center, r, p..color = track);
    final t = progress.clamp(0.0, 1.0);
    if (t > 0) canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * t, false, p..color = color);
  }

  @override
  bool shouldRepaint(_Ring old) => old.progress != progress || old.color != color || old.track != track;
}

class _Dashed extends CustomPainter {
  _Dashed(this.color, this.radius);
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashed old) => old.color != color;
}

// ─────────────────────────────────────────────────────────────── §3.2 Hero

/// "6 × 5:00" with the rest and the total under it. A null [count] is open.
class RoundPlanHero extends StatelessWidget {
  const RoundPlanHero({super.key, this.count, required this.roundSec, required this.restSec});
  final int? count;
  final int roundSec, restSec;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final minutes = planMinutes(count, roundSec, restSec);
    final sub = count == null ? '${_clock(restSec)} rest · until you stop' : '${_clock(restSec)} rest · $minutes min of rounds';
    final big = _num(context, 76, weight: 200, tracking: -2);
    return Semantics(
      label: count == null
          ? 'Open rounds of ${_spoken(roundSec)}, ${_spoken(restSec)} rest, until you stop'
          : '$count rounds of ${_spoken(roundSec)}, ${_spoken(restSec)} rest, $minutes minutes',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('ROUNDS', style: SignalType.caption.copyWith(fontSize: 11, letterSpacing: 2.6, color: c.textTertiary)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: _countText(count), style: big),
                  TextSpan(
                    text: ' × ',
                    style: _num(context, 34, weight: 200, color: c.textTertiary),
                  ),
                  TextSpan(text: _clock(roundSec), style: big),
                ],
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(sub, style: SignalType.label.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── §3.3 Timeline

/// The plan drawn to scale: ember rounds, sage rests.
class RoundTimeline extends StatelessWidget {
  const RoundTimeline({super.key, this.count, required this.roundSec, required this.restSec, required this.endsText});
  final int? count;
  final int roundSec, restSec;

  /// Right-hand caption, e.g. "done about 19:17".
  final String endsText;

  /// Blocks drawn for an open count, the ones after [_openSolid] faded.
  static const _openShown = 6, _openSolid = 4;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final n = count ?? _openShown;
    return Semantics(
      label: 'Timeline of ${count ?? 'open'} rounds. Start on the buzzer, $endsText',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 22,
            child: LayoutBuilder(
              builder: (context, box) {
                const restBar = 6.0;
                final gaps = n - 1;
                final total = n * roundSec + gaps * restSec;
                // Rests are to scale but never thinner than 3 pt.
                final restW = math.max(3.0, restSec * (box.maxWidth / total));
                final roundW = (box.maxWidth - gaps * restW) / n;
                return Row(
                  children: [
                    for (var i = 0; i < n; i++) ...[
                      Container(
                        key: ValueKey('timeline-round-$i'),
                        width: roundW,
                        decoration: BoxDecoration(
                          color: count == null && i >= _openSolid ? _tint(c.strain, 0.25) : c.strain,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      if (i < n - 1)
                        Container(
                          width: restW,
                          height: restBar,
                          decoration: BoxDecoration(color: c.recovery, borderRadius: BorderRadius.circular(3)),
                        ),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Start on the buzzer', style: SignalType.axis.copyWith(color: c.textTertiary)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(endsText, maxLines: 1, overflow: TextOverflow.ellipsis, style: SignalType.axis.copyWith(color: c.textTertiary)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── §3.4 Wheels

/// Round counts for the wheel; null is open (∞).
const List<int?> kRoundCounts = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, null];

/// Round lengths in seconds: 2:00 … 8:00 and 10:00.
const List<int> kRoundLengths = [120, 180, 240, 300, 360, 420, 480, 600];

/// Rest lengths in seconds.
const List<int> kRestLengths = [15, 30, 45, 60, 90, 120, 180];

typedef RoundPlan = ({int? count, int roundSec, int restSec});

/// Three snapping wheels on one highlight band: ROUNDS, EACH, REST.
class PlanWheels extends StatefulWidget {
  const PlanWheels({super.key, this.count, required this.roundSec, required this.restSec, required this.onChanged});
  final int? count;
  final int roundSec, restSec;
  final ValueChanged<RoundPlan> onChanged;

  @override
  State<PlanWheels> createState() => _PlanWheelsState();
}

int _nearest<T>(List<T> list, T v, num Function(T) key) {
  var best = 0;
  for (var i = 1; i < list.length; i++) {
    if ((key(list[i]) - key(v)).abs() < (key(list[best]) - key(v)).abs()) best = i;
  }
  return best;
}

int _countIndex(int? count) => count == null ? kRoundCounts.length - 1 : kRoundCounts.indexOf(count).clamp(0, kRoundCounts.length - 1);

class _PlanWheelsState extends State<PlanWheels> {
  static const _extent = 40.0;
  late int _c = _countIndex(widget.count);
  late int _r = _nearest<int>(kRoundLengths, widget.roundSec, (v) => v);
  late int _s = _nearest<int>(kRestLengths, widget.restSec, (v) => v);

  void _emit() => widget.onChanged((count: kRoundCounts[_c], roundSec: kRoundLengths[_r], restSec: kRestLengths[_s]));

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Container(
      height: 236,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(Radii.xl), boxShadow: c.cardShadows()),
      child: Column(
        children: [
          Row(
            children: [
              for (final l in const ['ROUNDS', 'EACH', 'REST'])
                Expanded(
                  child: Center(
                    child: Text(l, style: SignalType.caption.copyWith(fontSize: 11, letterSpacing: 2, color: c.textTertiary)),
                  ),
                ),
            ],
          ),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // One band behind the centre row, across all three columns.
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: c.surfaceRaised,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.hairline),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _Wheel(
                        key: const ValueKey('wheel-count'),
                        label: 'Rounds',
                        index: _countIndex(widget.count),
                        length: kRoundCounts.length,
                        text: (i) => _countText(kRoundCounts[i]),
                        spoken: (i) => kRoundCounts[i] == null ? 'open' : '${kRoundCounts[i]} rounds',
                        onIndex: (i) {
                          _c = i;
                          _emit();
                        },
                      ),
                    ),
                    Expanded(
                      child: _Wheel(
                        key: const ValueKey('wheel-round'),
                        label: 'Each round',
                        index: _nearest<int>(kRoundLengths, widget.roundSec, (v) => v),
                        length: kRoundLengths.length,
                        text: (i) => _clock(kRoundLengths[i]),
                        spoken: (i) => _spoken(kRoundLengths[i]),
                        onIndex: (i) {
                          _r = i;
                          _emit();
                        },
                      ),
                    ),
                    Expanded(
                      child: _Wheel(
                        key: const ValueKey('wheel-rest'),
                        label: 'Rest',
                        index: _nearest<int>(kRestLengths, widget.restSec, (v) => v),
                        length: kRestLengths.length,
                        text: (i) => _clock(kRestLengths[i]),
                        spoken: (i) => _spoken(kRestLengths[i]),
                        onIndex: (i) {
                          _s = i;
                          _emit();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Wheel extends StatefulWidget {
  const _Wheel({
    super.key,
    required this.label,
    required this.index,
    required this.length,
    required this.text,
    required this.spoken,
    required this.onIndex,
  });
  final String label;
  final int index, length;
  final String Function(int) text, spoken;
  final ValueChanged<int> onIndex;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  late final FixedExtentScrollController _ctl = FixedExtentScrollController(initialItem: widget.index);
  late int _shown = widget.index;
  bool _moving = false;

  @override
  void initState() {
    super.initState();
    _ctl.addListener(_repaint);
  }

  void _repaint() => setState(() {});

  @override
  void didUpdateWidget(_Wheel old) {
    super.didUpdateWidget(old);
    // A preset or the parent changed the plan: move the wheel there, quietly.
    if (widget.index != _shown && _ctl.hasClients) _go(widget.index, quiet: true);
  }

  Future<void> _go(int i, {bool quiet = false}) async {
    final target = i.clamp(0, widget.length - 1);
    if (quiet) _moving = true;
    _shown = target;
    if (_still(context)) {
      _ctl.jumpToItem(target);
    } else {
      await _ctl.animateToItem(target, duration: Motion.base, curve: Motion.move);
    }
    _moving = false;
  }

  @override
  void dispose() {
    _ctl.removeListener(_repaint);
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final pos = _ctl.hasClients && _ctl.position.hasPixels ? _ctl.offset / _PlanWheelsState._extent : widget.index.toDouble();
    TextStyle style(double d) {
      // d = distance from the centre in items: 0 centre, 1 neighbour, 2+ outer.
      if (d < 1) {
        return _num(context, 30 - 10 * d, weight: 400 - 100 * d, color: Color.lerp(c.text, c.textTertiary, d));
      }
      final t = (d - 1).clamp(0.0, 1.0);
      return _num(context, 20 - 3 * t, weight: 300, color: Color.lerp(c.textTertiary, c.hairlineStrong, t));
    }

    return Semantics(
      container: true,
      label: widget.label,
      value: widget.spoken(_shown),
      increasedValue: widget.spoken(math.min(_shown + 1, widget.length - 1)),
      decreasedValue: widget.spoken(math.max(_shown - 1, 0)),
      onIncrease: _shown + 1 < widget.length ? () => _go(_shown + 1) : null,
      onDecrease: _shown > 0 ? () => _go(_shown - 1) : null,
      excludeSemantics: true,
      child: ListWheelScrollView.useDelegate(
        controller: _ctl,
        itemExtent: _PlanWheelsState._extent,
        physics: const FixedExtentScrollPhysics(),
        perspective: 0.002,
        overAndUnderCenterOpacity: 1,
        onSelectedItemChanged: (i) {
          Feel.choose();
          _shown = i;
          if (!_moving) widget.onIndex(i);
        },
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: widget.length,
          builder: (_, i) => Center(
            child: Text(widget.text(i), maxLines: 1, style: style((i - pos).abs())),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── §3.5 Presets

/// Three plan tiles; the one matching [current] is ember.
class PlanPresets extends StatelessWidget {
  const PlanPresets({super.key, required this.presets, required this.current, required this.onPick});
  final List<({String name, int? count, int roundSec, int restSec})> presets;
  final RoundPlan current;
  final ValueChanged<RoundPlan> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Row(
      children: [
        for (final (i, p) in presets.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Builder(
              builder: (context) {
                final on = p.count == current.count && p.roundSec == current.roundSec && p.restSec == current.restSec;
                final plan = '${_countText(p.count)} × ${_clock(p.roundSec)} · ${_clock(p.restSec)}';
                return Semantics(
                  button: true,
                  selected: on,
                  label: '${p.name}, $plan',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onPick((count: p.count, roundSec: p.roundSec, restSec: p.restSec)),
                    child: AnimatedContainer(
                      duration: _still(context) ? Duration.zero : Motion.quick,
                      height: 56,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: on ? _tint(c.strain, 0.14) : c.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: on ? c.strain : c.hairline),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SignalType.overline.copyWith(color: on ? c.strain : c.textSecondary),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(plan, maxLines: 1, style: SignalType.smallNumber.copyWith(color: c.textTertiary)),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────── §3.6 Goal

/// "To beat today" over the goal text, with Change on the right.
class GoalLine extends StatelessWidget {
  const GoalLine({super.key, required this.text, required this.onChange});
  final String text;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.only(left: 16),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: c.hairline)),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('To beat today', style: SignalType.caption.copyWith(fontSize: 12, color: c.textTertiary)),
                  Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: SignalType.label.copyWith(color: c.text)),
                ],
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Change goal',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onChange,
              child: Container(
                constraints: const BoxConstraints(minWidth: 72, minHeight: 56),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Change', style: SignalType.overline.copyWith(color: c.sand)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── §3.7 Start

/// "Start round 1": 64 tall, ember, with a slow 2.4 s glow.
class StartRoundsButton extends StatefulWidget {
  const StartRoundsButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  State<StartRoundsButton> createState() => _StartRoundsButtonState();
}

class _StartRoundsButtonState extends State<StartRoundsButton> {
  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: 'Start round 1',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: SandBreathe.value(
              period: const Duration(milliseconds: 2400),
              builder: (_, g, child) {
                return Container(
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.strain,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(color: _tint(c.strain, 0.18 + 0.30 * g), blurRadius: 14 + 18 * g, spreadRadius: 2 * g),
                    ],
                  ),
                  child: child,
                );
              },
              child: Text(
                'Start round 1',
                style: SignalType.title.copyWith(fontSize: 18, fontWeight: FontWeight.w500, fontVariations: const [FontVariation('wght', 600)], color: c.canvas),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text('The strap buzzes at every start and end', style: SignalType.caption.copyWith(color: c.textTertiary)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────── §5.2 Segments

/// One segment per planned round: done, next, to come, or sat out.
class RoundSegments extends StatelessWidget {
  const RoundSegments({super.key, required this.planned, required this.done, this.satOut = const {}, this.next});
  final int planned, done;

  /// 0-based rounds sat out.
  final Set<int> satOut;

  /// 0-based round that comes next.
  final int? next;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Semantics(
      label: '$done of $planned rounds done${satOut.isEmpty ? '' : ', ${satOut.length} sat out'}',
      excludeSemantics: true,
      child: SizedBox(
        height: 8,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < planned; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: satOut.contains(i)
                    ? CustomPaint(painter: _Hatch(c.hairlineStrong, 4))
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: i < done
                              ? c.sand
                              : i == next
                              ? _tint(c.sand, 0.45)
                              : c.hairline,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── §5.3 Ring

/// The 104 pt ring: ember in a round, sage in rest.
class PhaseRing extends StatelessWidget {
  const PhaseRing({super.key, required this.secondsLeft, required this.secondsTotal, required this.rest, required this.caption});
  final int secondsLeft, secondsTotal;
  final bool rest;

  /// "rest left" or "left".
  final String caption;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final progress = secondsTotal <= 0 ? 0.0 : secondsLeft / secondsTotal;
    return Semantics(
      label: '${rest ? 'Rest' : 'Round'}, ${_spoken(secondsLeft < 0 ? 0 : secondsLeft)} $caption',
      excludeSemantics: true,
      child: SizedBox(
        width: 104,
        height: 104,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _Ring(progress: progress, stroke: 7, track: c.hairline, color: rest ? c.recovery : c.strain),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_clock(secondsLeft), style: _num(context, 30)),
                    Text(caption, style: SignalType.caption.copyWith(color: c.textSecondary)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── §5.4 Rest log

/// The "Log round n" card: subs, where you spent it, how hard.
class RestLog extends StatelessWidget {
  const RestLog({
    super.key,
    required this.round,
    required this.usualGot,
    required this.usualCaught,
    this.got = const {},
    this.caught = const {},
    this.noSubs = false,
    this.place,
    this.effort,
    required this.onSub,
    required this.onNoSubs,
    required this.onPlace,
    required this.onEffort,
  });

  /// 1-based, as shown.
  final int round;
  final List<String> usualGot, usualCaught;

  /// How many times each sub was tapped.
  final Map<String, int> got, caught;
  final bool noSubs;

  /// 'top', 'even' or 'bottom'.
  final String? place;
  final int? effort;
  final void Function(String by, String name) onSub;
  final VoidCallback onNoSubs;
  final ValueChanged<String> onPlace;
  final ValueChanged<int> onEffort;

  static const _places = ['top', 'even', 'bottom'];
  static const _efforts = [(4, 'Easy'), (7, 'Hard'), (9, 'All out')];

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final hasSubs = noSubs || got.isNotEmpty || caught.isNotEmpty;
    final left = [
      if (!hasSubs) 'subs',
      if (place == null) 'top or bottom',
      if (effort == null) 'effort',
    ];
    final logged = left.isEmpty;

    Widget label(String t) => Text(t, style: SignalType.caption.copyWith(color: c.textTertiary));

    Widget grid(String by, List<String> usual, Map<String, int> counts, Color color) => Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: i < usual.length
                ? _Choice(
                    label: (counts[usual[i]] ?? 0) >= 2 ? '${usual[i]} ×${counts[usual[i]]}' : usual[i],
                    semantics: '${by == 'me' ? 'Got' : 'Caught in'} ${usual[i]}${(counts[usual[i]] ?? 0) > 0 ? ', ${counts[usual[i]]} times' : ''}',
                    selected: (counts[usual[i]] ?? 0) > 0,
                    color: color,
                    pop: true,
                    style: SignalType.overline,
                    onTap: () => onSub(by, usual[i]),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(Radii.lg), boxShadow: c.cardShadows()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Log round $round', style: SignalType.title.copyWith(color: c.text)),
              const SizedBox(width: 8),
              Expanded(
                child: AnimatedSwitcher(
                  duration: _still(context) ? Duration.zero : Motion.base,
                  child: Text(
                    logged ? '✓ logged' : 'left: ${left.join(', ')}',
                    key: ValueKey(logged),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SignalType.caption.copyWith(color: logged ? c.recovery : c.textTertiary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: label('You got')),
              SizedBox(
                width: 96,
                child: _Choice(
                  label: 'No subs',
                  selected: noSubs,
                  color: c.recovery,
                  height: 44,
                  radius: 22,
                  style: SignalType.overline,
                  onTap: onNoSubs,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          grid('me', usualGot, got, c.sand),
          const SizedBox(height: 12),
          label('Caught in'),
          const SizedBox(height: 6),
          grid('them', usualCaught, caught, c.strain),
          const SizedBox(height: 16),
          label('Where you spent it'),
          const SizedBox(height: 6),
          Segmented(
            expand: true,
            options: const ['Mostly top', 'Even', 'Mostly bottom'],
            index: place == null ? -1 : _places.indexOf(place!),
            onChanged: (i) => onPlace(_places[i]),
          ),
          const SizedBox(height: 16),
          label('How hard'),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final (i, e) in _efforts.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _Choice(
                    label: e.$2,
                    semantics: '${e.$2}, effort ${e.$1}',
                    selected: effort == e.$1,
                    color: switch (i) {
                      0 => c.text,
                      1 => c.sand,
                      _ => c.strain,
                    },
                    height: 52,
                    onTap: () => onEffort(e.$1),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── §7 Strip

/// One block per round drawn to scale over the rounds' time. Times are
/// seconds on any common clock; only the differences matter.
class RoundStrip extends StatelessWidget {
  const RoundStrip({super.key, required this.rounds, required this.selected, required this.onPick});
  final List<({int start, int end, bool satOut, bool logged})> rounds;
  final int selected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    if (rounds.isEmpty) return const SizedBox(height: 48);
    final t0 = rounds.first.start;
    final span = math.max(1, rounds.last.end - t0);
    return SizedBox(
      height: 48,
      child: LayoutBuilder(
        builder: (context, box) {
          final k = box.maxWidth / span;
          return Stack(
            children: [
              for (final (i, r) in rounds.indexed)
                Positioned(
                  left: (r.start - t0) * k,
                  width: (r.end - r.start) * k,
                  top: 0,
                  bottom: 0,
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    label: 'Round ${i + 1}${r.satOut ? ', sat out' : r.logged ? ', logged' : ', not logged'}',
                    excludeSemantics: true,
                    child: GestureDetector(
                      key: ValueKey('round-strip-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onPick(i),
                      child: r.satOut
                          ? CustomPaint(painter: _Hatch(c.hairlineStrong, 10))
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                color: i == selected
                                    ? c.sand
                                    : r.logged
                                    ? _tint(c.sand, 0.40)
                                    : _tint(c.sand, 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  '${i + 1}',
                                  style: _num(context, 15, color: i == selected ? c.canvas : c.text),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── §7 Effort

/// 4 to 10, seven buttons. 9 and 10 are ember, the rest sand.
class EffortRow extends StatelessWidget {
  const EffortRow({super.key, this.value, required this.onPick, this.from = 4});
  final int? value;

  /// The first choice; a round starts at 4, a whole session at 0.
  final int from;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Row(
      children: [
        for (var v = from; v <= 10; v++) ...[
          if (v > from) const SizedBox(width: 3),
          Expanded(
            child: _Choice(
              label: '$v',
              semantics: 'Effort $v',
              selected: value == v,
              color: v >= 9 ? c.strain : c.sand,
              height: 52,
              radius: 12,
              style: _num(context, 17),
              onTap: () => onPick(v),
            ),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────── §7 Sub chips

/// Subs of one round as removable chips, plus the two ways to add one.
class SubChips extends StatefulWidget {
  const SubChips({
    super.key,
    required this.subs,
    required this.usualGot,
    required this.usualCaught,
    required this.onAdd,
    required this.onRemove,
    required this.onAll,
  });

  /// `by` is 'me' (you got it) or 'them' (you were caught).
  final List<({String by, String name})> subs;
  final List<String> usualGot, usualCaught;
  final void Function(String by, String name) onAdd;
  final ValueChanged<int> onRemove;
  final ValueChanged<String> onAll;

  @override
  State<SubChips> createState() => _SubChipsState();
}

class _SubChipsState extends State<SubChips> {
  String? _open;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    Widget chip(String text, Color color, VoidCallback onTap, {bool solid = true, String? semantics, Key? key}) => Semantics(
      button: true,
      label: semantics ?? text,
      excludeSemantics: true,
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: solid ? _tint(color, 0.16) : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: solid ? Colors.transparent : c.hairlineStrong),
              ),
              child: Text(text, style: SignalType.overline.copyWith(color: solid ? color : c.textSecondary)),
            ),
          ),
        ),
      ),
    );

    final usual = _open == 'me' ? widget.usualGot : widget.usualCaught;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.subs.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('none · nothing to tap', style: SignalType.label.copyWith(color: c.textTertiary)),
          ),
        Wrap(
          spacing: 8,
          children: [
            for (final (i, s) in widget.subs.indexed)
              chip(
                '${s.by == 'me' ? 'Got' : 'Caught'} · ${s.name} ×',
                s.by == 'me' ? c.sand : c.strain,
                () => widget.onRemove(i),
                semantics: 'Remove ${s.by == 'me' ? 'got' : 'caught'} ${s.name}',
              ),
            chip('+ I got one', c.sand, () => setState(() => _open = _open == 'me' ? null : 'me'), solid: false),
            chip('+ Got caught', c.strain, () => setState(() => _open = _open == 'them' ? null : 'them'), solid: false),
          ],
        ),
        if (_open != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: 8,
              children: [
                for (final u in usual)
                  chip(
                    u,
                    _open == 'me' ? c.sand : c.strain,
                    () {
                      final by = _open!;
                      setState(() => _open = null);
                      widget.onAdd(by, u);
                    },
                    semantics: '${_open == 'me' ? 'Got' : 'Caught in'} $u',
                  ),
                chip('All subs…', c.textSecondary, () {
                  final by = _open!;
                  setState(() => _open = null);
                  widget.onAll(by);
                }, solid: false),
              ],
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────── §8 Move picker

/// The positions of the drilled-moves grid.
const List<String> kPositions = ['Guard', 'Half guard', 'Mount', 'Side', 'Back', 'Turtle', 'Standing', 'Legs'];

/// Position grid, today's picks, and the moves of one position.
class MovePicker extends StatelessWidget {
  const MovePicker({
    super.key,
    required this.position,
    required this.moves,
    required this.picked,
    required this.onPosition,
    required this.onToggle,
    required this.onNew,
  });

  /// The open position, one of [kPositions].
  final String position;

  /// Your moves per position, each with a "drilled 4 times" note.
  final Map<String, List<({String name, String note})>> moves;

  /// Names of every move picked today, across positions.
  final Set<String> picked;
  final ValueChanged<String> onPosition;
  final ValueChanged<String> onToggle;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    bool has(String p) => (moves[p] ?? const []).any((m) => picked.contains(m.name));
    final list = moves[position] ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Today row.
        Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20), boxShadow: c.cardShadows()),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Today', style: SignalType.caption.copyWith(color: c.textTertiary)),
              if (picked.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text('Nothing picked yet', style: SignalType.label.copyWith(color: c.textTertiary)),
                )
              else
                Wrap(
                  spacing: 8,
                  children: [
                    for (final m in picked)
                      Semantics(
                        button: true,
                        label: 'Remove $m',
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onToggle(m),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 44),
                            child: Center(
                              widthFactor: 1,
                              child: Container(
                                height: 34,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: _tint(c.sand, 0.18), borderRadius: BorderRadius.circular(17)),
                                child: Text('$m ×', style: SignalType.overline.copyWith(color: c.sand)),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Position grid: 4 columns × 2 rows, 48 tall.
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final p = kPositions[row * 4 + i];
                      final on = p == position;
                      final withPicks = has(p);
                      return Semantics(
                        button: true,
                        selected: on,
                        label: withPicks ? '$p, has picks' : p,
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onPosition(p),
                          child: AnimatedContainer(
                            duration: _still(context) ? Duration.zero : Motion.quick,
                            height: 48,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: on ? _tint(c.sand, 0.16) : c.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: on ? c.sand : c.hairline),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(p, maxLines: 1, style: SignalType.overline.copyWith(color: withPicks || on ? c.sand : c.textSecondary)),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(Radii.lg), boxShadow: c.cardShadows()),
          child: Column(
            children: [
              for (final m in list)
                Builder(
                  builder: (context) {
                    final on = picked.contains(m.name);
                    return Semantics(
                      button: true,
                      checked: on,
                      label: '${m.name}, ${m.note}',
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onToggle(m.name),
                        child: Container(
                          height: 58,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              AnimatedContainer(
                                duration: _still(context) ? Duration.zero : Motion.quick,
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: on ? c.sand : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: on ? c.sand : c.hairlineStrong, width: 1.5),
                                ),
                                child: on ? SandIcon(SandIcons.checkHeavy, size: 18, color: c.canvas) : null,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: SignalType.body.copyWith(color: c.text)),
                                    Text(m.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: SignalType.caption.copyWith(color: c.textTertiary)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Semantics(
                  button: true,
                  label: 'New move',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onNew,
                    child: CustomPaint(
                      painter: _Dashed(c.hairlineStrong, 16),
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        child: Text('+ New move', style: SignalType.overline.copyWith(color: c.sand)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────── §9 Tweaks

/// The body parts that can hurt, and whether each has a side.
const List<({String name, bool sided})> kTweakParts = [
  (name: 'Fingers', sided: true),
  (name: 'Neck', sided: false),
  (name: 'Shoulder', sided: true),
  (name: 'Elbow', sided: true),
  (name: 'Ribs', sided: true),
  (name: 'Lower back', sided: false),
  (name: 'Knee', sided: true),
  (name: 'Ankle', sided: true),
];

/// "Nothing hurts" and a 2-column grid of parts. A part is hurt when its
/// value in [hurt] is not null: 'Right', 'Left' or 'Both' for sided parts,
/// any text for the others. The caller cycles the side on each [onToggle].
class TweakTiles extends StatelessWidget {
  const TweakTiles({super.key, required this.hurt, required this.onToggle, required this.onNone, this.nothingHurts = false});
  final Map<String, String?> hurt;
  final ValueChanged<String> onToggle;
  final VoidCallback onNone;

  /// True once "Nothing hurts" was chosen.
  final bool nothingHurts;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _Choice(
          label: 'Nothing hurts',
          selected: nothingHurts,
          color: c.recovery,
          height: 56,
          radius: 18,
          style: SignalType.bodyStrong,
          onTap: onNone,
        ),
        const SizedBox(height: 8),
        for (var row = 0; row < kTweakParts.length; row += 2) ...[
          if (row > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (var i = row; i < row + 2; i++) ...[
                if (i > row) const SizedBox(width: 8),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final part = kTweakParts[i];
                      final side = hurt[part.name];
                      final on = side != null;
                      return _Choice(
                        label: part.name,
                        sub: part.sided ? (on ? side : 'Tap to choose') : (on ? 'Hurts' : 'Tap if it hurts'),
                        semantics: on ? '${part.name}, ${part.sided ? side : 'hurts'}' : part.name,
                        selected: on,
                        color: c.strain,
                        height: 64,
                        radius: 16,
                        style: SignalType.bodyStrong,
                        onTap: () => onToggle(part.name),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
