import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/nightly.dart';
import 'chart_kit.dart';
import 'signal.dart';

/// "How consistent is my sleep?" One bar per night from falling asleep to
/// waking, on a shared clock axis, newest at the bottom; your usual bedtime
/// and wake time as faint guides.
class SleepWindowsChart extends StatelessWidget {
  const SleepWindowsChart({super.key, required this.nights, this.maxNights = 14});
  final List<StoredNight> nights;
  final int maxNights;

  static const rowH = 22.0;

  @override
  Widget build(BuildContext context) {
    final shown = nights.length > maxNights ? nights.sublist(nights.length - maxNights) : nights;
    return CustomPaint(
      size: Size(double.infinity, 24 + shown.length * rowH + 24),
      painter: _Painter(shown, context.signal),
    );
  }
}

/// Minutes after local noon (so a night does not wrap at midnight).
int _afterNoon(int epoch) {
  final t = DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
  final m = t.hour * 60 + t.minute - 12 * 60;
  return m < 0 ? m + 1440 : m;
}

String _clock(int afterNoon) {
  final m = (afterNoon + 12 * 60) % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

class _Painter extends CustomPainter {
  _Painter(this.nights, this.c);
  final List<StoredNight> nights;
  final SignalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    if (nights.isEmpty) return;
    const labelW = 52.0, durW = 52.0;
    final on = [for (final n in nights) _afterNoon(n.onset)];
    final off = [for (final n in nights) _afterNoon(n.wake)];
    // Axis from an hour before the earliest bedtime to an hour after the latest wake.
    final from = ((on.reduce(math.min) - 60) ~/ 60) * 60, to = ((off.reduce(math.max) + 120) ~/ 60) * 60;
    final plotL = labelW, plotR = size.width - durW;
    double x(num m) => plotL + (m - from) / (to - from) * (plotR - plotL);
    const top = 22.0;
    final cap = SignalType.caption.copyWith(color: c.textTertiary);

    // Usual bedtime and wake time (medians), as faint guides.
    int median(List<int> v) => ([...v]..sort())[v.length ~/ 2];
    if (nights.length >= 3) {
      final mb = median(on), mw = median(off);
      for (final (m, label) in [(mb, 'usual bedtime ${_clock(mb)}'), (mw, 'usual wake ${_clock(mw)}')]) {
        final gx = x(m);
        for (var y = top - 4; y < top + nights.length * SleepWindowsChart.rowH; y += 6) {
          canvas.drawLine(Offset(gx, y), Offset(gx, y + 3), Paint()..color = c.sleep.withValues(alpha: 0.45));
        }
        drawText(canvas, label, Offset(gx, 0), cap.copyWith(color: c.sleep), center: true);
      }
    }

    for (var i = 0; i < nights.length; i++) {
      final n = nights[i];
      final y = top + i * SleepWindowsChart.rowH;
      final latest = i == nights.length - 1;
      final w = DateTime.fromMillisecondsSinceEpoch(n.wake * 1000);
      const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      drawText(canvas, '${wd[w.weekday - 1]} ${w.day}', Offset(0, y + 3), cap.copyWith(color: latest ? c.text : c.textTertiary));
      final l = x(on[i]), r = x(off[i]);
      canvas.drawRRect(
        RRect.fromLTRBR(l, y + 4, math.max(r, l + 4), y + SleepWindowsChart.rowH - 4, const Radius.circular(7)),
        Paint()..color = c.sleep.withValues(alpha: latest ? 0.95 : 0.5),
      );
      final h = n.asleep ~/ 3600, mm = (n.asleep % 3600) ~/ 60;
      drawText(canvas, '$h h ${mm.toString().padLeft(2, '0')}', Offset(size.width, y + 3),
          SignalType.smallNumber.copyWith(color: latest ? c.text : c.textSecondary), right: true);
    }

    // Clock axis.
    final yAxis = top + nights.length * SleepWindowsChart.rowH + 6;
    final step = (to - from) > 14 * 60 ? 240 : 120;
    for (var m = ((from + step - 1) ~/ step) * step; m <= to; m += step) {
      drawText(canvas, _clock(m), Offset(x(m), yAxis), SignalType.axis.copyWith(color: c.textTertiary), center: true);
    }
  }

  @override
  bool shouldRepaint(_Painter old) => old.nights != nights || old.c != c;
}

/// Time in each heart-rate zone as horizontal bars, hardest at the top.
class ZoneBars extends StatelessWidget {
  const ZoneBars({super.key, required this.seconds, required this.names, required this.ranges, required this.color});
  final List<int> seconds;
  final List<String> names;
  final List<String> ranges;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final total = seconds.fold(0, (a, b) => a + b);
    final maxS = seconds.fold(1, math.max);
    String dur(int s) => s >= 3600 ? '${s ~/ 3600} h ${(s % 3600 ~/ 60).toString().padLeft(2, '0')}' : '${s ~/ 60} min';
    return Column(
      children: [
        for (var i = seconds.length - 1; i >= 0; i--)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 112,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}  ${names[i]}', style: SignalType.caption.copyWith(color: c.text)),
                      Text(ranges[i], style: SignalType.smallNumber.copyWith(color: c.textTertiary)),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 12,
                        width: math.max(seconds[i] == 0 ? 0.0 : 3.0, box.maxWidth * seconds[i] / maxS),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.35 + 0.15 * i),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 92,
                  child: Text(
                    '${dur(seconds[i])}  ${total == 0 ? '' : '${(seconds[i] / total * 100).round()} %'}',
                    textAlign: TextAlign.right,
                    style: SignalType.smallNumber.copyWith(color: c.textSecondary),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
