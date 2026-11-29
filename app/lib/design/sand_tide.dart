import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'signal.dart';

/// Your day's window: the beach behind the top of Today (spec
/// `docs/design/your-day-tide.md`, "one quiet window"). Sky, sun, moon and sea
/// follow the real time and place; Reserve is the tide line.
///
/// Geometry is in points from the top of the screen.
abstract final class Tide {
  /// The horizon.
  static const horizon = 330.0;

  /// The tide line at Reserve 0 and at 100.
  static const shoreLow = horizon + 12;
  static const shoreHigh = 440.0;

  /// Where the content under the window starts.
  static const windowBottom = 452.0;

  /// The sun's arc, from the horizon to its height at 90°. Low enough that
  /// the sun stays under the number beside Reserve.
  static const arc = 44.0;

  /// Scene above the top of the screen, so pull to sync shows sky.
  static const above = 240.0;

  /// The fade into the page runs this far below where it starts.
  static const fade = 64.0;

  /// How far the painted scene reaches below the screen's top.
  static const below = 456.0 + fade;

  /// [at] is the scene's horizon, when the words on the sky push it lower.
  static double shoreOf(double reserve, {double at = horizon}) =>
      at + 12 + (reserve.clamp(0, 100) / 100) * (shoreHigh - at - 12);

  /// The lowest the horizon goes for words on the sky, so the sea keeps a
  /// band for the tide.
  static const horizonLowest = 372.0;
}

/// A latitude and longitude in degrees.
typedef SkyPlace = ({double lat, double lon});

/// No fix yet: the sun's longitude from the time zone, a mid latitude. The
/// sky is right to within half an hour or so; a real fix replaces it.
SkyPlace skyPlaceFromZone(DateTime now) => (lat: 20, lon: now.timeZoneOffset.inMinutes / 4);

// ---- Sun and moon, no network. Sun: NOAA/Meeus low precision. Moon: the
// Astronomical Almanac's low-precision series. ----

const _d2r = math.pi / 180, _r2d = 180 / math.pi;
double _sin(double d) => math.sin(d * _d2r);
double _cos(double d) => math.cos(d * _d2r);
double _tan(double d) => math.tan(d * _d2r);
double _mod360(double x) => ((x % 360) + 360) % 360;
double _wrap180(double x) {
  final m = _mod360(x);
  return m > 180 ? m - 360 : m;
}

double _julian(DateTime t) => t.millisecondsSinceEpoch / 86400000 + 2440587.5;
double _gmst(double jd) {
  final d = jd - 2451545, tt = d / 36525;
  return _mod360(280.46061837 + 360.98564736629 * d + 0.000387933 * tt * tt);
}

({double ra, double dec}) _eq(double lambda, double beta, double eps) {
  final x = _cos(beta) * _cos(lambda);
  final y = _cos(eps) * _cos(beta) * _sin(lambda) - _sin(eps) * _sin(beta);
  final z = _sin(eps) * _cos(beta) * _sin(lambda) + _cos(eps) * _sin(beta);
  return (ra: _mod360(math.atan2(y, x) * _r2d), dec: math.asin(z) * _r2d);
}

({double ra, double dec, double lambda}) _sunPos(double jd) {
  final tt = (jd - 2451545) / 36525;
  final l0 = _mod360(280.46646 + 36000.76983 * tt + 0.0003032 * tt * tt);
  final m = _mod360(357.52911 + 35999.05029 * tt - 0.0001537 * tt * tt);
  final c = (1.914602 - 0.004817 * tt) * _sin(m) + (0.019993 - 0.000101 * tt) * _sin(2 * m) + 0.000289 * _sin(3 * m);
  final om = 125.04 - 1934.136 * tt;
  final lambda = l0 + c - 0.00569 - 0.00478 * _sin(om);
  final eps = 23.439291 - 0.0130042 * tt + 0.00256 * _cos(om);
  final e = _eq(lambda, 0, eps);
  return (ra: e.ra, dec: e.dec, lambda: lambda);
}

({double ra, double dec, double lambda, double par}) _moonPos(double jd) {
  final tt = (jd - 2451545) / 36525;
  final lambda = 218.32 + 481267.881 * tt + 6.29 * _sin(135.0 + 477198.87 * tt) - 1.27 * _sin(259.3 - 413335.36 * tt) +
      0.66 * _sin(235.7 + 890534.22 * tt) + 0.21 * _sin(269.9 + 954397.74 * tt) -
      0.19 * _sin(357.5 + 35999.05 * tt) - 0.11 * _sin(186.5 + 966404.03 * tt);
  final beta = 5.13 * _sin(93.3 + 483202.02 * tt) + 0.28 * _sin(228.2 + 960400.89 * tt) -
      0.28 * _sin(318.3 + 6003.15 * tt) - 0.17 * _sin(217.6 - 407332.21 * tt);
  final par = 0.9508 + 0.0518 * _cos(135.0 + 477198.87 * tt) + 0.0095 * _cos(259.3 - 413335.36 * tt) +
      0.0078 * _cos(235.7 + 890534.22 * tt) + 0.0028 * _cos(269.9 + 954397.74 * tt);
  final e = _eq(lambda, beta, 23.439291 - 0.0130042 * tt);
  return (ra: e.ra, dec: e.dec, lambda: _mod360(lambda), par: par);
}

/// Where a body is: its hour angle (degrees, negative east of the meridian)
/// and its altitude as seen (0 is rise and set).
typedef SkyBody = ({double hourAngle, double alt});

SkyBody sunAt(DateTime t, SkyPlace p) {
  final jd = _julian(t), s = _sunPos(jd);
  final h = _wrap180(_gmst(jd) + p.lon - s.ra);
  final alt = math.asin(_sin(p.lat) * _sin(s.dec) + _cos(p.lat) * _cos(s.dec) * _cos(h)) * _r2d;
  return (hourAngle: h, alt: alt + 0.833);
}

/// The moon, with how much of it is lit (0–1), its phase angle and the
/// direction of its lit limb on the screen (degrees).
typedef MoonBody = ({double hourAngle, double alt, double illum, double phase, double limbTilt});

MoonBody moonAt(DateTime t, SkyPlace p) {
  final jd = _julian(t), m = _moonPos(jd), s = _sunPos(jd);
  final h = _wrap180(_gmst(jd) + p.lon - m.ra);
  final geo = math.asin(_sin(p.lat) * _sin(m.dec) + _cos(p.lat) * _cos(m.dec) * _cos(h)) * _r2d;
  final dRa = s.ra - m.ra;
  final psi = math.acos((_sin(s.dec) * _sin(m.dec) + _cos(s.dec) * _cos(m.dec) * _cos(dRa)).clamp(-1.0, 1.0)) * _r2d;
  final earthMoon = 6378.14 / _sin(m.par), earthSun = 149597870.0;
  final i = math.atan2(earthSun * _sin(psi), earthMoon - earthSun * _cos(psi)) * _r2d;
  final chi = math.atan2(_cos(s.dec) * _sin(dRa), _sin(s.dec) * _cos(m.dec) - _cos(s.dec) * _sin(m.dec) * _cos(dRa)) * _r2d;
  final q = math.atan2(_sin(h), _tan(p.lat) * _cos(m.dec) - _sin(m.dec) * _cos(h)) * _r2d;
  return (hourAngle: h, alt: geo - m.par * _cos(geo) + 0.57, illum: (1 + _cos(i)) / 2, phase: i, limbTilt: chi - q);
}

// ---- Colours, keyed by the sun's altitude in degrees ----

typedef _Rgb = List<double>;
_Rgb _hex(int v) => [((v >> 16) & 255).toDouble(), ((v >> 8) & 255).toDouble(), (v & 255).toDouble()];
_Rgb _mixc(_Rgb a, _Rgb b, double t) => [for (var i = 0; i < 3; i++) a[i] + (b[i] - a[i]) * t];
double _lum(_Rgb c) => (0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]) / 255;
double _sm(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// How much of a disc at scene height [y] may show with a scale's bar at
/// [avoid]: a disc on the bar reads as its knob, and under its labels it
/// fights them, so near it only the glow stays.
double _clear(double y, double? avoid) =>
    avoid == null ? 1 : 1 - _sm(-26, -14, y - avoid) * (1 - _sm(34, 44, y - avoid));

// Altitude, then top of sky, horizon, sea, sand, sun.
final _pal = [
  (-18.0, [0x04060D, 0x0B1020, 0x05080F, 0x34343A, 0x000000]),
  (-10.0, [0x081029, 0x1E2549, 0x080D20, 0x3D3D46, 0x000000]),
  (-5.0, [0x14204A, 0x5C5079, 0x141C38, 0x55515B, 0xC46A5A]),
  (-1.5, [0x22396D, 0xD98868, 0x2D3758, 0x8A7D7C, 0xFF7A45]),
  (2.0, [0x2F5590, 0xF2AE7C, 0x36507A, 0xBFAE9F, 0xFF9050]),
  (7.0, [0x3A6BAA, 0xF4CFA4, 0x36628E, 0xD8CBBB, 0xFFBE7A]),
  (16.0, [0x3876BC, 0xDCE3E6, 0x2B6A9C, 0xE3DDD3, 0xFFE7C4]),
  (35.0, [0x2E6FBE, 0xC9DFF0, 0x226598, 0xE9E5DD, 0xFFF8EC]),
  (80.0, [0x2869BC, 0xBCD8EF, 0x1D6196, 0xEDEAE3, 0xFFFFFF]),
].map((e) => (e.$1, [for (final v in e.$2) _hex(v)])).toList();
final _moonlit = [0x0F1C3C, 0x2E3C62, 0x101B33, 0x575B68].map(_hex).toList();

List<_Rgb> _palette(double alt, double moonlight) {
  var i = 1;
  while (i < _pal.length - 1 && alt > _pal[i].$1) {
    i++;
  }
  final a = _pal[i - 1], b = _pal[i];
  final k = ((alt - a.$1) / (b.$1 - a.$1)).clamp(0.0, 1.0);
  final out = [for (var j = 0; j < 5; j++) _mixc(a.$2[j], b.$2[j], k)];
  for (var j = 0; j < 4; j++) {
    out[j] = _mixc(out[j], _moonlit[j], moonlight * 0.32);
  }
  return out;
}

/// Everything the window draws at one moment, and the ink for words on it.
@immutable
class TideScene {
  factory TideScene.at({
    required DateTime moment,
    required SkyPlace place,
    required double? reserve,
    required SignalColors colors,
    double width = 393,
    double mist = 0,
    double? avoid,
    double horizon = Tide.horizon,
    double? sandTo,
  }) {
    final sun = sunAt(moment, place), moon = moonAt(moment, place);
    final day = _sm(-4, 6, sun.alt), moonUp = _sm(-1, 2, moon.alt), ml = moonUp * moon.illum * (1 - day);
    final p = _palette(sun.alt, ml);
    final dark = colors.brightness == Brightness.dark;
    final expo = dark ? 0.74 : 0.97;
    double x(double h) => width / 2 + (h / 92) * (width / 2 - 22);
    double y(double alt) => horizon - Tide.arc * math.sin(math.max(alt, -12) * _d2r);
    // Ink follows the scene, not the theme.
    final sky = _mixc(p[1], p[0], math.pow(((Tide.horizon - 190) / Tide.horizon).clamp(0.0, 1.0), 0.6).toDouble());
    // Measured at one exposure for both themes: the same sky gets the same ink.
    final skyL = _lum([for (final v in sky) v * 0.86]);
    return TideScene._(
      top: p[0],
      hor: p[1],
      sea: p[2],
      sand: p[3],
      sunColor: p[4],
      page: colors.canvas,
      sun: Offset(x(sun.hourAngle), y(sun.alt)),
      sunStrength: _sm(-1.5, 1, sun.alt),
      sunDisc: _clear(y(sun.alt), avoid),
      sunAlt: sun.alt,
      moon: Offset(x(moon.hourAngle), y(moon.alt)),
      moonStrength: moonUp * (0.3 + 0.7 * moon.illum) * (1 - day * 0.96),
      moonBody: moon,
      moonDisc: _clear(y(moon.alt), avoid),
      day: day,
      twilight: _sm(-13, -2, sun.alt) * (1 - _sm(-2, 3, sun.alt)),
      night: _sm(-6, -14, sun.alt) * (1 - ml * 0.5),
      lit: (_sm(-6, 8, sun.alt) + ml * 0.4 + 0.1).clamp(0.0, 1.0),
      horizon: horizon,
      shore: Tide.shoreOf(reserve ?? 50, at: horizon),
      exposure: expo,
      mist: mist,
      inkDark: skyL > 0.6,
      skyLight: skyL,
      sandInkDark: _lum([for (final v in p[3]) v * expo]) > 0.45,
      sandTo: sandTo,
    );
  }

  const TideScene._({
    required this.top,
    required this.hor,
    required this.sea,
    required this.sand,
    required this.sunColor,
    required this.page,
    required this.sun,
    required this.sunStrength,
    this.sunDisc = 1,
    this.moonDisc = 1,
    required this.sunAlt,
    required this.moon,
    required this.moonStrength,
    required this.moonBody,
    required this.day,
    required this.twilight,
    required this.night,
    required this.lit,
    required this.horizon,
    required this.shore,
    required this.exposure,
    required this.mist,
    required this.inkDark,
    required this.skyLight,
    required this.sandInkDark,
    this.sandTo,
  });

  final List<double> top, hor, sea, sand, sunColor;
  final Color page;
  final Offset sun, moon;
  /// Where sea meets sky: [Tide.horizon], or lower when the words need it.
  final double horizon;

  /// How much of the sun's disc shows (its glow always does).
  final double sunDisc, moonDisc;
  final double sunStrength, sunAlt, moonStrength, day, twilight, night, lit, shore, exposure, mist;
  final MoonBody moonBody;

  /// The sky behind the words is light: dark ink.
  final bool inkDark;
  final double skyLight;

  /// The sand is light: dark marks on it.
  final bool sandInkDark;

  /// In a card: the sand stays solid down to here (scene points) and fades
  /// only past it, so the card's edge cuts the beach instead of the page
  /// showing through. Null: the sand fades into the page under the tide.
  final double? sandTo;
  Color get sandInk => sandInkDark ? const Color(0xD917181A) : const Color(0xE6FFFFFF);

  /// Words on the sky.
  Color get ink => inkDark ? const Color(0xFF17181A) : const Color(0xFFFFFFFF);
  Color get ink2 => inkDark ? const Color(0xB317181A) : const Color(0xC7FFFFFF);
  Color get ink3 => inkDark ? const Color(0x7317181A) : const Color(0x8CFFFFFF);
  Color get inkLine => inkDark ? const Color(0x4017181A) : const Color(0x4DFFFFFF);

  /// Reserve, Sleep and Load hues that read on the sky.
  /// On a mid blue day sky cyan is lost: the line is white there.
  Color get reserve => inkDark
      ? const Color(0xFF0B6F94)
      : skyLight < 0.3
      ? const Color(0xFF8FE3FF)
      : const Color(0xFFFFFFFF);
  Color get sleep => skyLight > 0.45 ? const Color(0xFF5C4BC4) : const Color(0xFFB9B6FF);
  Color get load => inkDark ? const Color(0xFFB85604) : const Color(0xFFFFB07F);

  /// The status bar over the window.
  SystemUiOverlayStyle get statusBar => inkDark ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light;

  /// The window's light for other tabs' corner glow: 35 % of it, in [hue].
  Color glowIn(Color hue) {
    final light = _mixc(hor, sunColor, 0.3 * _sm(-2, 8, sunAlt));
    return Color.lerp(hue, Color.fromARGB(255, light[0].round(), light[1].round(), light[2].round()), 0.35)!;
  }
}

/// Words over the window: the page's text colours swapped for the scene's ink.
class TideInk extends StatelessWidget {
  const TideInk({super.key, required this.scene, required this.child});
  final TideScene scene;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = context.signal;
    final s = scene;
    final ink = SignalColors(
      // Icons brush their silver by brightness: light ink on a dark sky.
      brightness: s.inkDark ? Brightness.light : Brightness.dark,
      canvas: c.canvas,
      surface: c.surface,
      surfaceRaised: c.surfaceRaised,
      hairline: s.inkLine,
      hairlineStrong: s.inkLine,
      text: s.ink,
      textSecondary: s.ink2,
      textTertiary: s.ink3,
      sand: s.ink,
      recovery: c.recovery,
      sleep: s.sleep,
      rem: c.rem,
      strain: s.load,
      load: s.load,
      heart: c.heart,
      reserveLow: c.reserveLow,
      reserveMid: c.reserveMid,
      reserveHigh: s.reserve,
      // The brushed sheet is cached by brightness, so the metal must match it.
      metal: s.inkDark ? SignalColors.light.metal : SignalColors.dark.metal,
      warning: c.warning,
      positive: c.positive,
    );
    return Theme(
      data: theme.copyWith(extensions: [...theme.extensions.values.where((e) => e is! SignalColors), ink]),
      child: DefaultTextStyle.merge(style: TextStyle(color: s.ink), child: child),
    );
  }
}

/// Puts back the page's own colours inside a [TideInk] (a card that drops
/// down from the header sits on the page, not on the sky).
class TidePageInk extends StatelessWidget {
  const TidePageInk({super.key, required this.theme, required this.child});
  final ThemeData theme;
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(data: theme, child: child);
}

/// The window itself: one shader, sized from [Tide.above] over the top of
/// the screen to [Tide.below], fading into the page. Waves move while it is
/// on screen, except under Reduce Motion.
class TideBeach extends StatefulWidget {
  const TideBeach({super.key, required this.scene});
  final TideScene scene;

  /// The height to give it, placed [Tide.above] over the top of the screen.
  static const height = Tide.above + Tide.below;

  @override
  State<TideBeach> createState() => _TideBeachState();
}

class _TideBeachState extends State<TideBeach> with SingleTickerProviderStateMixin {
  static Future<ui.FragmentProgram>? _load;
  static ui.FragmentProgram? _program;

  late final _clock = ValueNotifier<double>(0);
  late final _ticker = createTicker((e) => _clock.value = e.inMicroseconds / 1e6);
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    if (_program != null) {
      _shader = _program!.fragmentShader();
    } else {
      _load ??= ui.FragmentProgram.fromAsset('shaders/tide.frag');
      _load!.then((p) {
        _program = p;
        if (mounted) setState(() => _shader = p.fragmentShader());
      }, onError: (_) {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = Motion.still(context);
    if (still && _ticker.isActive) _ticker.stop();
    if (!still && !_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: const Size(double.infinity, TideBeach.height),
        painter: _TidePainter(
          scene: widget.scene,
          shader: _shader,
          clock: _clock,
          dpr: MediaQuery.devicePixelRatioOf(context),
        ),
      ),
    );
  }
}

class _TidePainter extends CustomPainter {
  _TidePainter({required this.scene, required this.shader, required this.clock, required this.dpr}) : super(repaint: clock);
  final TideScene scene;
  final ui.FragmentShader? shader;
  final ValueNotifier<double> clock;
  final double dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    final sh = shader;
    final rect = Offset.zero & size;
    if (sh == null) {
      // Until the shader is ready: the sky's gradient into the page.
      Color c(List<double> v) => Color.fromARGB(255, (v[0] * s.exposure).round(), (v[1] * s.exposure).round(), (v[2] * s.exposure).round());
      final h = size.height;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), [c(s.top), c(s.hor), c(s.sea), s.page], [
            0,
            (Tide.above + s.horizon) / h,
            (Tide.above + s.shore) / h,
            (Tide.above + Tide.below) / h,
          ]),
      );
      return;
    }
    var i = 0;
    void f(double v) => sh.setFloat(i++, v);
    void rgb(List<double> v) {
      for (final x in v) {
        f(x / 255);
      }
    }

    void color(Color v) => [v.r, v.g, v.b].forEach(f);
    final fade0 = s.sandTo ?? (s.shore + 16).clamp(392.0, 456.0);
    void four(double a, double b, double c, double d) {
      f(a);
      f(b);
      f(c);
      f(d);
    }

    four(size.width, size.height, dpr, Tide.above);
    four(clock.value, size.width, s.twilight, s.day);
    four(s.horizon, s.shore, fade0, fade0 + Tide.fade);
    four(s.mist, s.exposure, 3.5, 1); // swash, waves
    four(s.lit, s.night, 0.86, 0); // saturation
    for (final v in [s.top, s.hor, s.sea, s.sand, s.sunColor]) {
      rgb(v);
      f(0);
    }
    color(s.page);
    f(0);
    four(s.sun.dx, s.sun.dy, s.sunStrength, s.sunDisc);
    four(s.moon.dx, s.moon.dy, s.moonStrength, 0);
    canvas.drawRect(rect, Paint()..shader = sh);
    _moon(canvas, size);
  }

  /// The moon, lit on the sun's side, above the horizon at night.
  void _moon(Canvas canvas, Size size) {
    final s = scene;
    final m = s.moonBody;
    if (m.alt < -1 || s.sunAlt > 0 || (s.moon - s.sun).distance < 26) return;
    final fade = _sm(-1, 2, m.alt) * _sm(0, -5, s.sunAlt) * s.moonDisc;
    if (fade <= 0) return;
    const r = 9.0;
    final at = s.moon.translate(0, Tide.above);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, size.width, Tide.above + scene.horizon));
    canvas.translate(at.dx, at.dy);
    // The lit limb points at the sun; the prototype's convention, screen y down.
    final th = m.limbTilt * _d2r;
    canvas.rotate(math.atan2(-math.cos(th), -math.sin(th)));
    final tint = Color.lerp(const Color(0xFFEFF1F4), const Color(0xFFF2B98A), (1 - _sm(0, 12, m.alt)) * 0.8)!;
    canvas.drawCircle(Offset.zero, r, Paint()..color = const Color(0xFF0B1020).withValues(alpha: 0.35 * fade));
    final k = math.cos(m.phase * _d2r); // 1 full, -1 new
    final lit = Path()
      ..moveTo(0, -r)
      ..arcToPoint(const Offset(0, r), radius: const Radius.circular(r))
      ..arcToPoint(const Offset(0, -r), radius: Radius.elliptical(math.max(r * k.abs(), 0.01), r), clockwise: k > 0);
    canvas.drawPath(lit, Paint()..color = tint.withValues(alpha: 0.95 * fade));
    canvas.drawCircle(Offset.zero, r * 2.4, Paint()
      ..color = tint.withValues(alpha: 0.10 * fade * m.illum)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TidePainter old) => old.scene != scene || old.shader != shader || old.dpr != dpr;
}
