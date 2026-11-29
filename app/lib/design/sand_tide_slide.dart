import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'charts.dart' show hhmm;
import 'sand_tide.dart';
import 'sand_ui.dart';
import 'signal.dart';

/// One session on the day: done, or planned ([planned]).
typedef TideSpan = ({DateTime start, DateTime end, String name, bool planned, double? points});

/// The day the window slides through (spec `docs/design/your-day-tide.md`
/// §4): from falling asleep last night to tonight's bedtime.
@immutable
class TideDay {
  TideDay({
    required this.from,
    required this.wake,
    required this.now,
    required this.to,
    required this.place,
    required this.reserveAt,
    this.spans = const [],
  }) : sunEvents = _sunEvents(from, to, place);

  final DateTime from, wake, now, to;
  final SkyPlace place;

  /// Reserve at any minute of the day; after [now], the forecast.
  final double? Function(DateTime) reserveAt;
  final List<TideSpan> spans;

  /// Sunrises (true) and sunsets (false) inside the day.
  final List<(DateTime, bool)> sunEvents;

  static List<(DateTime, bool)> _sunEvents(DateTime from, DateTime to, SkyPlace p) {
    final out = <(DateTime, bool)>[];
    var t0 = from;
    var a0 = sunAt(t0, p).alt;
    while (t0.isBefore(to)) {
      final t1 = t0.add(const Duration(minutes: 4));
      final a1 = sunAt(t1, p).alt;
      if ((a0 < 0) != (a1 < 0)) {
        var lo = t0, hi = t1;
        for (var k = 0; k < 10; k++) {
          final mid = lo.add(hi.difference(lo) ~/ 2);
          if ((sunAt(mid, p).alt < 0) == (a0 < 0)) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        out.add((lo, a1 > 0));
      }
      t0 = t1;
      a0 = a1;
    }
    return out;
  }

  DateTime clamp(DateTime m) => m.isBefore(from) ? from : (m.isAfter(to) ? to : m);

  /// The sentence for a moment while sliding.
  String momentLine(DateTime m) {
    String pts(double p) => p >= 1 ? '${p.round()} pts' : '${p.toStringAsFixed(1)} pts';
    for (final s in spans) {
      if (!m.isBefore(s.start) && !m.isAfter(s.end)) {
        return s.planned
            ? '${s.name} planned, ${hhmm(s.start)} to ${hhmm(s.end)}.'
            : '${s.name}, ${hhmm(s.start)} to ${hhmm(s.end)}.${s.points == null ? '' : ' ${pts(s.points!)}.'}';
      }
    }
    for (final (t, rising) in sunEvents) {
      if (m.difference(t).inMinutes.abs() < 7) return '${rising ? 'Sunrise' : 'Sunset'}, ${hhmm(t)}.';
    }
    if (m.isBefore(wake)) return m.difference(from).inMinutes < 20 ? 'In bed. The night begins.' : 'Asleep. Reserve fills back up.';
    if (!m.isBefore(to)) return 'In bed by ${hhmm(to)}.';
    for (final s in spans) {
      final ahead = s.start.difference(m).inMinutes;
      if (s.planned && ahead > 0 && ahead < 40) return '${s.name} at ${hhmm(s.start)}.';
    }
    if (m.difference(now).inMinutes.abs() < 4) return 'Now.';
    return m.isAfter(now) ? 'Later today.' : 'Going about your day.';
  }

  /// Moments a slide clicks on: each session's start and end, now, sunrise
  /// and sunset.
  List<DateTime> get marks => [
        for (final s in spans) ...[s.start, s.end],
        now,
        for (final (t, _) in sunEvents) t,
      ];
}

/// The window with sliding: drag sideways along the sea or sand to move
/// through the day; let go and it waits, then glides back to now. [moment]
/// is the moment shown while sliding (null at rest), for the words above.
class TideWindow extends StatefulWidget {
  const TideWindow({super.key, required this.day, required this.moment, required this.scene, this.onTap});
  final TideDay day;
  final ValueNotifier<DateTime?> moment;

  /// The scene at a moment.
  final TideScene Function(DateTime moment) scene;
  final VoidCallback? onTap;

  /// Minutes per point of finger: at midday the sun moves with it.
  static const minutesPerPoint = 2.1;

  @override
  State<TideWindow> createState() => _TideWindowState();
}

class _TideWindowState extends State<TideWindow> with TickerProviderStateMixin {
  late final _glide = AnimationController(vsync: this);
  late final _shown = AnimationController(vsync: this, duration: Motion.quick);
  DateTime? _base;
  double _dx = 0;
  DateTime? _glideFrom, _glideTo;
  int _wait = 0;

  TideDay get day => widget.day;

  @override
  void initState() {
    super.initState();
    _glide.addListener(() {
      final a = _glideFrom, b = _glideTo;
      if (a == null || b == null) return;
      final k = Curves.easeInOutCubic.transform(_glide.value);
      _set(a.add(b.difference(a) * k), click: false);
    });
  }

  @override
  void dispose() {
    _glide.dispose();
    _shown.dispose();
    super.dispose();
  }

  void _set(DateTime m, {bool click = true}) {
    final old = widget.moment.value;
    final now = day.clamp(m);
    if (click && old != null) {
      for (final t in day.marks) {
        if ((old.isBefore(t)) != (now.isBefore(t))) {
          Feel.choose();
          break;
        }
      }
    }
    widget.moment.value = now;
  }

  void _start(DragStartDetails _) {
    _wait++;
    _glide.stop();
    _base = widget.moment.value ?? day.now;
    _dx = 0;
    if (widget.moment.value == null) Feel.choose();
    _shown.forward();
    _set(_base!, click: false);
  }

  void _update(DragUpdateDetails d) {
    _dx += d.delta.dx;
    _set(_base!.add(Duration(seconds: (_dx * TideWindow.minutesPerPoint * 60).round())));
  }

  Future<void> _end(DragEndDetails d) async {
    final still = Motion.still(context);
    final ticket = _wait; // a new drag moves it on and cancels this return
    final at = widget.moment.value ?? day.now;
    // A flick carries on gently, 75 minutes at most.
    final carry = (d.velocity.pixelsPerSecond.dx * 0.25 * TideWindow.minutesPerPoint).clamp(-75.0, 75.0);
    if (!still && carry.abs() > 3) {
      await _glideTo_(at, at.add(Duration(seconds: (carry * 60).round())), const Duration(milliseconds: 450));
    }
    if (!mounted || ticket != _wait) return;
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (!mounted || ticket != _wait) return;
    final from = widget.moment.value ?? day.now;
    final gap = from.difference(day.now).inMinutes.abs();
    final ms = still ? 0 : (500 + gap * 0.9).clamp(500, 1400).round();
    await _glideTo_(from, day.now, Duration(milliseconds: ms));
    if (!mounted || ticket != _wait) return;
    widget.moment.value = null;
    _shown.reverse();
  }

  Future<void> _glideTo_(DateTime a, DateTime b, Duration d) async {
    if (d == Duration.zero) {
      _set(b, click: false);
      return;
    }
    _glideFrom = a;
    _glideTo = b;
    _glide.duration = d;
    await _glide.forward(from: 0).orCancel.catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onHorizontalDragStart: _start,
      onHorizontalDragUpdate: _update,
      onHorizontalDragEnd: _end,
      child: ValueListenableBuilder<DateTime?>(
        valueListenable: widget.moment,
        builder: (context, m, _) {
          final at = m ?? day.now;
          final scene = widget.scene(at);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: TideBeach(scene: scene)),
              Positioned.fill(
                child: IgnorePointer(
                  child: FadeTransition(
                    opacity: _shown,
                    child: CustomPaint(painter: _SlidePainter(day: day, at: at, scene: scene, c: context.signal)),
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

/// While sliding: a time tag over the sun (or moon), and the ruler on the
/// sand: sleep at the start, a capsule per session (planned ones hollow),
/// a tick at now and a dot at the moment.
class _SlidePainter extends CustomPainter {
  _SlidePainter({required this.day, required this.at, required this.scene, required this.c});
  final TideDay day;
  final DateTime at;
  final TideScene scene;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    canvas.translate(0, Tide.above);
    // Time tag.
    final body = s.sunAlt > -1 ? s.sun : (s.moonBody.alt > -1 ? s.moon : Offset(s.sun.dx, s.horizon));
    final tag = TextPainter(
      text: TextSpan(text: hhmm(at), style: SandType.footnote.copyWith(color: s.ink, fontWeight: FontWeight.w500)),
      textDirection: TextDirection.ltr,
    )..layout();
    final tx = (body.dx - tag.width / 2).clamp(Gap.margin, size.width - Gap.margin - tag.width);
    tag.paint(canvas, Offset(tx, math.min(body.dy, s.horizon) - 30));

    // Ruler on the sand.
    final y = Tide.windowBottom - 26;
    const left = Gap.margin, h = 6.0;
    final w = size.width - 2 * Gap.margin;
    final span = day.to.difference(day.from).inSeconds.toDouble();
    double x(DateTime t) => left + (t.difference(day.from).inSeconds / span).clamp(0.0, 1.0) * w;
    final ink = s.sandInk;
    final base = Paint()..color = ink.withValues(alpha: 0.18);
    final r = RRect.fromLTRBR(left, y, left + w, y + h, const Radius.circular(h / 2));
    canvas.drawRRect(r, base);
    canvas.drawRRect(
      RRect.fromLTRBR(left, y, x(day.wake), y + h, const Radius.circular(h / 2)),
      Paint()..color = s.sleep.withValues(alpha: 0.7),
    );
    for (final sp in day.spans) {
      final a = x(sp.start), b = math.max(x(sp.end), a + h);
      final cap = RRect.fromLTRBR(a, y, b, y + h, const Radius.circular(h / 2));
      if (sp.planned) {
        canvas.drawRRect(cap.deflate(0.6), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = s.load.withValues(alpha: 0.85));
      } else {
        canvas.drawRRect(cap, Paint()..color = s.load);
      }
      final label = TextPainter(
        text: TextSpan(text: sp.name, style: SandType.tabLabel.copyWith(color: ink.withValues(alpha: 0.8), fontWeight: FontWeight.w400)),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(((a + b) / 2 - label.width / 2).clamp(left, left + w - label.width), y + h + 4));
    }
    // Now, and the moment.
    final nx = x(day.now);
    canvas.drawRRect(RRect.fromLTRBR(nx - 1, y - 4, nx + 1, y + h + 4, const Radius.circular(1)), Paint()..color = ink);
    canvas.drawCircle(Offset(x(at), y + h / 2), 5, Paint()..color = ink);
    canvas.drawCircle(Offset(x(at), y + h / 2), 5, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = s.sandInkDark ? Colors.white.withValues(alpha: 0.6) : Colors.black.withValues(alpha: 0.35));
  }

  @override
  bool shouldRepaint(_SlidePainter old) => old.at != at || old.scene != scene || old.day != day;
}
