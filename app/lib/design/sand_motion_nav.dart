// The motions that go somewhere: pages, sheets, steps inside a sheet, toasts
// and pull to sync (docs/design/motion.md §4, §5.2–5.5, §5.9). Things the
// finger moves run on springs and take its speed; everything goes through
// Reduce Motion here, so a screen never has to ask.

import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator, CupertinoPageRoute, CupertinoSliverRefreshControl, RefreshIndicatorMode;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart' show SpringSimulation;

import 'sand_motion.dart';
import 'sand_ui.dart' show SandType, Gap, sandGlass;
import 'signal.dart';
import 'sand_icons.dart';

const _fade = Duration(milliseconds: 200);

Widget _dimBy(Animation<double> secondary, Widget child) => Stack(
  fit: StackFit.passthrough,
  children: [
    child,
    Positioned.fill(
      child: IgnorePointer(
        child: FadeTransition(opacity: secondary, child: ColoredBox(color: Colors.black.withValues(alpha: 0.1))),
      ),
    ),
  ],
);

/// The push: the iOS slide with parallax and edge-swipe back, on the page
/// spring, the page beneath dimming 10 %. A cross-fade under Reduce Motion, and
/// the edge swipe still works. [SandShared] flies on it.
class SandRoute<T> extends CupertinoPageRoute<T> {
  SandRoute({required super.builder, super.settings, super.maintainState, super.fullscreenDialog});

  bool get _still => navigator != null && Motion.still(navigator!.context);

  @override
  Duration get transitionDuration => _still ? _fade : super.transitionDuration;

  @override
  Simulation? createSimulation({required bool forward}) {
    if (_still) return null;
    return SpringSimulation(Motion.page, controller!.value, forward ? 1 : 0, 0, snapToEnd: true);
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (Motion.still(context)) {
      // The slide is pinned at rest; the back gesture underneath still drives
      // this route's animation, now seen as the fade.
      return FadeTransition(
        opacity: animation,
        child: super.buildTransitions(context, kAlwaysCompleteAnimation, kAlwaysDismissedAnimation, child),
      );
    }
    return _dimBy(secondaryAnimation, super.buildTransitions(context, animation, secondaryAnimation, child));
  }
}

/// A shared element between a card and its Reading: the number, or the
/// avatar's ring (motion.md §5.3). Give both ends the same [tag], and only
/// where the number and unit read the same on both. Off under Reduce Motion.
/// A tab's Navigator needs a `HeroControllerScope` for this to fly.
class SandShared extends StatelessWidget {
  const SandShared({super.key, required this.tag, required this.child});
  final Object tag;
  final Widget child;

  @override
  Widget build(BuildContext context) => HeroMode(
    enabled: !Motion.still(context),
    child: Hero(
      tag: tag,
      createRectTween: (a, b) => RectTween(begin: a, end: b),
      flightShuttleBuilder: (context, animation, direction, from, to) => Material(type: MaterialType.transparency, child: to.widget),
      child: Material(type: MaterialType.transparency, child: child),
    ),
  );
}

/// The sheet's frame: top corners, grabber and `surface` fill, its content
/// clear of the tab bar. [showSandSheetRoute] puts a builder in one.
class SandSheet extends StatelessWidget {
  const SandSheet({super.key, required this.child, this.full = false, this.padded = true});
  final Widget child;

  /// To the top of the screen (Food) instead of fitting its content.
  final bool full;

  /// False for content that sets its own margins.
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final m = MediaQuery.of(context);
    // Inside a tab, the Scaffold's extendBody makes the padding the tab bar's
    // height; the sheet runs behind the bar and its content stops above it.
    final foot = math.max(m.padding.bottom, m.viewInsets.bottom) + Gap.s16;
    final side = padded ? Gap.margin : 0.0;
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxHeight: m.size.height - m.viewPadding.top),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
        padding: EdgeInsets.fromLTRB(side, Gap.s8, side, foot),
        child: Column(
          mainAxisSize: full ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: Gap.s12),
                decoration: BoxDecoration(color: c.hairlineStrong, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            if (full) Expanded(child: child) else Flexible(child: child),
          ],
        ),
      ),
    );
  }
}

/// Opens [builder] in a [SandSheet] on the nearest Navigator: inside a tab,
/// that is the tab's own, so the tab bar stays visible and undimmed and the
/// sheet still sees `TodayScope`.
Future<T?> showSandSheetRoute<T>(BuildContext context, WidgetBuilder builder, {bool full = false, bool padded = true}) {
  final dark = context.signal.brightness == Brightness.dark;
  return Navigator.of(context).push(
    _SheetRoute<T>(builder: builder, full: full, padded: padded, dim: Colors.black.withValues(alpha: dark ? 0.4 : 0.2)),
  );
}

class _SheetRoute<T> extends PopupRoute<T> {
  _SheetRoute({required this.builder, required this.full, required this.padded, required this.dim});
  final WidgetBuilder builder;
  final bool full;
  final bool padded;
  final Color dim;

  double _flick = 0; // the speed of the drag that closed it, in heights a second

  bool get _still => navigator != null && Motion.still(navigator!.context);

  @override
  Color? get barrierColor => dim;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => 'Close';
  @override
  Duration get transitionDuration => _still ? _fade : Motion.base;

  @override
  Simulation? createSimulation({required bool forward}) {
    if (_still) return null;
    return SpringSimulation(Motion.page, controller!.value, forward ? 1 : 0, forward ? 0 : -_flick, snapToEnd: true);
  }

  void drag(double fraction) => controller!.value = (controller!.value - fraction).clamp(0.0, 1.0);

  /// A fast flick or past a third of its height closes; otherwise it returns.
  void release(double speed) {
    if (speed > 2 || controller!.value < 2 / 3) {
      _flick = math.max(speed, 0);
      navigator?.pop();
    } else {
      controller!.animateWith(SpringSimulation(Motion.drag, controller!.value, 1, -speed, snapToEnd: true));
    }
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) => Align(
    alignment: Alignment.bottomCenter,
    child: _SheetDrag(route: this, child: SandSheet(full: full, padded: padded, child: Builder(builder: builder))),
  );

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (Motion.still(context)) return FadeTransition(opacity: animation, child: child);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) => FractionalTranslation(translation: Offset(0, 1 - animation.value), child: child),
    );
  }
}

class _SheetDrag extends StatelessWidget {
  const _SheetDrag({required this.route, required this.child});
  final _SheetRoute route;
  final Widget child;

  double _height(BuildContext context) => math.max(context.size?.height ?? 1, 1);

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragUpdate: (d) => route.drag(d.primaryDelta! / _height(context)),
    onVerticalDragEnd: (d) => route.release(d.primaryVelocity! / _height(context)),
    child: child,
  );
}

/// A step inside a sheet: going [back] or forward, the old content leaves 24 pt
/// to one side as it fades, the new arrives from the other, and the sheet's
/// height follows. A cross-fade under Reduce Motion.
class SandStep extends StatelessWidget {
  const SandStep({super.key, required this.step, required this.child, this.back = false});

  /// Which step is shown; a change plays the move.
  final Object step;
  final Widget child;
  final bool back;

  @override
  Widget build(BuildContext context) {
    final still = Motion.still(context);
    final d = still ? Motion.quick : Motion.base;
    return AnimatedSize(
      duration: d,
      curve: Motion.settle,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: d,
        switchInCurve: Motion.settle,
        switchOutCurve: Motion.settle,
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
        transitionBuilder: (w, a) {
          final arriving = w.key == ValueKey(step);
          final sign = (arriving ? 1 : -1) * (back ? -1 : 1);
          return FadeTransition(
            opacity: a,
            child: AnimatedBuilder(
              animation: a,
              child: w,
              builder: (context, w) =>
                  Transform.translate(offset: Offset(still ? 0 : sign * Motion.step * (1 - a.value), 0), child: w),
            ),
          );
        },
        child: KeyedSubtree(key: ValueKey(step), child: child),
      ),
    );
  }
}

/// A glass capsule 12 pt above the tab bar, in the current tab's overlay, for
/// what just happened: 4 s, or 5 s when it offers an action. Swipe down to
/// dismiss. [tick] leads it with a sage tick. A new toast replaces the last.
abstract final class SandToast {
  static _ToastHandle? _showing;

  static void show(BuildContext context, String text, {List<(String, VoidCallback)> actions = const [], bool tick = false}) {
    assert(actions.length <= 2, 'A toast offers at most two actions');
    final overlay = Overlay.of(context);
    _showing?.remove();
    late final _ToastHandle handle;
    final entry = OverlayEntry(
      builder: (_) => _Toast(key: handle.key, text: text, actions: actions, tick: tick, onGone: () => handle.gone()),
    );
    handle = _ToastHandle(entry);
    _showing = handle;
    overlay.insert(entry);
  }

  /// Takes down a toast at once (tests, a page going away).
  static void hide() => _showing?.remove();
}

class _ToastHandle {
  _ToastHandle(this.entry);
  final OverlayEntry entry;
  final key = GlobalKey();
  bool _removed = false;

  void remove() {
    if (_removed) return;
    _removed = true;
    entry.remove();
    entry.dispose();
    if (SandToast._showing == this) SandToast._showing = null;
  }

  void gone() => remove();
}

class _Toast extends StatefulWidget {
  const _Toast({super.key, required this.text, required this.actions, required this.tick, required this.onGone});
  final String text;
  final List<(String, VoidCallback)> actions;
  final bool tick;
  final VoidCallback onGone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with TickerProviderStateMixin {
  // A ticker, not a timer, holds it up, so it waits while the app is away.
  late final _ctrl = AnimationController(vsync: this, duration: Motion.of(context, Motion.slow), reverseDuration: Motion.out(Motion.slow));
  late final _hold = AnimationController(vsync: this, duration: Duration(seconds: widget.actions.isEmpty ? 4 : 5));
  late final _in = CurvedAnimation(parent: _ctrl, curve: Motion.settle, reverseCurve: Motion.leave);
  double _dragged = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ctrl.isDismissed) {
      _ctrl.forward();
      _hold
        ..forward()
        ..addStatusListener((s) {
          if (s.isCompleted) _leave();
        });
    }
  }

  void _leave() {
    if (!mounted || _ctrl.status == AnimationStatus.reverse) return;
    _ctrl.reverse().whenComplete(() {
      if (mounted) widget.onGone();
    });
  }

  @override
  void dispose() {
    _in.dispose();
    _hold.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final still = Motion.still(context);
    return Positioned(
      left: Gap.margin,
      right: Gap.margin,
      bottom: MediaQuery.paddingOf(context).bottom + Gap.s12,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: _in,
          builder: (context, child) => Opacity(
            opacity: _in.value,
            child: Transform.translate(
              offset: Offset(0, _dragged + (still ? 0 : Motion.shift * (1 - _in.value))),
              child: child,
            ),
          ),
          child: GestureDetector(
            onVerticalDragUpdate: (d) => setState(() => _dragged = math.max(0, _dragged + d.primaryDelta!)),
            onVerticalDragEnd: (d) {
              if (_dragged > 24 || d.primaryVelocity! > 300) {
                _leave();
              } else {
                setState(() => _dragged = 0);
              }
            },
            child: Semantics(
              liveRegion: true,
              container: true,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    padding: const EdgeInsets.symmetric(horizontal: Gap.s16, vertical: Gap.s8),
                    decoration: sandGlass(c, radius: 26),
                    child: Row(
                      children: [
                        if (widget.tick) ...[
                          SandIcon(SandIcons.check, size: 18, color: c.recovery),
                          const SizedBox(width: Gap.s8),
                        ],
                        Expanded(child: Text(widget.text, style: SandType.subhead.copyWith(color: c.text))),
                        for (final (label, onTap) in widget.actions)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              _leave();
                              onTap();
                            },
                            child: Semantics(
                              button: true,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: 44),
                                child: Padding(
                                  padding: const EdgeInsets.only(left: Gap.s16),
                                  child: Center(
                                    widthFactor: 1,
                                    child: Text(label, style: SandType.subhead.copyWith(color: c.sand, fontWeight: FontWeight.w500)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bounces back from a pull on the drag spring.
class SandPullPhysics extends BouncingScrollPhysics {
  const SandPullPhysics({super.parent = const AlwaysScrollableScrollPhysics()});

  @override
  SandPullPhysics applyTo(ScrollPhysics? ancestor) => SandPullPhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get spring => Motion.drag;
}

/// Pull to sync (motion.md §5.9), in place of `CupertinoSliverRefreshControl`.
/// The system's pull indicator reveals its ticks as you pull (owner, 1 Nov:
/// a drawn ring did not feel premium); past 64 pt it is whole, with a tick. On release
/// the page returns at once: a download can take minutes, so [onRefresh] runs
/// on behind it, and the header's line and bar show how it is going.
class SandPull extends StatelessWidget {
  const SandPull({super.key, required this.onRefresh});
  final Future<void> Function()? onRefresh;

  static const _threshold = 64.0;

  /// True while a pull's sync runs; [SandSyncBar]s and headers listen to it.
  static final syncing = ValueNotifier<bool>(false);
  static int _running = 0;

  Future<void> _start() async {
    final run = onRefresh;
    if (run == null) return;
    _running++;
    syncing.value = true;
    unawaited(
      run().then<void>((_) {}, onError: (Object _) {
        Feel.warn();
      }).whenComplete(() {
        if (--_running == 0) syncing.value = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) => CupertinoSliverRefreshControl(
    onRefresh: _start,
    refreshTriggerPullDistance: _threshold,
    refreshIndicatorExtent: 0,
    builder: (context, mode, pulled, trigger, extent) => _PullRing(mode: mode, pulled: pulled),
  );
}

class _PullRing extends StatefulWidget {
  const _PullRing({required this.mode, required this.pulled});
  final RefreshIndicatorMode mode;
  final double pulled;

  @override
  State<_PullRing> createState() => _PullRingState();
}

class _PullRingState extends State<_PullRing> {
  @override
  void didUpdateWidget(_PullRing old) {
    super.didUpdateWidget(old);
    if (widget.mode == RefreshIndicatorMode.armed && old.mode != RefreshIndicatorMode.armed) Feel.choose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final f = (widget.pulled / SandPull._threshold).clamp(0.0, 1.0);
    if (widget.mode == RefreshIndicatorMode.inactive || f == 0) return const SizedBox.shrink();
    // Below the status bar, whatever the pull has opened so far.
    return OverflowBox(
      maxHeight: double.infinity,
      alignment: Alignment.bottomCenter,
      child: Transform.translate(
        offset: Offset(0, MediaQuery.paddingOf(context).top),
        child: Padding(
          padding: const EdgeInsets.only(bottom: Gap.s8),
          child: CupertinoActivityIndicator.partiallyRevealed(progress: f, radius: 10, color: c.textSecondary),
        ),
      ),
    );
  }
}

/// The thin line of something running (docs/design/brand.md): a hairline
/// with one soft highlight gliding along it, steadily, left to right, while
/// there is no figure yet; with a [fraction], the line fills to it. Under
/// Reduce Motion it is the plain bar: filling linearly, or breathing. Under a
/// header, and in the Strap card's `below`.
class SandSyncBar extends StatelessWidget {
  const SandSyncBar({super.key, this.fraction});
  final double? fraction;

  @override
  Widget build(BuildContext context) {
    if (!Motion.still(context)) return _SyncSweep(fraction: fraction);
    final c = context.signal;
    final fill = fraction;
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(1.5),
      child: SizedBox(
        height: 3,
        width: double.infinity,
        child: ColoredBox(
          color: c.hairline,
          child: fill == null
              ? ColoredBox(color: c.sand)
              : Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: fill.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: ColoredBox(color: c.sand),
                  ),
                ),
        ),
      ),
    );
    return fill == null ? SandBreathe(child: bar) : bar;
  }
}

class _SyncSweep extends StatefulWidget {
  const _SyncSweep({this.fraction});
  final double? fraction;

  @override
  State<_SyncSweep> createState() => _SyncSweepState();
}

class _SyncSweepState extends State<_SyncSweep> with SingleTickerProviderStateMixin {
  // One crossing; slow enough to read as calm, not busy.
  late final _clock = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final fill = widget.fraction?.clamp(0.0, 1.0);
    return SizedBox(
      height: 3,
      width: double.infinity,
      child: fill != null
          ? TweenAnimationBuilder<double>(
              tween: Tween(end: fill),
              duration: Motion.base,
              curve: Motion.linear,
              builder: (context, f, _) => CustomPaint(painter: _SyncSweepPainter(fill: f, line: c.text, track: c.hairline)),
            )
          : AnimatedBuilder(
              animation: _clock,
              builder: (context, _) => CustomPaint(
                painter: _SyncSweepPainter(at: _clock.value, line: c.text, track: c.hairline),
              ),
            ),
    );
  }
}

class _SyncSweepPainter extends CustomPainter {
  _SyncSweepPainter({this.at, this.fill, required this.line, required this.track});

  /// Where the highlight is in its crossing, 0 to 1; null when filling.
  final double? at;
  final double? fill;
  final Color line;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final stroke = Paint()
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, mid), Offset(size.width, mid), stroke..color = track);
    final f = fill;
    if (f != null) {
      if (f > 0) canvas.drawLine(Offset(0, mid), Offset(size.width * f, mid), stroke..color = line.withValues(alpha: 0.85));
      return;
    }
    // A highlight a third of the width, entering and leaving off the ends.
    final w = size.width / 3;
    final x = -w + (size.width + w) * at!;
    final rect = Rect.fromLTWH(x, 0, w, size.height);
    stroke.shader = LinearGradient(
      colors: [line.withValues(alpha: 0), line.withValues(alpha: 0.8), line.withValues(alpha: 0)],
    ).createShader(rect);
    canvas.drawLine(Offset(math.max(0, x), mid), Offset(math.min(size.width, x + w), mid), stroke);
  }

  @override
  bool shouldRepaint(_SyncSweepPainter old) => old.at != at || old.fill != fill || old.line != line || old.track != track;
}

/// [SandSyncBar] while a pull's sync runs, nothing otherwise: for a page with
/// no line 2 to say it in.
class SandPullBar extends StatelessWidget {
  const SandPullBar({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: SandPull.syncing,
    builder: (context, on, _) => on ? const SandSyncBar() : const SizedBox.shrink(),
  );
}
