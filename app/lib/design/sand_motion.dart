// Small motions shared by every tab: cards arrive, pictures draw in, numbers
// settle when they change (docs/design/motion.md §4). Each reads the tokens
// and Reduce Motion, so a screen never sets a duration or a curve. None of
// them uses a timer, so tests that pump a few frames never wait on one.
// Navigation, sheets, toasts and pull to sync are in sand_motion_nav.dart.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'sand_opening.dart';
import 'signal.dart';

/// What has already played this session: charts draw and numbers count the
/// first time they are seen, never again on scroll or on return to a tab.
abstract final class SandMemory {
  static final _drawn = <Object>{};
  static final _numbers = <Object, double>{};

  /// True the first time [id] asks.
  static bool firstDraw(Object id) => _drawn.add(id);

  @visibleForTesting
  static void reset() {
    _drawn.clear();
    _numbers.clear();
  }
}

/// Fades a child in and lifts it [rise] points into place once, the first
/// time it is built. [order] staggers siblings by [step], up to six. Under
/// Reduce Motion it only fades.
class SandEntrance extends StatefulWidget {
  const SandEntrance({super.key, required this.child, this.order = 0, this.rise = Motion.rise, this.step = Motion.stagger});
  final Widget child;
  final int order;
  final double rise;
  final Duration step;

  @override
  State<SandEntrance> createState() => _SandEntranceState();
}

class _SandEntranceState extends State<SandEntrance> with SingleTickerProviderStateMixin {
  late final _still = Motion.still(context);
  late final int _delay = widget.order.clamp(0, Motion.staggerMax) * widget.step.inMilliseconds;
  late final int _run = Motion.of(context, Motion.slow).inMilliseconds;
  late final _ctrl = AnimationController(vsync: this, duration: Duration(milliseconds: _delay + _run));
  late final _t = CurvedAnimation(
    parent: _ctrl,
    curve: Interval(_delay / (_delay + _run), 1, curve: Motion.settle),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ctrl.status == AnimationStatus.dismissed) _ctrl.forward();
  }

  @override
  void dispose() {
    _t.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    child: widget.child,
    builder: (context, child) => _t.value == 1
        ? child!
        : Opacity(
            opacity: _t.value,
            child: Transform.translate(offset: Offset(0, _still ? 0 : (1 - _t.value) * widget.rise), child: child),
          ),
  );
}

/// Wipes a picture in from the left once, as if it were being drawn. With an
/// [id] it draws once a session; without one, once each time it is built.
class SandDrawIn extends StatefulWidget {
  const SandDrawIn({super.key, required this.child, this.id, this.duration = Motion.draw});
  final Widget child;
  final Object? id;
  final Duration duration;

  @override
  State<SandDrawIn> createState() => _SandDrawInState();
}

class _SandDrawInState extends State<SandDrawIn> {
  late final _play = !Motion.still(context) && (widget.id == null || SandMemory.firstDraw(widget.id!));

  @override
  Widget build(BuildContext context) {
    if (!_play) return widget.child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: widget.duration,
      curve: Motion.drawCurve,
      child: widget.child,
      builder: (context, v, child) => v == 1 ? child! : ClipRect(clipper: _Wipe(v), child: child),
    );
  }
}

class _Wipe extends CustomClipper<Rect> {
  _Wipe(this.f);
  final double f;

  // A little room past the edges so a lit end point is not cut.
  @override
  Rect getClip(Size size) => Rect.fromLTRB(-8, -8, size.width * f, size.height + 8);

  @override
  bool shouldReclip(_Wipe old) => old.f != f;
}

/// Cross-fades a word or a block when its value changes. A number uses
/// [SandDigits] or [SandCountText] instead.
class SandValueSwitch extends StatelessWidget {
  const SandValueSwitch({super.key, required this.value, required this.child, this.alignment = Alignment.centerLeft});

  /// What identifies the shown value; a change plays the switch.
  final Object value;
  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.still(context) ? Duration.zero : Motion.quick,
    switchInCurve: Motion.settle,
    switchOutCurve: Motion.leave,
    layoutBuilder: (current, previous) => Stack(alignment: alignment, children: [...previous, ?current]),
    transitionBuilder: (child, a) => FadeTransition(opacity: a, child: child),
    child: KeyedSubtree(key: ValueKey(value), child: child),
  );
}

/// A formatted value ("7 h 51 m", "35 ms", "76.2") whose changed characters
/// roll up [_roll] points and fade, 30 ms apart from the right. The rest
/// stays where it is. [unit] sits after it and never rolls.
class SandDigits extends StatefulWidget {
  const SandDigits(this.text, {super.key, required this.style, this.unit, this.unitStyle, this.maxLines});
  final String text;
  final TextStyle style;
  final String? unit;
  final TextStyle? unitStyle;
  final int? maxLines;

  static const _roll = 6.0, _gap = 30;

  @override
  State<SandDigits> createState() => _SandDigitsState();
}

class _SandDigitsState extends State<SandDigits> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: Motion.base, value: 1);
  String _from = '';

  // Characters counted from the right, so "9.5" to "10.5" keeps its ".5".
  static String _at(String s, int fromRight) => fromRight < s.length ? s[s.length - 1 - fromRight] : '';

  int get _longest => math.max(_from.length, widget.text.length);

  List<int> get _changed => [
    for (var r = 0; r < _longest; r++)
      if (_at(_from, r) != _at(widget.text, r)) r,
  ];

  @override
  void didUpdateWidget(SandDigits old) {
    super.didUpdateWidget(old);
    if (old.text == widget.text) return;
    if (Motion.still(context)) {
      _ctrl.value = 1;
      return;
    }
    _from = old.text;
    _ctrl.duration = Motion.base + Duration(milliseconds: SandDigits._gap * math.max(0, _changed.length - 1));
    _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // A space keeps its width as a lone character.
  Widget _char(String s) => Text(s == ' ' ? ' ' : s, maxLines: 1, softWrap: false, style: widget.style);

  Widget _rolling(int r, double t) {
    final now = _at(widget.text, r), was = _at(_from, r);
    final out = Motion.leave.transform(t), arrive = Motion.settle.transform(t);
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Opacity(
          opacity: arrive,
          child: Transform.translate(offset: Offset(0, SandDigits._roll * (1 - arrive)), child: _char(now.isEmpty ? ' ' : now)),
        ),
        if (was.isNotEmpty)
          Opacity(
            opacity: 1 - out,
            child: Transform.translate(offset: Offset(0, -SandDigits._roll * out), child: _char(was)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final whole = Text.rich(
      TextSpan(
        text: widget.text,
        style: widget.style,
        children: [if (widget.unit != null) TextSpan(text: widget.unit, style: widget.unitStyle)],
      ),
      maxLines: widget.maxLines,
    );
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        if (_ctrl.isCompleted) return whole;
        final changed = _changed;
        final total = _ctrl.duration!.inMilliseconds;
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            for (var r = _longest - 1; r >= 0; r--)
              if (changed.contains(r))
                _rolling(r, ((_ctrl.value * total - changed.indexOf(r) * SandDigits._gap) / Motion.base.inMilliseconds).clamp(0.0, 1.0))
              else
                _char(_at(widget.text, r)),
            if (widget.unit != null) Text(widget.unit!, style: widget.unitStyle ?? widget.style),
          ],
        );
      },
    );
  }
}

/// A small dip (1 → 0.92 → 1) each time [active] turns true: the selected
/// tab's icon.
class SandDip extends StatefulWidget {
  const SandDip({super.key, required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<SandDip> createState() => _SandDipState();
}

class _SandDipState extends State<SandDip> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: Motion.quick);
  late final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.92).chain(CurveTween(curve: Motion.leave)), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.0).chain(CurveTween(curve: Motion.settle)), weight: 70),
  ]).animate(_ctrl);

  @override
  void didUpdateWidget(SandDip old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && !Motion.still(context)) _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(scale: _scale, child: widget.child);
}

/// Plays a short fade each time [turn] changes (another day picked), with a
/// shift in the direction of time: an earlier day comes from the left, a later
/// from the right. Nothing plays on first build. [turn] is a [DateTime], or a
/// record starting with one; anything else only fades.
class SandArrive extends StatefulWidget {
  const SandArrive({super.key, required this.turn, required this.child});
  final Object? turn;
  final Widget child;

  @override
  State<SandArrive> createState() => _SandArriveState();
}

class _SandArriveState extends State<SandArrive> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: Motion.base, value: 1);
  late final _t = CurvedAnimation(parent: _ctrl, curve: Motion.settle);
  double _from = 0;

  static DateTime? _moment(Object? turn) => switch (turn) {
    final DateTime d => d,
    (final DateTime d, _) => d,
    _ => null,
  };

  @override
  void didUpdateWidget(SandArrive old) {
    super.didUpdateWidget(old);
    if (widget.turn == old.turn) return;
    final was = _moment(old.turn), now = _moment(widget.turn);
    final later = was == null || now == null ? 0 : now.compareTo(was).sign;
    _from = Motion.still(context) ? 0 : later * Motion.shift;
    _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _t.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  // The wrappers stay in the tree at rest: swapping them in and out would
  // rebuild the whole page at the start and end of every arrival.
  Widget build(BuildContext context) => FadeTransition(
    opacity: _t,
    child: AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) => Transform.translate(offset: Offset((1 - _t.value) * _from, 0), child: child),
    ),
  );
}

/// A whole number that counts up the first time it shows and from the old
/// value to the new one when it changes. With an [id], the last value is kept
/// for the session, so returning to it counts only what changed. Anything that
/// is not a whole number rolls as [SandDigits]. [unit] never counts.
class SandCountText extends StatelessWidget {
  const SandCountText(this.text, {super.key, required this.style, this.id, this.unit, this.unitStyle});
  final String text;
  final TextStyle style;
  final Object? id;
  final String? unit;
  final TextStyle? unitStyle;

  Widget _text(String s) => unit == null
      ? Text(s, style: style)
      : Text.rich(TextSpan(text: s, style: style, children: [TextSpan(text: unit, style: unitStyle)]));

  @override
  Widget build(BuildContext context) {
    final n = int.tryParse(text);
    if (n == null) return SandDigits(text, style: style, unit: unit, unitStyle: unitStyle);
    final from = (id == null ? null : SandMemory._numbers[id]) ?? 0;
    if (id != null) SandMemory._numbers[id!] = n.toDouble();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: from.toDouble(), end: n.toDouble()),
      duration: Motion.still(context) ? Duration.zero : Motion.count,
      curve: Motion.drawCurve,
      builder: (context, v, _) {
        // During the opening, numbers count with the reveal, from zero.
        final o = OpeningScope.of(context);
        if (o == null || !o.counts || o.reveal.value >= 1) return _text('${v.round()}');
        return AnimatedBuilder(
          animation: o.reveal,
          builder: (context, _) => _text('${(n * Opening.count(o.reveal.value)).round()}'),
        );
      },
    );
  }
}

/// The one loop: opacity [low] → 1 → [low] over [period]. Only for something
/// live (the set in hand, a charging strap, a live round). Stands still at
/// full strength under Reduce Motion.
class SandBreathe extends StatefulWidget {
  const SandBreathe({super.key, required Widget this.child, this.period = defaultPeriod, this.low = 0.45}) : builder = null;

  /// The same breath as a value from 0 to 1, for a glow rather than an opacity.
  const SandBreathe.value({super.key, required Widget Function(BuildContext, double, Widget?) this.builder, this.child, this.period = defaultPeriod})
    : low = 0;

  static const defaultPeriod = Duration(milliseconds: 1400);

  final Widget? child;
  final Widget Function(BuildContext, double, Widget?)? builder;
  final Duration period;
  final double low;

  @override
  State<SandBreathe> createState() => _SandBreatheState();
}

class _SandBreatheState extends State<SandBreathe> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.still(context)) {
      _ctrl.stop();
      _ctrl.value = 0.5; // the top of the breath
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double get _v => Curves.easeInOut.transform(1 - (2 * _ctrl.value - 1).abs());

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    child: widget.child,
    builder: (context, child) {
      final build = widget.builder;
      if (build != null) return build(context, _v, child);
      return Opacity(opacity: widget.low + (1 - widget.low) * _v, child: child);
    },
  );
}
