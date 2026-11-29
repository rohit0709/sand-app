import 'dart:isolate';
import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import 'nightly.dart';

/// One minute of the night, for the timeline.
class NightMinute {
  const NightMinute(this.t, this.hr, this.movement);

  /// Unix seconds at the start of the minute.
  final int t;

  /// Mean heart rate, or null with too few readings.
  final double? hr;

  /// Wrist movement: mean change of forearm angle, degrees per second.
  final double? movement;
}

/// Everything the sleep timeline draws, computed from the stored seconds.
class NightDetail {
  const NightDetail({
    required this.from,
    required this.to,
    required this.minutes,
    required this.windows,
    required this.lowestStart,
    required this.lowestHr,
  });

  /// Drawn span: a little before falling asleep to a little after waking.
  final int from;
  final int to;
  final List<NightMinute> minutes;

  /// 5-minute HRV windows inside the sleep window (valid ones have rmssd).
  final List<WindowHrv> windows;

  /// Start of the lowest 30-minute stretch of heart rate (resting HR).
  final int? lowestStart;
  final double? lowestHr;
}

/// Loads the night's seconds and works out the timeline, off the UI thread.
Future<NightDetail> loadNightDetail(AppDatabase db, StoredNight n) async {
  final from = n.onset - 30 * 60, to = n.wake + 20 * 60;
  final rows = await db.strapSamplesBetween(from, to);
  final seconds = [
    for (final r in rows)
      Second(
        ts: r.tsEpoch,
        hr: r.hr,
        rrMs: r.rrMs.isEmpty ? const [] : [for (final v in r.rrMs.split(',')) int.parse(v)],
        ax: r.accelX,
        ay: r.accelY,
        az: r.accelZ,
      ),
  ];
  final onset = n.onset, wake = n.wake;
  return Isolate.run(() => _detail(seconds, from, to, onset, wake));
}

NightDetail _detail(List<Second> seconds, int from, int to, int onset, int wake) {
  final byMinute = <int, List<Second>>{};
  for (final s in seconds) {
    (byMinute[s.ts ~/ 60] ??= []).add(s);
  }
  final minutes = <NightMinute>[];
  for (var m = from ~/ 60; m < to ~/ 60; m++) {
    final ss = byMinute[m] ?? const [];
    final hrs = [for (final s in ss) if (s.hr != null && s.hr! >= 25 && s.hr! <= 230) s.hr!];
    double? angle(Second s) {
      if (s.ax == null || s.ay == null || s.az == null) return null;
      return math.atan2(s.az!, math.sqrt(s.ax! * s.ax! + s.ay! * s.ay!)) * 180 / math.pi;
    }

    var sum = 0.0, n = 0;
    double? prev;
    for (final s in ss) {
      final a = angle(s);
      if (a != null && prev != null) {
        sum += (a - prev).abs();
        n++;
      }
      prev = a;
    }
    minutes.add(NightMinute(
      m * 60,
      hrs.length >= 20 ? hrs.reduce((a, b) => a + b) / hrs.length : null,
      n >= 10 ? sum / n : null,
    ));
  }

  // Lowest 30-minute mean inside the sleep window, by minute.
  int? lowestStart;
  double? lowestHr;
  final inSleep = [for (final m in minutes) if (m.t >= onset && m.t < wake) m];
  for (var i = 0; i + 30 <= inSleep.length; i++) {
    final w = [for (final m in inSleep.sublist(i, i + 30)) if (m.hr != null) m.hr!];
    if (w.length < 24) continue;
    final mean = w.reduce((a, b) => a + b) / w.length;
    if (lowestHr == null || mean < lowestHr) {
      lowestHr = mean;
      lowestStart = inSleep[i].t;
    }
  }

  return NightDetail(
    from: from,
    to: to,
    minutes: minutes,
    windows: windowedHrv([for (final s in seconds) if (s.ts >= onset && s.ts < wake) s], onset, wake),
    lowestStart: lowestStart,
    lowestHr: lowestHr,
  );
}
