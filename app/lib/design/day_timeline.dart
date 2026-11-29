import 'package:flutter/material.dart';

import 'components.dart';
import 'sand_icons.dart';
import 'signal.dart';

/// One moment of the day on the home timeline: detected, never entered.
class TimelineEntry {
  const TimelineEntry({
    required this.time,
    required this.title,
    required this.icon,
    required this.color,
    this.detail,
    this.amount,
    this.onTap,
    this.future = false,
    this.now = false,
  });

  final DateTime time;
  final String title;
  final IconData icon;
  final Color color;
  final String? detail;

  /// What this moment did to Reserve, e.g. "+32" or "−4.1".
  final String? amount;
  final VoidCallback? onTap;

  /// Projected, not yet happened: an outlined card.
  final bool future;

  /// The "now" marker between what happened and what is projected.
  final bool now;
}

/// The day, top to bottom: a hairline spine with a dot per moment, the time
/// beside it, and one quiet card each (docs/design/archive/home-dashboard.md).
class DayTimeline extends StatelessWidget {
  const DayTimeline({super.key, required this.entries});
  final List<TimelineEntry> entries;

  static const _time = 44.0, _spine = 20.0;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < entries.length; i++)
            _Row(entry: entries[i], first: i == 0, last: i == entries.length - 1, nextFuture: i + 1 < entries.length && entries[i + 1].future),
        ],
      );
}

String _clock(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class _Row extends StatelessWidget {
  const _Row({required this.entry, required this.first, required this.last, required this.nextFuture});
  final TimelineEntry entry;
  final bool first, last, nextFuture;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final e = entry;
    final nodeY = e.now ? 14.0 : 30.0;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: DayTimeline._time,
            child: Padding(
              padding: EdgeInsets.only(top: nodeY - 8),
              child: Text(
                _clock(e.time),
                style: SignalType.smallNumber.copyWith(color: e.now ? c.text : c.textTertiary),
              ),
            ),
          ),
          SizedBox(
            width: DayTimeline._spine,
            child: CustomPaint(painter: _Spine(e, first, last, nextFuture, nodeY, c)),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : Space.sm),
              child: e.now ? _NowLine(entry: e) : _Card(entry: e),
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.entry});
  final TimelineEntry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final e = entry;
    final gain = e.amount?.startsWith('+') ?? false;
    return Pressable(
      onTap: e.onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(Space.md, 14, Space.md, 14),
        decoration: BoxDecoration(
          color: e.future ? Colors.transparent : c.surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: e.future ? Border.all(color: c.hairlineStrong, width: 0.8) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: e.color.withValues(alpha: e.future ? 0.0 : 0.14),
                shape: BoxShape.circle,
                border: e.future ? Border.all(color: c.hairlineStrong, width: 0.8) : null,
              ),
              child: SandIcon(e.icon, size: 16, color: e.future ? c.textTertiary : e.color),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.title, style: SignalType.bodyStrong.copyWith(color: e.future ? c.textSecondary : c.text)),
                  if (e.detail != null)
                    Text(e.detail!, maxLines: 2, overflow: TextOverflow.ellipsis, style: SignalType.caption.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
            if (e.amount != null) ...[
              const SizedBox(width: Space.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(e.amount!,
                      style: SignalType.bodyStrong.copyWith(
                          color: gain ? c.recovery : c.text, fontFeatures: const [FontFeature.tabularFigures()])),
                  Text('Reserve', style: SignalType.caption.copyWith(color: c.textTertiary)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Now": a quiet line across the timeline, not a card.
class _NowLine extends StatelessWidget {
  const _NowLine({required this.entry});
  final TimelineEntry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: Space.sm),
      child: Row(
        children: [
          Text(entry.title, style: SignalType.caption.copyWith(color: c.text, fontWeight: FontWeight.w600)),
          if (entry.detail != null) ...[
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(entry.detail!,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: SignalType.caption.copyWith(color: c.textSecondary)),
            ),
          ],
        ],
      ),
    );
  }
}

class _Spine extends CustomPainter {
  _Spine(this.e, this.first, this.last, this.nextFuture, this.nodeY, this.c);
  final TimelineEntry e;
  final bool first, last, nextFuture;
  final double nodeY;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final line = Paint()
      ..color = c.hairlineStrong
      ..strokeWidth = 1;
    if (!first) {
      if (e.future) {
        _dashed(canvas, cx, 0, nodeY - 6, line);
      } else {
        canvas.drawLine(Offset(cx, 0), Offset(cx, nodeY - 6), line);
      }
    }
    if (!last) {
      if (nextFuture || e.future) {
        _dashed(canvas, cx, nodeY + 6, size.height, line);
      } else {
        canvas.drawLine(Offset(cx, nodeY + 6), Offset(cx, size.height), line);
      }
    }
    if (e.now) {
      canvas.drawCircle(
          Offset(cx, nodeY),
          5.5,
          Paint()
            ..color = c.sand
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6);
      canvas.drawCircle(Offset(cx, nodeY), 2.2, Paint()..color = c.sand);
    } else if (e.future) {
      canvas.drawCircle(
          Offset(cx, nodeY),
          3.5,
          Paint()
            ..color = c.textTertiary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2);
    } else {
      canvas.drawCircle(Offset(cx, nodeY), 3.5, Paint()..color = e.color);
    }
  }

  void _dashed(Canvas canvas, double x, double y0, double y1, Paint p) {
    for (var y = y0; y < y1; y += 6) {
      canvas.drawLine(Offset(x, y), Offset(x, (y + 3).clamp(y0, y1)), p);
    }
  }

  @override
  bool shouldRepaint(_Spine old) => old.e != e || old.first != first || old.last != last || old.c != c;
}

/// Icons for what was detected.
abstract final class TimelineIcons {
  static const sleep = SandIcons.sleep;
  static const workout = SandIcons.lift;
  static const steady = SandIcons.activity;
  static const walk = SandIcons.walk;
  static const run = SandIcons.run;
  static const ride = SandIcons.ride;
  static const commute = SandIcons.commute;
  static const raised = SandIcons.heartRaised;
  static const bedtime = SandIcons.bedtime;
  static const grapple = SandIcons.bjj;
  static const ball = SandIcons.football;
  static const swim = SandIcons.swim;
  static const play = SandIcons.play;
  static const chores = SandIcons.chores;
}
