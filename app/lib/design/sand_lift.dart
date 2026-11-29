// Parts of the live strength screen: look, tap, lift, tap, next.
// Spec: docs/design/session-logging.md (§1, §2, §4–§7, §10). Parts only draw
// what they are given; timers and wiring live on the session screen.
// Motion is skipped under Reduce Motion, and state changes stay.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'sand_motion.dart';
import 'signal.dart';
import 'sand_icons.dart';

bool _still(BuildContext context) => Motion.still(context);

// Agreed in session-logging.md §7 and kept as they are (motion.md §6).
const _pulseTime = Duration(milliseconds: 1100);
const _checkTime = Duration(milliseconds: 550);
const _popTime = Duration(milliseconds: 420);
const _glowTime = Duration(milliseconds: 1600);
const _riseTime = Duration(milliseconds: 540);
const _burstTime = Duration(milliseconds: 900);
const _prBurstTime = Duration(milliseconds: 800);
const _bumpTime = Duration(milliseconds: 320);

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

/// The lighter edge on a sand button: the text colour in dark, the surface in light.
Color _rim(SignalColors c) => c.brightness == Brightness.dark ? c.text : c.surface;

/// A tap target of at least 44 × 44 around a smaller visual.
class _Tap extends StatelessWidget {
  const _Tap({required this.onTap, required this.label, required this.child, this.width = 44, this.height = 44});
  final VoidCallback? onTap;
  final String label;
  final Widget child;
  final double width, height;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: width, minHeight: height),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────── Rep row

class _RepRowMark extends StatelessWidget {
  const _RepRowMark({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}

class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics({super.parent});
  static const pitch = 58.0;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) => _SnapPhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tol = toleranceFor(position);
    var page = position.pixels / pitch;
    if (velocity < -tol.velocity) {
      page -= 0.5;
    } else if (velocity > tol.velocity) {
      page += 0.5;
    }
    final target = (page.roundToDouble() * pitch).clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < tol.distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tol);
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// §4: the reps done, one tap logs the set. 52 × 66 buttons, 6 pt apart,
/// snapping to the centre, opening centred on [target].
class RepRow extends StatefulWidget {
  const RepRow({
    super.key,
    required this.target,
    this.lastTime,
    required this.prs,
    required this.onLog,
    this.min = 1,
    this.max = 30,
    this.step = 1,
    this.label = 'Reps done',
  });

  final int target;
  final int? lastTime;

  /// Numbers that would beat the best estimated max.
  final Set<int> prs;
  final ValueChanged<int> onLog;
  final int min, max, step;
  final String label;

  /// True for a scroll notification that comes from a rep row, so the card's
  /// swipe can tell it apart from its own drags.
  static bool isFrom(Notification n) =>
      n is ScrollNotification && n.context?.findAncestorWidgetOfExactType<_RepRowMark>() != null;

  @override
  State<RepRow> createState() => _RepRowState();
}

class _RepRowState extends State<RepRow> with SingleTickerProviderStateMixin {
  late final ScrollController _scroll = ScrollController(initialScrollOffset: _offsetFor(widget.target));
  late final AnimationController _pulse = AnimationController(vsync: this, duration: _pulseTime);
  bool _started = false;

  int get _count => (widget.max - widget.min) ~/ widget.step + 1;

  double _offsetFor(int n) {
    final i = ((n - widget.min) / widget.step).round().clamp(0, _count - 1);
    return i * _SnapPhysics.pitch;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (!_still(context)) _pulse.forward();
    }
  }

  @override
  void didUpdateWidget(RepRow old) {
    super.didUpdateWidget(old);
    if (old.target == widget.target) return;
    final to = _offsetFor(widget.target);
    if (_scroll.hasClients) {
      if (_still(context)) {
        _scroll.jumpTo(to);
      } else {
        _scroll.animateTo(to, duration: Motion.base, curve: Motion.move);
        _pulse.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Widget _item(BuildContext context, int i) {
    final c = context.signal;
    final n = widget.min + i * widget.step;
    final isTarget = n == widget.target;
    final pr = widget.prs.contains(n);
    final last = widget.lastTime == n;
    final ink = isTarget ? c.canvas : c.text;
    Widget b = Container(
      width: 52,
      height: 66,
      decoration: BoxDecoration(color: isTarget ? c.sand : c.surfaceRaised, borderRadius: BorderRadius.circular(14)),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isTarget)
            Positioned(
              top: 0,
              left: 10,
              right: 10,
              child: Container(height: 1, color: _rim(c).withValues(alpha: 0.45)),
            ),
          Text('$n', style: _num(context, 24, color: ink)),
          if (pr)
            Positioned(
              top: 7,
              child: Text(
                'PR',
                style: _num(context, 9, weight: 500, color: isTarget ? c.canvas : c.sand, tracking: 0.6).copyWith(height: 1),
              ),
            ),
          if (last)
            Positioned(
              bottom: 7,
              child: Container(
                width: 14,
                height: 3,
                decoration: BoxDecoration(
                  color: isTarget ? c.canvas.withValues(alpha: 0.7) : c.textSecondary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
    if (isTarget) {
      b = AnimatedBuilder(
        animation: _pulse,
        builder: (_, child) => Transform.scale(scale: 1 + 0.08 * (1 - math.cos(4 * math.pi * _pulse.value)) / 2, child: child),
        child: b,
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        button: true,
        label: '$n${pr ? ', new best' : ''}${last ? ', same as last time' : ''}',
        excludeSemantics: true,
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => widget.onLog(n), child: b),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return _RepRowMark(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(widget.label, style: SignalType.caption.copyWith(color: c.textSecondary))),
              if (widget.lastTime != null) ...[
                Container(
                  width: 12,
                  height: 3,
                  decoration: BoxDecoration(color: c.textSecondary, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(width: 6),
                Text('last time', style: SignalType.caption.copyWith(color: c.textTertiary)),
              ],
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 66,
            child: LayoutBuilder(
              builder: (context, box) {
                final side = math.max(0.0, (box.maxWidth - _SnapPhysics.pitch) / 2);
                return ListView.builder(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  physics: const _SnapPhysics(parent: ClampingScrollPhysics()),
                  padding: EdgeInsets.symmetric(horizontal: side),
                  itemExtent: _SnapPhysics.pitch,
                  itemCount: _count,
                  itemBuilder: _item,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── Set dots

/// §5: one dot per planned set, plus one per extra set. A done dot can be
/// tapped to fix that set.
class SetDots extends StatelessWidget {
  const SetDots({
    super.key,
    required this.planned,
    required this.done,
    this.fixing,
    this.fresh,
    required this.onFix,
  });

  final int planned, done;
  final int? fixing, fresh;
  final ValueChanged<int> onFix;

  @override
  Widget build(BuildContext context) {
    final total = math.max(planned, done);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          _Dot(
            key: ValueKey('set-dot-$i'),
            index: i,
            state: i == fixing
                ? _DotState.fixing
                : i < done
                ? _DotState.done
                : i == done
                ? _DotState.inHand
                : _DotState.toCome,
            pulse: fresh == i,
            onTap: i < done ? () => onFix(i) : null,
          ),
      ],
    );
  }
}

enum _DotState { done, inHand, toCome, fixing }

class _Dot extends StatefulWidget {
  const _Dot({super.key, required this.index, required this.state, required this.pulse, this.onTap});
  final int index;
  final _DotState state;
  final bool pulse;
  final VoidCallback? onTap;

  @override
  State<_Dot> createState() => _DotPulse();
}

class _DotPulse extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: _checkTime);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.pulse && _ctrl.status == AnimationStatus.dismissed && !_still(context)) _ctrl.forward();
  }

  @override
  void didUpdateWidget(_Dot old) {
    super.didUpdateWidget(old);
    if (widget.pulse && !old.pulse && !_still(context)) _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final s = widget.state;
    final fill = switch (s) {
      _DotState.done => c.recovery,
      _DotState.fixing => c.sand,
      _ => null,
    };
    final ring = switch (s) {
      _DotState.inHand => c.sand,
      _DotState.toCome => c.hairlineStrong,
      _ => null,
    };
    final word = switch (s) {
      _DotState.done => 'done',
      _DotState.inHand => 'in hand',
      _DotState.toCome => 'to come',
      _DotState.fixing => 'being fixed',
    };
    return Semantics(
      button: widget.onTap != null,
      label: 'Set ${widget.index + 1}, $word',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SizedBox(
          width: 26,
          height: 24,
          child: Center(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, child) =>
                  Transform.scale(scale: 1 + 1.2 * math.sin(math.pi * Curves.easeOut.transform(_ctrl.value)), child: child),
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fill,
                  border: ring == null ? null : Border.all(color: ring, width: 1.5),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── Session line

/// §1: every set of the session as a segment, one group per exercise.
class SessionLine extends StatefulWidget {
  const SessionLine({
    super.key,
    required this.planned,
    required this.done,
    required this.currentExercise,
    this.fresh,
  });

  final List<int> planned, done;
  final int currentExercise;

  /// (exercise, set) whose segment pops once.
  final (int, int)? fresh;

  @override
  State<SessionLine> createState() => _SessionLineState();
}

class _SessionLineState extends State<SessionLine> with TickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(vsync: this, duration: _popTime);

  @override
  void didUpdateWidget(SessionLine old) {
    super.didUpdateWidget(old);
    if (widget.fresh != null && widget.fresh != old.fresh && !_still(context)) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final segs = <Widget>[];
    for (var e = 0; e < widget.planned.length; e++) {
      final done = e < widget.done.length ? widget.done[e] : 0;
      final n = math.max(widget.planned[e], done);
      if (e > 0 && segs.isNotEmpty) segs.add(const SizedBox(width: 8));
      for (var s = 0; s < n; s++) {
        if (s > 0) segs.add(const SizedBox(width: 2));
        final isDone = s < done;
        final inHand = !isDone && e == widget.currentExercise && s == done;
        final isFresh = widget.fresh == (e, s);
        segs.add(
          Expanded(
            child: AnimatedBuilder(
              animation: _pop,
              builder: (_, _) {
                final pop = isFresh ? 1 + 0.9 * math.sin(math.pi * _pop.value) : 1.0;
                final color = isDone
                    ? c.sand
                    : inHand
                    ? c.sand.withValues(alpha: 0.75)
                    : c.hairline;
                final segment = Center(
                  child: Container(
                    height: (inHand ? 6.0 : 8.0) * pop,
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
                  ),
                );
                return inHand ? SandBreathe(child: segment) : segment;
              },
            ),
          ),
        );
      }
    }
    final total = widget.planned.fold(0, (a, b) => a + b);
    final doneTotal = widget.done.fold(0, (a, b) => a + b);
    return Semantics(
      label: '$doneTotal of $total sets done',
      excludeSemantics: true,
      child: SizedBox(height: 8, child: Row(children: segs)),
    );
  }
}

// ─────────────────────────────────────────────────────────────── Chips

enum LiftChipTone { good, over, neutral, outline }

/// §2 item 4: the target chip and the last-time chip. 28 pt, radius 14.
class TargetChip extends StatelessWidget {
  const TargetChip({super.key, required this.tone, required this.text, this.onTap});
  final LiftChipTone tone;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final (fg, bg, border) = switch (tone) {
      LiftChipTone.good => (c.recovery, c.recovery.withValues(alpha: 0.12), null),
      LiftChipTone.over => (c.sand, c.sand.withValues(alpha: 0.14), null),
      LiftChipTone.neutral => (c.textTertiary, c.surfaceRaised, null),
      LiftChipTone.outline => (c.textSecondary, null, c.hairlineStrong),
    };
    final chip = Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: border == null ? null : Border.all(color: border),
      ),
      child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: SignalType.overline.copyWith(color: fg)),
    );
    if (onTap == null) return chip;
    return _Tap(onTap: onTap, label: text, width: 0, child: chip);
  }
}

// ─────────────────────────────────────────────────────────────── Check badge

class _Pop extends StatefulWidget {
  const _Pop({required this.child});
  final Widget child;
  @override
  State<_Pop> createState() => _PopState();
}

class _PopState extends State<_Pop> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: _popTime);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (_still(context)) {
      _ctrl.value = 1;
    } else {
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, child) {
      final t = _ctrl.value;
      // 0.4 → 1.12 at 60 %, then settle to 1.
      final s = t < 0.6
          ? 0.4 + 0.72 * Curves.easeOut.transform(t / 0.6)
          : 1.12 - 0.12 * Curves.easeInOut.transform((t - 0.6) / 0.4);
      return Opacity(opacity: math.min(1, t * 4), child: Transform.scale(scale: s, child: child));
    },
    child: widget.child,
  );
}

/// §2 and §7: a 52 pt check that pops in after a logged set. Sand on a new
/// best, `recovery` otherwise. The caller removes it after 2 s.
class SetCheckBadge extends StatelessWidget {
  const SetCheckBadge({super.key, required this.best});
  final bool best;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final fill = best ? c.sand : c.recovery;
    return _Pop(
      child: Semantics(
        label: best ? 'Set logged, new best' : 'Set logged',
        excludeSemantics: true,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
          child: SandIcon(SandIcons.checkHeavy, size: 30, color: c.canvas),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── Card glow

/// §2: the card itself. Draws the surface at radius 24, clipped, with the
/// light source behind the top right, and flares it for 1.6 s when [flash]
/// turns true. The child must not paint its own background.
class CardGlow extends StatefulWidget {
  const CardGlow({super.key, required this.flash, required this.child});
  final bool flash;
  final Widget child;

  @override
  State<CardGlow> createState() => _CardGlowState();
}

class _CardGlowState extends State<CardGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: _glowTime, value: 1);

  @override
  void didUpdateWidget(CardGlow old) {
    super.didUpdateWidget(old);
    if (widget.flash && !old.flash && !_still(context)) _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final base = c.brightness == Brightness.dark ? 0.20 : 0.30;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.lg),
      child: ColoredBox(
        color: c.surface,
        child: Stack(
          children: [
            Positioned(
              top: -110,
              right: -110,
              width: 340,
              height: 300,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, _) {
                    final a = base + (0.45 - base) * (1 - Curves.easeOut.transform(_ctrl.value));
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(colors: [c.sand.withValues(alpha: a), c.sand.withValues(alpha: 0)]),
                      ),
                    );
                  },
                ),
              ),
            ),
            widget.child,
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── Rest panel

enum RestTone { best, better, same }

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

/// A ring burst and eight sparks from a ring of [radius], played once.
class _Burst extends CustomPainter {
  _Burst({required this.t, required this.radius, required this.color}) : super(repaint: null);
  final double t, radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final o = size.center(Offset.zero);
    final e = Curves.easeOut.transform(t);
    canvas.drawCircle(
      o,
      radius + 26 * e,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * (1 - e) + 0.5
        ..color = color.withValues(alpha: 0.7 * (1 - e)),
    );
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + math.pi / 8;
      final d = radius + 6 + 34 * e;
      canvas.drawCircle(
        o + Offset(math.cos(a), math.sin(a)) * d,
        2.6 * (1 - e) + 0.6,
        Paint()..color = color.withValues(alpha: 1 - e),
      );
    }
  }

  @override
  bool shouldRepaint(_Burst old) => old.t != t || old.color != color;
}

class _Spark extends CustomPainter {
  _Spark(this.values, this.color);
  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    if (values.length < 2) {
      canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), p..color = color.withValues(alpha: 0.35));
      return;
    }
    final lo = values.reduce(math.min), hi = values.reduce(math.max);
    final span = math.max(1.0, hi - lo);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = 2 + (size.height - 4) * (1 - (values[i] - lo) / span);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_Spark old) => old.values != values || old.color != color;
}

/// §7: what replaces the rep row after a set. Feedback on how the set went,
/// the rest clock, and the heart rate settling.
class RestPanel extends StatefulWidget {
  const RestPanel({
    super.key,
    required this.secondsLeft,
    required this.secondsTotal,
    required this.title,
    required this.tone,
    required this.sub,
    this.onUndo,
    required this.heartRate,
    this.bpm,
    required this.onAdd30,
    required this.onSkip,
    required this.next,
  });

  final int secondsLeft, secondsTotal;
  final String title, sub, next;
  final RestTone tone;
  final VoidCallback? onUndo;

  /// The strap's heart rate since the set, oldest first.
  final List<double> heartRate;
  final int? bpm;
  final VoidCallback onAdd30, onSkip;

  @override
  State<RestPanel> createState() => _RestPanelState();
}

class _RestPanelState extends State<RestPanel> with TickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(vsync: this, duration: _riseTime);
  late final AnimationController _burst = AnimationController(vsync: this, duration: _burstTime);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (_still(context)) {
      _rise.value = 1;
    } else {
      _rise.forward();
      if (widget.tone == RestTone.best) _burst.forward();
    }
  }

  @override
  void dispose() {
    _rise.dispose();
    _burst.dispose();
    super.dispose();
  }

  /// One of three steps: 380 ms each, starting 80 ms apart.
  Widget _step(int i, Widget child) {
    final curve = CurvedAnimation(
      parent: _rise,
      curve: Interval(i * 80 / 540, (i * 80 + 380) / 540, curve: Motion.settle),
    );
    return AnimatedBuilder(
      animation: curve,
      builder: (_, child) => Opacity(
        opacity: curve.value,
        child: Transform.translate(offset: Offset(0, 16 * (1 - curve.value)), child: child),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final titleColor = switch (widget.tone) {
      RestTone.best => c.sand,
      RestTone.better => c.recovery,
      RestTone.same => c.text,
    };
    final progress = widget.secondsTotal <= 0 ? 0.0 : widget.secondsLeft / widget.secondsTotal;
    final ring = _step(
      0,
      Semantics(
        button: true,
        label: 'Rest, ${_clock(widget.secondsLeft)} left. Tap to skip',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onSkip,
          child: SizedBox(
            width: 112,
            height: 112,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _Ring(progress: progress, stroke: 7, track: c.hairline, color: c.sand),
                  ),
                ),
                if (widget.tone == RestTone.best)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _burst,
                        builder: (_, _) => CustomPaint(painter: _Burst(t: _burst.value, radius: 56, color: c.sand)),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_clock(widget.secondsLeft), style: _num(context, 28)),
                        Text('rest', style: SignalType.caption.copyWith(color: c.textSecondary)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final feedback = _step(
      1,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: SignalType.title.copyWith(color: titleColor)),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(widget.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: SignalType.smallNumber.copyWith(color: c.textSecondary)),
              ),
              if (widget.onUndo != null)
                _Tap(
                  onTap: widget.onUndo,
                  label: 'Undo set',
                  height: 32,
                  child: Text('Undo', style: SignalType.overline.copyWith(color: c.sand)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              SizedBox(
                width: 76,
                height: 24,
                child: CustomPaint(painter: _Spark(widget.heartRate, c.heart)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.bpm == null ? 'Heart rate' : '${widget.bpm} bpm · settling',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SignalType.smallNumber.copyWith(color: c.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final buttons = _step(
      2,
      Row(
        children: [
          _Tap(
            onTap: widget.onAdd30,
            label: 'Add 30 seconds',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('+30 s', style: SignalType.overline.copyWith(color: c.textSecondary)),
            ),
          ),
          _Tap(
            onTap: widget.onSkip,
            label: 'Skip rest',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('Skip', style: SignalType.overline.copyWith(color: c.sand)),
            ),
          ),
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ring,
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [feedback, buttons],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _step(2, Text(widget.next, maxLines: 2, overflow: TextOverflow.ellipsis, style: SignalType.caption.copyWith(color: c.textTertiary))),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────── Hold ring

/// §6: the ring for a timed item. A [countdown] of 3, 2 or 1 shows the number;
/// at [target] the ring turns `recovery` and bursts once.
class HoldRing extends StatefulWidget {
  const HoldRing({super.key, required this.seconds, required this.target, this.countdown, this.lastText});
  final int seconds, target;
  final int? countdown;
  final String? lastText;

  @override
  State<HoldRing> createState() => _HoldRingState();
}

class _HoldRingState extends State<HoldRing> with TickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(vsync: this, duration: _prBurstTime);
  late final AnimationController _bump = AnimationController(vsync: this, duration: _bumpTime);

  bool get _hit => widget.seconds >= widget.target && widget.countdown == null;

  @override
  void didUpdateWidget(HoldRing old) {
    super.didUpdateWidget(old);
    final wasHit = old.seconds >= old.target && old.countdown == null;
    if (_hit && !wasHit && !_still(context)) _burst.forward(from: 0);
    if (widget.countdown != null && widget.countdown != old.countdown && !_still(context)) _bump.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.countdown != null && _bump.status == AnimationStatus.dismissed && !_still(context)) _bump.forward();
  }

  @override
  void dispose() {
    _burst.dispose();
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final counting = widget.countdown != null;
    final color = _hit ? c.recovery : c.sand;
    final progress = counting || widget.target <= 0 ? 0.0 : widget.seconds / widget.target;
    final centre = counting
        ? AnimatedBuilder(
            animation: _bump,
            builder: (_, child) => Transform.scale(scale: 1 + 0.25 * math.sin(math.pi * _bump.value), child: child),
            child: Text('${widget.countdown}', style: _num(context, 64, color: c.sand)),
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_clock(widget.seconds), style: _num(context, 44, color: _hit ? c.recovery : c.text)),
              Text('of ${_clock(widget.target)}', style: SignalType.caption.copyWith(color: c.textSecondary)),
            ],
          );
    return Row(
      children: [
        Semantics(
          label: counting ? 'Starting in ${widget.countdown}' : '${widget.seconds} of ${widget.target} seconds',
          excludeSemantics: true,
          child: SizedBox(
            width: 176,
            height: 176,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _Ring(progress: progress, stroke: 10, track: c.hairline, color: color),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _burst,
                      builder: (_, _) => CustomPaint(painter: _Burst(t: _burst.value, radius: 88, color: c.recovery)),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FittedBox(fit: BoxFit.scaleDown, child: centre),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.lastText != null) Text(widget.lastText!, style: SignalType.label.copyWith(color: c.text)),
              const SizedBox(height: 4),
              Text(
                _hit ? 'Target hit · keep going' : 'Strap buzzes at the target',
                style: SignalType.caption.copyWith(color: _hit ? c.recovery : c.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
