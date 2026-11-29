import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/clock.dart';
import '../data/tank.dart';
import '../data/today_data.dart';
import '../design/sand_opening.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';

/// How the app opens (docs/design/system.md, "The opening").
///
/// - From cold, the launch screen is the plain canvas, and then First light:
///   the sky's light comes up and the tab rises into place under it, in
///   about a second.
/// - The Overnight refill plays once a morning, when this morning's Reserve
///   is first there to see: sand pours in to it, and the number lifts off
///   it into Today's hero. That is at the opening if it is already known; as
///   it is calculated, if Today is on screen; else on the next return to the
///   app (which brings Today forward) or visit to Today, whichever is first.
/// - Back from the background after a real absence ([_longAway]) to the
///   first screen of a tab, First light again. The app stays open overnight
///   to sync the strap, so most opens are returns rather than cold starts.
/// - Back after a quick switch, nothing plays: the app is as you left it.
///
/// On a return, iOS first shows a still of the app as it was left, so the
/// page dips out quickly before it arrives, rather than cutting to blank.
///
/// A touch ends either at once. Under Reduce Motion both are a short fade.
/// Where the wake the refill was last played for is kept.
const refillShownKey = 'refillShownFor';

class OpeningStage extends StatefulWidget {
  const OpeningStage({
    super.key,
    required this.enabled,
    required this.data,
    required this.showToday,
    required this.atRoot,
    required this.atToday,
    required this.tab,
    required this.child,
  });

  /// Off in tests and the design preview: the app shows at rest.
  final bool enabled;
  final TodayData data;

  /// Brings Today's first screen forward, for a refill on returning.
  final VoidCallback showToday;

  /// Is the first screen of the current tab showing (nothing pushed)?
  final bool Function() atRoot;

  /// Is Today's first screen showing?
  final bool Function() atToday;

  /// Changes when another tab is chosen.
  final Listenable tab;
  final Widget child;

  @override
  State<OpeningStage> createState() => _OpeningStageState();
}

class _OpeningStageState extends State<OpeningStage> with TickerProviderStateMixin, WidgetsBindingObserver {
  late final _reveal = AnimationController(vsync: this, duration: Opening.revealLength, value: widget.enabled ? 0 : 1);
  late final _opening = Opening(_reveal);

  /// Waiting for today's data (or [_patience]) before choosing which opening.
  bool _waiting = false;
  static const _patience = Duration(milliseconds: 2500);
  Timer? _timeout;
  SharedPreferences? _prefs;
  bool _prefsTried = false;
  /// When the app went to the background.
  DateTime? _leftAt;
  static const _longAway = Duration(minutes: 30);

  /// The Reserve being poured, while the refill plays.
  int? _refill;

  /// The wake the refill was last played for.
  static const _shownKey = refillShownKey;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) return;
    _waiting = true;
    WidgetsBinding.instance.addObserver(this);
    widget.data.addListener(_ready);
    _loadPrefs();
    _timeout = Timer(_patience, _start);
  }

  Future<void> _loadPrefs() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // Without them the refill may play twice in a morning; nothing worse.
    }
    _prefsTried = true;
    _ready();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    widget.data.removeListener(_ready);
    widget.data.removeListener(_check);
    widget.tab.removeListener(_check);
    WidgetsBinding.instance.removeObserver(this);
    _reveal.dispose();
    _opening.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _ready() {
    if (_waiting && widget.data.loaded && _prefsTried) _start();
  }

  void _start() {
    if (!_waiting || !mounted) return;
    _timeout?.cancel();
    widget.data.removeListener(_ready);
    setState(() => _waiting = false);
    _dueFor() != null ? _playRefill() : _playFirstLight();
    widget.data.addListener(_check);
    widget.tab.addListener(_check);
    // A morning that arrived while an opening was playing pours after it.
    _reveal.addStatusListener((s) {
      if (s == AnimationStatus.completed) _check();
    });
  }

  bool get _foreground {
    final s = WidgetsBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed;
  }

  /// The morning's Reserve has just been calculated, or Today has come
  /// forward: pour it if it has not been poured yet.
  void _check() {
    if (_waiting || _refill != null || _reveal.isAnimating || !_foreground) return;
    if (_dueFor() != null && widget.atToday()) _dip(_playRefill);
  }

  /// This morning's wake, when its refill has not been shown yet.
  String? _dueFor() {
    final t = widget.data.tank;
    if (t == null || t.morning.score == null) return null;
    final since = appNow().difference(t.wake);
    if (since.isNegative || since > const Duration(hours: 14)) return null;
    final key = t.wake.toIso8601String();
    return _prefs?.getString(_shownKey) == key ? null : key;
  }

  void _playFirstLight() {
    _opening.counts = true;
    _reveal.duration = Motion.of(context, Opening.revealLength);
    _reveal.forward(from: 0);
  }

  void _playRefill() {
    final key = _dueFor();
    final t = widget.data.tank;
    if (key == null || t == null) return _playFirstLight();
    _prefs?.setString(_shownKey, key);
    if (_still) return _playFirstLight();
    _opening.counts = false;
    _opening.heroHeld.value = true;
    _reveal.value = 0;
    setState(() => _refill = (t.reserveNow(appNow()) ?? t.morning.score!).round().clamp(0, 100));
  }

  /// Ends whichever opening is playing, at once.
  void _finish() {
    if (!mounted) return;
    _reveal.stop();
    _reveal.value = 1;
    _opening.heroHeld.value = false;
    _opening.counts = true;
    if (_refill != null) setState(() => _refill = null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _leftAt ??= appNow();
      return;
    }
    final left = _leftAt;
    if (state != AppLifecycleState.resumed || left == null) return;
    _leftAt = null;
    if (_waiting || _refill != null) return;
    if (_dueFor() != null) {
      widget.showToday();
      _dip(_playRefill);
    } else if (appNow().difference(left) >= _longAway && widget.atRoot()) {
      _dip(_playFirstLight);
    }
  }

  /// Takes the page out (from the still iOS shows on return, or from a
  /// page already in view), then plays [next]. A touch meanwhile cancels it.
  void _dip(VoidCallback next) {
    if (_still) return next();
    _reveal.animateTo(0, duration: Motion.out(Motion.base), curve: Motion.leave).then((_) {
      if (mounted && _refill == null) next();
    });
  }

  @override
  Widget build(BuildContext context) => OpeningScope(
    opening: _opening,
    child: Stack(
      children: [
        IgnorePointer(
          ignoring: _waiting,
          // A touch during First light ends it and still reaches the page.
          child: Listener(
            onPointerDown: (_) {
              if (_reveal.isAnimating) _finish();
            },
            child: widget.child,
          ),
        ),
        if (_refill != null)
          Positioned.fill(
            child: _Refill(
              value: _refill!,
              opening: _opening,
              onReveal: () => _reveal.forward(from: 0),
              onDone: _finish,
            ),
          ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// The Overnight refill.
// ---------------------------------------------------------------------------

// Timeline, in seconds.
const _pourEnd = 1.2; // the stream stops
const _fill = (0.12, 1.27); // the level rises to the Reserve
const _calm = (1.3, 1.85); // the surface stills
const _sink = (1.45, 2.15); // the sand settles into the canvas
const _fly = (1.45, 2.05); // the number lifts into the hero
const _revealAt = 1.35; // the sky and Today start to come in
const _end = 2.3;

double _span(double s, (double, double) w) => ((s - w.$1) / (w.$2 - w.$1)).clamp(0.0, 1.0);
double _smooth(double u) => u * u * (3 - 2 * u);

class _Refill extends StatefulWidget {
  const _Refill({required this.value, required this.opening, required this.onReveal, required this.onDone});
  final int value;
  final Opening opening;
  final VoidCallback onReveal;
  final VoidCallback onDone;

  @override
  State<_Refill> createState() => _RefillState();
}

class _RefillState extends State<_Refill> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _clock = ValueNotifier<double>(0);
  late final _pour = _Pour(widget.value);
  Size _size = Size.zero;
  Duration _last = Duration.zero;
  double _nextGrain = 0;
  bool _revealed = false, _landed = false;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  /// Seconds into the refill. It advances by frames, each at most 1/30 s,
  /// so a slow frame (the page building underneath) slows the pour rather
  /// than skipping it.
  double _s = 0;

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 1 / 30);
    _last = elapsed;
    if (_size.isEmpty) return;
    final s = _s += dt;
    _pour.step(s, dt, _size);
    // The pour is felt as fine, slowing grains; the landing as one tap.
    if (s < _pourEnd && s >= _nextGrain) {
      Feel.choose();
      _nextGrain = s + 0.07 + s * 0.07;
    }
    if (!_revealed && s >= _revealAt) {
      _revealed = true;
      widget.onReveal();
    }
    if (!_landed && s >= _fly.$2) {
      _landed = true;
      widget.opening.heroHeld.value = false;
      Feel.commit();
    }
    if (s >= _end) {
      _ticker.stop();
      widget.onDone();
      return;
    }
    _clock.value = s;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  /// Where Today's number sits, in this overlay's coordinates.
  Offset? _hero() {
    final hero = widget.opening.heroKey.currentContext?.findRenderObject();
    final me = context.findRenderObject();
    if (hero is! RenderBox || !hero.attached || !hero.hasSize || me is! RenderBox) return null;
    return me.globalToLocal(hero.localToGlobal(Offset.zero));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final style = SandType.display.copyWith(color: Color.lerp(c.text, c.sand, 0.55));
    final label = SandType.subhead.copyWith(color: c.textSecondary);
    final width = (TextPainter(
      text: TextSpan(text: '${widget.value}', style: style),
      textDirection: TextDirection.ltr,
    )..layout()).width;
    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => widget.onDone(),
        child: LayoutBuilder(
          builder: (context, box) {
            _size = box.biggest;
            return ValueListenableBuilder<double>(
              valueListenable: _clock,
              builder: (context, s, _) {
                final shown = (widget.value * _pour.fill(s)).round();
                final start = Offset((_size.width - width) / 2, _pour.surfaceMid(s, _size) - 64 - 36);
                final fly = Curves.easeInOutCubic.transform(_span(s, _fly));
                final target = fly > 0 ? _hero() : null;
                final at = target == null ? start : Offset.lerp(start, target, fly)!;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _PourPainter(_pour, s, RefillColors.of(c))),
                    ),
                    if (!_landed && s > 0.12) ...[
                      Positioned(
                        left: start.dx,
                        top: start.dy - 26 - 12 * fly,
                        child: Opacity(
                          opacity: 1 - _span(s, (_fly.$1, _fly.$1 + 0.25)),
                          child: Text('Reserve', style: label),
                        ),
                      ),
                      Positioned(
                        left: at.dx,
                        top: at.dy,
                        child: Opacity(
                          // With nowhere to land, it fades where it is.
                          opacity: target == null && fly > 0 ? 1 - fly : 1,
                          child: Text('$shown', style: style),
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// The sand: a falling stream and the level it builds. Positions in points.
class _Pour {
  _Pour(this.value);
  final int value;

  static const _max = 1600;
  final px = Float32List(_max), py = Float32List(_max);
  final vx = Float32List(_max), vy = Float32List(_max);
  int n = 0;
  double _owed = 0;
  final _rnd = math.Random(3);
  Float32List? texture;

  double fill(double s) => Curves.easeOutCubic.transform(_span(s, _fill));

  /// Height of the level: a fuller tank pours higher.
  double level(double s, Size size) => size.height * (0.08 + 0.42 * value / 100) * fill(s);

  double _amp(double s) => 6 * math.min(1, fill(s) * 3) * (1 - _smooth(_span(s, _calm)));

  double surface(double x, double s, Size size) =>
      size.height - level(s, size) - _amp(s) * (math.sin(x * 0.021 + s * 1.3) + 0.45 * math.sin(x * 0.052 - s * 2.1));

  double surfaceMid(double s, Size size) => size.height - level(s, size);

  void step(double s, double dt, Size size) {
    texture ??= Float32List.fromList([
      for (var i = 0; i < 2200; i++) ...[_rnd.nextDouble() * size.width, size.height * (0.3 + 0.7 * _rnd.nextDouble())],
    ]);
    double r() => _rnd.nextDouble();
    if (s < _pourEnd) {
      _owed += dt * 620 * (1 - s / 1.4);
      final spread = 10 + 42 * s;
      while (_owed >= 1 && n < _max) {
        _owed -= 1;
        px[n] = size.width / 2 + (r() + r() + r() - 1.5) * spread;
        py[n] = -6 - r() * 30;
        vx[n] = (r() - 0.5) * 28;
        vy[n] = 180 + r() * 140;
        n++;
      }
    }
    // Fall, and sink in where a grain meets the surface.
    var i = 0;
    while (i < n) {
      vy[i] += 1400 * dt;
      px[i] += vx[i] * dt;
      py[i] += vy[i] * dt;
      if (py[i] >= surface(px[i], s, size)) {
        n--;
        px[i] = px[n];
        py[i] = py[n];
        vx[i] = vx[n];
        vy[i] = vy[n];
      } else {
        i++;
      }
    }
  }
}

class _PourPainter extends CustomPainter {
  _PourPainter(this.pour, this.s, this.colors);
  final _Pour pour;
  final double s;
  final RefillColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = 1 - _smooth(_span(s, _sink));
    if (pour.n > 0) {
      final pts = Float32List(pour.n * 2);
      for (var i = 0; i < pour.n; i++) {
        pts[i * 2] = pour.px[i];
        pts[i * 2 + 1] = pour.py[i];
      }
      canvas.drawRawPoints(
        ui.PointMode.points,
        pts,
        Paint()
          ..color = colors.rim.withValues(alpha: 0.92)
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
    }
    final level = pour.level(s, size);
    if (level <= 0 || fade <= 0) return;
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width + 4; x += 4) {
      path.lineTo(x, pour.surface(x, s, size));
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    final top = size.height - level;
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, top), Offset(0, size.height), [
          colors.top.withValues(alpha: colors.top.a * fade),
          colors.deep.withValues(alpha: colors.deep.a * fade),
        ]),
    );
    final tex = pour.texture;
    if (tex != null) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRawPoints(
        ui.PointMode.points,
        tex,
        Paint()
          ..color = colors.grain.withValues(alpha: 0.35 * fade)
          ..strokeWidth = 1.1,
      );
      canvas.restore();
    }
    final rim = Path();
    for (var x = 0.0; x <= size.width + 4; x += 4) {
      final y = pour.surface(x, s, size);
      x == 0 ? rim.moveTo(x, y) : rim.lineTo(x, y);
    }
    canvas.drawPath(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = colors.rim.withValues(alpha: 0.85 * fade),
    );
  }

  @override
  bool shouldRepaint(_PourPainter old) => true;
}
