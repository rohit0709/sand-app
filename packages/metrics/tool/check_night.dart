// Runs the sleep detector and night measures on exported strap seconds.
// Usage: dart run tool/check_night.dart seconds.csv <noon-epoch>
import 'dart:io';
import 'dart:math' as math;

import 'package:metrics/metrics.dart';

void main(List<String> args) {
  final secs = <Second>[];
  for (final line in File(args[0]).readAsLinesSync()) {
    final p = line.split(',');
    double? d(String v) => v.isEmpty ? null : double.parse(v);
    final rr = p.length > 5 && p[5].isNotEmpty ? [for (final v in p[5].split(';')) int.parse(v)] : const <int>[];
    secs.add(Second(ts: int.parse(p[0]), hr: p[1].isEmpty ? null : int.parse(p[1]), rrMs: rr, ax: d(p[2]), ay: d(p[3]), az: d(p[4])));
  }
  final dayStart = int.parse(args[1]);
  String t(int ts) => DateTime.fromMillisecondsSinceEpoch(ts * 1000).toString().substring(11, 19);
  final n = detectSleep(secs, dayStart)!;
  print('data ends ${t(secs.last.ts)}');
  print('motion onset ${t(n.motionOnset ?? 0)}  onset ${t(n.onset)}  wake ${t(n.wake)}  '
      'asleep ${n.asleepSeconds ~/ 3600} h ${(n.asleepSeconds % 3600) ~/ 60} m  efficiency ${(n.efficiency * 100).round()} %  '
      'usedHr ${n.usedHeartRate} agree ${n.methodsAgree}');
  print('wake bouts ≥ 30 s: ${[for (final b in n.wakeBouts) if (b.$2 - b.$1 >= 30) '${t(b.$1)} ${b.$2 - b.$1}s']}');
  final d = sleepDetails(n, secs);
  print('awakenings ≥ 2 min: ${d.awakenings}, longest ${d.longestAwakeningSeconds ~/ 60} min');
  final night = [for (final s in secs) if (s.ts >= n.onset && s.ts < n.wake) s];
  final h = nightlyHrv(night, n.onset, n.wake);
  final r = restingHr(night, n.onset, n.wake);
  print('HRV ${h.rmssd?.toStringAsFixed(1)} ms (${h.validWindows}/${h.totalWindows} windows, ${(h.keptFraction * 100).round()} % beats kept)  '
      'resting HR ${r.lowest30?.toStringAsFixed(1)}  breathing ${d.breathingRate?.toStringAsFixed(1)}  dip ${d.hrDipPct?.round()} %');
  print('ln RMSSD ${h.lnRmssd == null ? '-' : h.lnRmssd!.toStringAsFixed(3)} (exp ${h.lnRmssd == null ? '-' : math.exp(h.lnRmssd!).round()})');
}
