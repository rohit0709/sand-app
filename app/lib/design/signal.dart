// Signal: the SAND design system.
//
// Rules (docs/design/design-language.md):
// - Colour carries data only. Chrome is neutral graphite; each metric owns
//   one hue. The accent (`sand`) is ink: it marks choice, never data. The
//   brand is a material, silver sand (docs/design/brand.md), not a colour.
// - Red is reserved for genuine warnings.
// - Every number uses Geist's tabular figures.
// - One hero per screen; everything else is quieter.

import 'dart:ui' show FontFeature, FontVariation, lerpDouble;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

/// Spacing, radii and durations. Same in light and dark.
abstract final class Space {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;

  /// Horizontal page gutter.
  static const gutter = 20.0;
}

abstract final class Radii {
  static const sm = 8.0;
  static const md = 14.0;
  static const lg = 24.0;
  static const xl = 28.0;
}

/// One set of timings, curves and distances for the whole app
/// (docs/design/motion.md). Sand settles: quick to start, long and soft to
/// stop, never past its place. Screens use the parts in sand_motion.dart
/// rather than these directly where they can.
abstract final class Motion {
  // Durations
  static const tap = Duration(milliseconds: 100);
  static const quick = Duration(milliseconds: 180);
  static const base = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 400);
  static const draw = Duration(milliseconds: 700);
  static const count = Duration(milliseconds: 800);

  /// The sky running from waking to now, on the day's first open.
  static const sunrise = Duration(milliseconds: 2400);
  static const stagger = Duration(milliseconds: 40);
  static const staggerMax = 6;

  /// Leaving is faster than arriving.
  static Duration out(Duration d) => d * 2 ~/ 3;

  // Curves
  static const settle = Cubic(0.22, 1, 0.36, 1);
  static const leave = Cubic(0.4, 0, 1, 1);
  static const move = Cubic(0.65, 0, 0.35, 1);
  static const drawCurve = Cubic(0.25, 1, 0.5, 1);

  /// Time itself only: timers and download progress.
  static const linear = Curves.linear;

  // On their way out (motion.md §8.3 step 4). Not marked @Deprecated yet:
  // `flutter analyze` would fail on every use in the screens until M11.
  /// Deprecated: use [settle].
  static const ease = settle;

  /// Deprecated: use [quick].
  static const fast = quick;

  // Springs for things the finger moves; critically damped, so never past.
  static final page = SpringDescription.withDampingRatio(mass: 1, stiffness: 273, ratio: 1); // 0.38 s
  static final drag = SpringDescription.withDampingRatio(mass: 1, stiffness: 504, ratio: 1); // 0.28 s

  // Distances
  static const rise = 8.0, shift = 12.0, step = 24.0, press = 0.97, pressCard = 0.98;

  // Reduce Motion
  static bool still(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or under Reduce Motion a cross-fade of at most 280 ms.
  static Duration of(BuildContext context, Duration d) => still(context) && d > base ? base : d;
}

/// Haptics mark choices and outcomes, never navigation. Reduce Motion leaves
/// them on: they are not motion.
abstract final class Feel {
  /// A tab, a segment, a chip, a day, a ruler tick, a scrub point.
  static void choose() => HapticFeedback.selectionClick();

  /// Saved: a set, a weight, a tag, Start pressed, a toggle.
  static void commit() => HapticFeedback.lightImpact();

  /// A session starts; long-press actions.
  static void start() => HapticFeedback.mediumImpact();

  /// A session finished, an export done.
  static void done() => HapticFeedback.successNotification();

  /// A sync or save failed.
  static void warn() => HapticFeedback.warningNotification();

  /// Live session cues felt through a pocket: round start and end, rest over.
  static void alert() => HapticFeedback.heavyImpact();
}

/// The metrics that own a colour.
enum Metric { reserve, recovery, sleep, strain, load, heart }

/// All colours, for one brightness. Read with `context.signal`.
@immutable
class SignalColors extends ThemeExtension<SignalColors> {
  const SignalColors({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.hairline,
    required this.hairlineStrong,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.sand,
    required this.recovery,
    required this.sleep,
    required this.rem,
    required this.strain,
    required this.load,
    required this.heart,
    required this.reserveLow,
    required this.reserveMid,
    required this.reserveHigh,
    required this.metal,
    required this.warning,
    required this.positive,
  });

  final Brightness brightness;
  final Color canvas;
  final Color surface;
  final Color surfaceRaised;
  final Color hairline;
  final Color hairlineStrong;
  final Color text;
  final Color textSecondary;
  final Color textTertiary;

  /// The accent: ink, the text colour (palette A, docs/design/palette.md).
  /// Choice only (buttons, selection, the active tab), never data.
  final Color sand;

  final Color recovery;
  final Color sleep;

  /// REM in the stage chart: a pale lilac inside the sleep family.
  final Color rem;

  final Color strain;
  final Color load;
  final Color heart;

  /// Reserve is one cyan: grey-cyan when drained, bright when full.
  final Color reserveLow;
  final Color reserveMid;
  final Color reserveHigh;

  /// The brushed metal of the icons, top to bottom. Stops in `sand_symbols.dart`.
  final List<Color> metal;

  /// Genuine warnings only (illness signal, sensor fault).
  final Color warning;

  /// "Better than your normal" deltas.
  final Color positive;

  // Palette A, Graphite (docs/design/palette.md, owner 2026-11-01). Neutral
  // greys; six data hues spread round the wheel, tuned in OKLCH to one
  // lightness per theme. Load is one hue: `strain` and `load` are equal.
  static const dark = SignalColors(
    brightness: Brightness.dark,
    canvas: Color(0xFF08090A),
    surface: Color(0xFF151618),
    surfaceRaised: Color(0xFF1F2022),
    hairline: Color(0xFF28292B),
    hairlineStrong: Color(0xFF37383A),
    text: Color(0xFFF1F2F2),
    textSecondary: Color(0xFFA9ABAD),
    textTertiary: Color(0xFF838587),
    sand: Color(0xFFF1F2F2), // ink
    recovery: Color(0xFF33D5A1), // green
    sleep: Color(0xFF9A96FE), // indigo
    rem: Color(0xFFE3BDF4), // lilac
    strain: Color(0xFFFF9A5F), // Load orange
    load: Color(0xFFFF9A5F),
    heart: Color(0xFFEA689F), // magenta
    reserveLow: Color(0xFF83969D), // cyan, drained
    reserveMid: Color(0xFF80B7CE),
    reserveHigh: Color(0xFF77D9FF), // cyan, full
    metal: [Color(0xFFE6E6E8), Color(0xFFC0C0C3), Color(0xFFD8D8DA), Color(0xFFA0A0A4)],
    warning: Color(0xFFF14445),
    positive: Color(0xFF33D5A1),
  );

  static const light = SignalColors(
    brightness: Brightness.light,
    // White cards on a grey page (1.23 : 1, plus hairline and shadow). Metric
    // hues 4.5 : 1 or more on cards; footnotes 5.3 : 1.
    canvas: Color(0xFFE6E8EA),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFEFF0F2),
    hairline: Color(0xFFDCDEE1),
    hairlineStrong: Color(0xFFC9CACD),
    text: Color(0xFF17181A),
    textSecondary: Color(0xFF545557),
    textTertiary: Color(0xFF6B6C6E),
    sand: Color(0xFF17181A), // ink
    recovery: Color(0xFF077556),
    sleep: Color(0xFF5C4BC4),
    rem: Color(0xFFAA72C2),
    strain: Color(0xFFB85604),
    load: Color(0xFFB85604),
    heart: Color(0xFFD12B7E),
    reserveLow: Color(0xFF5A696F),
    reserveMid: Color(0xFF477384),
    reserveHigh: Color(0xFF1880A0),
    metal: [Color(0xFF505256), Color(0xFF74767A), Color(0xFF47494D), Color(0xFF66686C)],
    warning: Color(0xFFBE1022),
    positive: Color(0xFF077556),
  );

  Color of(Metric m) => switch (m) {
    Metric.reserve => reserveHigh,
    Metric.recovery => recovery,
    Metric.sleep => sleep,
    Metric.strain => strain,
    Metric.load => load,
    Metric.heart => heart,
  };

  /// A card's shadows: the rim light along its top edge, if any, and in
  /// light mode a 0.5 pt hairline and a 1 pt shadow, so white cards lift off
  /// the grey page (palette.md §2).
  List<BoxShadow>? cardShadows({Color? rim}) {
    final light = brightness == Brightness.light;
    if (rim == null && !light) return null;
    return [
      if (light) BoxShadow(color: hairline, spreadRadius: 0.5),
      if (light) const BoxShadow(color: Color(0x0D14161A), blurRadius: 2, offset: Offset(0, 1)),
      if (rim != null) BoxShadow(color: rim.withValues(alpha: 0.45), offset: const Offset(0, -1)),
    ];
  }

  /// Reserve colour for a 0–100 value: drained → full.
  Color reserve(double value) {
    final t = (value.clamp(0, 100)) / 100;
    return t < 0.5
        ? Color.lerp(reserveLow, reserveMid, t / 0.5)!
        : Color.lerp(reserveMid, reserveHigh, (t - 0.5) / 0.5)!;
  }

  @override
  SignalColors copyWith() => this;

  @override
  SignalColors lerp(SignalColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return SignalColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      canvas: l(canvas, other.canvas),
      surface: l(surface, other.surface),
      surfaceRaised: l(surfaceRaised, other.surfaceRaised),
      hairline: l(hairline, other.hairline),
      hairlineStrong: l(hairlineStrong, other.hairlineStrong),
      text: l(text, other.text),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      sand: l(sand, other.sand),
      recovery: l(recovery, other.recovery),
      sleep: l(sleep, other.sleep),
      rem: l(rem, other.rem),
      strain: l(strain, other.strain),
      load: l(load, other.load),
      heart: l(heart, other.heart),
      reserveLow: l(reserveLow, other.reserveLow),
      reserveMid: l(reserveMid, other.reserveMid),
      reserveHigh: l(reserveHigh, other.reserveHigh),
      metal: t < 0.5 ? metal : other.metal,
      warning: l(warning, other.warning),
      positive: l(positive, other.positive),
    );
  }
}

extension SignalContext on BuildContext {
  SignalColors get signal => Theme.of(this).extension<SignalColors>()!;
}

/// Type scale. Text and the SAND wordmark in Geist, numbers in Geist Mono
/// with tabular figures.
abstract final class SignalType {
  // iOS text sizes (docs/design/system.md): 13 footnote, 15 subhead,
  // 17 body and headline, 22 title, 34 large title, 64 display. One face
  // (Geist); numbers use its tabular figures.
  static const _sans = 'Geist';
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle _t(
    double size,
    double weight, {
    double height = 1.3,
    double tracking = 0,
    bool tabular = false,
  }) => TextStyle(
    fontFamily: _sans,
    fontSize: size,
    height: height,
    letterSpacing: tracking,
    fontWeight: weight >= 500 ? FontWeight.w500 : FontWeight.w400,
    fontVariations: [FontVariation('wght', weight)],
    fontFeatures: tabular ? _tabular : null,
  );

  // Text.
  static final headline = _t(34, 500, height: 41 / 34, tracking: -0.5);
  static final title = _t(17, 500, height: 22 / 17);
  static final body = _t(17, 400, height: 24 / 17);
  static final bodyStrong = _t(17, 500, height: 24 / 17);
  static final label = _t(15, 400, height: 20 / 15);
  static final caption = _t(13, 400, height: 18 / 13);

  /// Small strong text (13, medium). No capitals, no tracking.
  static final overline = _t(13, 500, height: 18 / 13);

  // Brand. Letter spacing scales with size so the wordmark keeps its shape.
  static TextStyle wordmark(double size) => _t(size, 400, height: 1.0, tracking: size * 0.4);
  static TextStyle tagline(double size) => _t(size, 450, height: 1.0, tracking: size * 0.18);

  // Numbers, tabular.
  static final heroNumber = _t(64, 500, height: 1.0, tracking: -1.9, tabular: true);
  static final bigNumber = _t(22, 500, height: 28 / 22, tracking: -0.2, tabular: true);
  static final number = _t(17, 400, height: 24 / 17, tabular: true);
  static final smallNumber = _t(13, 400, height: 18 / 13, tabular: true);
  static final axis = _t(12, 420, height: 1.2, tabular: true);
}

ThemeData signalTheme(SignalColors c) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: c.brightness,
    fontFamily: 'Geist',
    scaffoldBackgroundColor: c.canvas,
    canvasColor: c.canvas,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.sand,
      brightness: c.brightness,
      surface: c.surface,
    ).copyWith(primary: c.text, onPrimary: c.canvas, outline: c.hairline),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.sand,
      selectionColor: c.sand.withValues(alpha: 0.3),
      selectionHandleColor: c.sand,
    ),
    dividerTheme: DividerThemeData(color: c.hairline, thickness: 0.5, space: 0.5),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      modalBackgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
      dragHandleColor: c.hairlineStrong,
      dragHandleSize: const Size(36, 5),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    extensions: [c],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.surfaceRaised,
      contentTextStyle: SignalType.label.copyWith(color: c.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
    ),
  );
}

/// Linear interpolation helper for painters.
double lerp(double a, double b, double t) => lerpDouble(a, b, t)!;
