// How the app's first frame comes in (docs/design/system.md, "The opening").
// The opening is not a separate screen: the tabs themselves arrive. Pages
// read one shared progress, [Opening.reveal], and use it to bring in the sky,
// stagger their content up, and count their numbers. Without an opening in
// the tree (tests, the design preview) everything shows at rest.

import 'package:flutter/widgets.dart';

import 'signal.dart';

/// The shared state of one opening.
class Opening {
  Opening(this.reveal);

  /// 0 before the app has appeared, 1 at rest.
  final Animation<double> reveal;

  /// Whether numbers count up with the reveal. Off while the overnight
  /// refill is playing: its number has already counted on the way in.
  bool counts = true;

  /// True while the refill's number is in flight to the hero, which keeps
  /// the hero's own number hidden until it lands.
  final heroHeld = ValueNotifier<bool>(false);

  /// On Today's Reserve number, so the refill knows where to land.
  final heroKey = GlobalKey(debugLabel: 'opening hero');

  // The reveal, in its own fractions of [revealLength].
  static const revealLength = Duration(milliseconds: 950);

  /// The sky's light comes up first.
  static double sky(double r) => Motion.settle.transform((r / 0.65).clamp(0.0, 1.0));

  /// Then content rises, 50 ms apart from the top.
  static double rise(double r, int order) {
    final start = 0.2 + order.clamp(0, 7) * 0.05;
    return Motion.settle.transform(((r - start) / 0.4).clamp(0.0, 1.0));
  }

  /// Numbers count with it.
  static double count(double r) => r >= 1 ? 1 : Motion.drawCurve.transform(((r - 0.3) / 0.6).clamp(0.0, 1.0));

  void dispose() => heroHeld.dispose();
}

class OpeningScope extends InheritedWidget {
  const OpeningScope({super.key, required this.opening, required super.child});
  final Opening opening;

  static Opening? of(BuildContext context) => context.getInheritedWidgetOfExactType<OpeningScope>()?.opening;

  @override
  bool updateShouldNotify(OpeningScope old) => old.opening != opening;
}

/// Fades its child in and lifts it into place during the opening; [order]
/// counts from the top of the page. Under Reduce Motion it only fades.
class OpeningRise extends StatelessWidget {
  const OpeningRise({super.key, required this.order, required this.child, this.rise = 10});
  final int order;
  final double rise;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final o = OpeningScope.of(context);
    if (o == null) return child;
    final still = Motion.still(context);
    // The wrappers stay in the tree at rest, so the page under them is never
    // rebuilt when the opening ends.
    return AnimatedBuilder(
      animation: o.reveal,
      child: child,
      builder: (context, child) {
        final r = o.reveal.value;
        final k = still ? r : Opening.rise(r, order);
        return Opacity(
          opacity: k,
          child: Transform.translate(offset: Offset(0, still ? 0 : (1 - k) * rise), child: child),
        );
      },
    );
  }
}

/// Hides the hero's number while the refill's copy of it is in flight.
class OpeningHero extends StatelessWidget {
  const OpeningHero({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final o = OpeningScope.of(context);
    if (o == null) return child;
    return KeyedSubtree(
      key: o.heroKey,
      child: ValueListenableBuilder<bool>(
        valueListenable: o.heroHeld,
        child: child,
        builder: (context, held, child) => Opacity(opacity: held ? 0 : 1, child: child),
      ),
    );
  }
}

/// The Overnight refill's colours (docs/design/brand.md): silver grains
/// falling, settling as this morning's Reserve. The painter in
/// screens/opening.dart reads these instead of its own sand hues.
@immutable
class RefillColors {
  const RefillColors({required this.grain, required this.rim, required this.top, required this.deep});

  /// A falling grain, and the texture in the settled level.
  final Color grain;

  /// The level's surface line.
  final Color rim;

  /// The level's fill at its surface, fading to [deep] at the bottom.
  final Color top;
  final Color deep;

  factory RefillColors.of(SignalColors c) {
    final dark = c.brightness == Brightness.dark;
    return RefillColors(
      grain: c.text.withValues(alpha: 0.9),
      rim: c.reserveHigh.withValues(alpha: 0.9),
      top: c.reserveHigh.withValues(alpha: dark ? 0.55 : 0.5),
      deep: c.reserveHigh.withValues(alpha: dark ? 0.08 : 0.1),
    );
  }
}
