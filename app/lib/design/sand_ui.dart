// The SAND design system's building blocks (docs/design/system.md).
//
// Every tab is built from these, in one order: header, hero, one chart, up
// to three sections, links. Spacing, type and colour come only from the
// scales below; a screen that needs something new adds it here first.

import 'dart:math' as math;
import 'dart:ui' show FontFeature, FontVariation, ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import 'sand_gaps.dart';
import 'sand_icons.dart';
import 'sand_motion.dart';
import 'sand_motion_nav.dart';
import 'sand_opening.dart';
import 'sand_tab_icons.dart';
import 'sand_tide.dart';
import 'signal.dart';

part 'sand_ui_header.dart';
part 'sand_ui_blocks.dart';
part 'sand_ui_controls.dart';
part 'sand_ui_strips.dart';

/// Spacing: 4, 8, 12, 16, 24, 32, 48, 64. Nothing else.
abstract final class Gap {
  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s24 = 24.0;
  static const s32 = 32.0;
  static const s48 = 48.0;
  static const s64 = 64.0;

  /// Screen margin.
  static const margin = 20.0;

  /// Room left under the content for the floating tab bar.
  static const tabBar = 120.0;
}

/// Type: Geist, tabular figures, sizes mapped to iOS text styles.
abstract final class SandType {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle _t(double size, double lineHeight, double weight, {double tracking = 0}) => TextStyle(
        fontFamily: 'Geist',
        fontSize: size,
        height: lineHeight / size,
        letterSpacing: size * tracking,
        fontWeight: weight >= 500 ? FontWeight.w500 : FontWeight.w400,
        fontVariations: [FontVariation('wght', weight)],
        fontFeatures: _tabular,
      );

  /// The hero number, once per screen.
  static final display = _t(64, 64, 500, tracking: -0.03);
  static final largeTitle = _t(34, 41, 500, tracking: -0.015);
  static final title = _t(22, 28, 500, tracking: -0.01);
  static final headline = _t(17, 22, 500);
  static final body = _t(17, 24, 400);
  static final subhead = _t(15, 20, 400);
  static final footnote = _t(13, 18, 400);
  static final tabLabel = _t(11, 13, 500);
}

/// Each tab leads with one hue.
enum Tone { today, sleep, activity, nutrition, data }

extension ToneColors on SignalColors {
  Color tone(Tone t) => switch (t) {
        Tone.today => sand,
        Tone.sleep => sleep,
        Tone.activity => strain,
        Tone.nutrition => recovery,
        Tone.data => sand,
      };

  /// A Reading's sky from its hero's hue: the hue itself in dark, a pale tint
  /// of it in light (see [skyLight]).
  Color skyFor(Color hue) => brightness == Brightness.dark ? hue : Color.lerp(hue, const Color(0xFFFFFFFF), 0.6)!;

  /// The hue behind a tab's sky: Today is Reserve; Data is plain light.
  Color _skyHue(Tone t) => switch (t) {
        Tone.today => reserveHigh,
        Tone.data => brightness == Brightness.dark ? text.withValues(alpha: 0.5) : const Color(0xFFFFFFFF),
        _ => tone(t),
      };

  /// The colour of the light in the tab's sky (docs/design/brand.md). In
  /// dark it is the tab's hue glowing on graphite; in light a pale tint of
  /// it, since a wash of the deep light-mode hue would read as a smudge
  /// rather than light.
  Color skyLight(Tone t) {
    final hue = _skyHue(t);
    return brightness == Brightness.dark ? hue : Color.lerp(hue, const Color(0xFFFFFFFF), 0.78)!;
  }
}

/// A tab's page: the sky behind the header and hero, a large title with up to
/// two controls (or a [PeriodHeader]), the content, pull to sync, and room for
/// the tab bar.
class SandPage extends StatefulWidget {
  const SandPage({
    super.key,
    required this.title,
    required this.tone,
    required this.children,
    this.actions = const [],
    this.onTitleTap,
    this.onRefresh,
    this.subtitle,
    this.turn,
    this.header,
    this.leading,
    this.quietSky = false,
    this.window,
    this.onWindow = 0,
  });

  final String title;
  final Tone tone;
  final List<Widget> actions;
  final List<Widget> children;

  /// Tapping the title (Today and Sleep: pick a day).
  final VoidCallback? onTitleTap;

  /// Pull down to sync.
  final Future<void> Function()? onRefresh;

  /// Under the title: the week strip on Today and Sleep.
  final Widget? subtitle;

  /// The day shown, when the page moves between days: a change plays a
  /// short arrival on the content under the subtitle.
  final Object? turn;

  /// A [PeriodHeader]. When set, it replaces the large title and [subtitle].
  final Widget? header;

  /// Above the title, on a pushed page: a `BackLink`.
  final Widget? leading;

  /// The sky stops at 25 % of the first screen instead of 40 %.
  final bool quietSky;

  /// Drawn behind the top of the page instead of the sky: Today's beach
  /// ([TideBeach], from [Tide.above] over the top of the screen).
  final Widget? window;

  /// How many of [children] sit on the [window] with the header; the rest
  /// start at [Tide.windowBottom] or lower.
  final int onWindow;

  @override
  State<SandPage> createState() => _SandPageState();
}

class _SandPageState extends State<SandPage> {
  final _offset = ValueNotifier<double>(0);

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0) _offset.value = n.metrics.pixels;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: c.canvas,
      body: Stack(
        children: [
          Positioned.fill(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: _PageScroll(
                offset: _offset,
                child: CustomScrollView(
                  physics: const SandPullPhysics(),
                  slivers: [
                    if (widget.onRefresh != null) SandPull(onRefresh: widget.onRefresh),
                    SliverToBoxAdapter(
                      // The sky may reach past a short page (an empty state):
                      // it fades out on its own, so it is never clipped.
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          if (widget.window != null)
                            Positioned(top: -Tide.above, left: 0, right: 0, height: TideBeach.height, child: widget.window!)
                          else
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: (top + 400) * (widget.quietSky ? 25 / 40 : 1),
                              child: IgnorePointer(child: _OpeningSky(c.skyLight(widget.tone), c.canvas, c.brightness)),
                            ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(Gap.margin, top + Gap.s8, Gap.margin, Gap.tabBar),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (widget.window != null)
                                  ConstrainedBox(
                                    // The sand has turned into the page by here: the
                                    // first card may start on it.
                                    constraints: BoxConstraints(minHeight: Tide.windowBottom - top - Gap.s8 - Gap.s24),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        if (widget.header != null) OpeningRise(order: 0, child: widget.header!),
                                        for (final (i, w) in widget.children.take(widget.onWindow).indexed)
                                          OpeningRise(order: 1 + i, child: w),
                                      ],
                                    ),
                                  )
                                else if (widget.header != null)
                                  OpeningRise(order: 0, child: widget.header!)
                                else ...[
                                  if (widget.leading != null)
                                    Align(alignment: Alignment.centerLeft, child: OpeningRise(order: 0, child: widget.leading!)),
                                  OpeningRise(
                                    order: 0,
                                    child: SizedBox(
                                      height: 44,
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: widget.onTitleTap,
                                              child: Align(
                                                alignment: Alignment.centerLeft,
                                                child: Text(widget.title,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: SandType.largeTitle.copyWith(color: c.text)),
                                              ),
                                            ),
                                          ),
                                          for (final (i, a) in widget.actions.indexed) ...[
                                            if (i > 0) const SizedBox(width: Gap.s8),
                                            a,
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (widget.subtitle != null) OpeningRise(order: 1, child: widget.subtitle!),
                                ],
                                SandArrive(
                                  turn: widget.turn,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      for (final (i, w) in widget.children.indexed)
                                        if (widget.window == null || i >= widget.onWindow) OpeningRise(order: 2 + i, child: w),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // On top of the page, so it doesn't move when the bar comes.
                          if (widget.onRefresh != null && widget.header == null && widget.leading == null)
                            Positioned(
                              top: top + Gap.s8 + 46,
                              left: Gap.margin,
                              right: Gap.margin,
                              child: const SandPullBar(),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Under the clock: once content scrolls up, a blur keeps it from
          // running beneath the status bar.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: top + Gap.s8,
            child: IgnorePointer(
              child: ValueListenableBuilder<double>(
                valueListenable: _offset,
                builder: (context, o, _) {
                  final bar = AnimatedOpacity(
                    duration: Motion.quick,
                    opacity: o > 8 ? 1 : 0,
                    child: ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.canvas.withValues(alpha: 0.72),
                            border: Border(bottom: BorderSide(color: c.hairline, width: 0.5)),
                          ),
                        ),
                      ),
                    ),
                  );
                  // On the blur the clock takes the page's ink, not a
                  // window's: white on a light page would vanish.
                  if (o <= 8) return bar;
                  return AnnotatedRegion<SystemUiOverlayStyle>(
                    value: c.brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
                    child: bar,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The page's scroll offset, for a [PeriodHeader] that closes when the page
/// scrolls away from it.
class _PageScroll extends InheritedNotifier<ValueNotifier<double>> {
  const _PageScroll({required ValueNotifier<double> offset, required super.child}) : super(notifier: offset);
}

/// The light in the top-left of a tab, with fine grain; it fades into the
/// canvas so the content below sits on plain ground.
class SkyPainter extends CustomPainter {
  SkyPainter(this.light, this.canvas, this.brightness, [this.amount = 1]);
  final Color light;
  final Color canvas;
  final Brightness brightness;

  /// How far the light has come up (the opening); 1 at rest. The grain
  /// drifts down into place as it does.
  final double amount;

  static final _grain = () {
    final r = math.Random(7);
    return [for (var i = 0; i < 2600; i++) Offset(r.nextDouble(), r.nextDouble())];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final dark = brightness == Brightness.dark;
    final rect = Offset.zero & size;
    final glow = RadialGradient(
      center: const Alignment(-0.95, -1.05),
      radius: 1.25,
      colors: [
        light.withValues(alpha: (dark ? 0.26 : 0.95) * amount),
        light.withValues(alpha: (dark ? 0.08 : 0.38) * amount),
        light.withValues(alpha: 0),
      ],
      stops: const [0, 0.45, 1],
    );
    // Fade the whole sky out towards the bottom of its area, so the glow
    // never ends in a visible edge (it is strong in light mode).
    canvas.saveLayer(rect, Paint());
    canvas.drawRect(rect, Paint()..shader = glow.createShader(rect));
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );
    canvas.restore();
    // Grain, strongest where the light is and gone by the bottom.
    if (amount <= 0) return;
    final dot = Paint();
    final fall = (1 - amount) * 24;
    for (final p in _grain) {
      final x = p.dx * size.width, y = p.dy * size.height - fall * (0.5 + p.dx);
      final fade = (1 - p.dy) * (1 - p.dx * 0.6);
      // Neutral grain: silver sand, never brown (brand.md).
      dot.color = (dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000)).withValues(alpha: (dark ? 0.07 : 0.05) * fade * amount);
      canvas.drawRect(Rect.fromLTWH(x, y, 1, 1), dot);
    }
  }

  @override
  bool shouldRepaint(SkyPainter old) => old.light != light || old.brightness != brightness || old.amount != amount;
}

/// The sky, brought up by the opening when there is one.
class _OpeningSky extends StatelessWidget {
  const _OpeningSky(this.light, this.canvas, this.brightness);
  final Color light;
  final Color canvas;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final o = OpeningScope.of(context);
    if (o == null) return CustomPaint(painter: SkyPainter(light, canvas, brightness));
    return AnimatedBuilder(
      animation: o.reveal,
      builder: (context, _) => CustomPaint(painter: SkyPainter(light, canvas, brightness, Opening.sky(o.reveal.value))),
    );
  }
}

