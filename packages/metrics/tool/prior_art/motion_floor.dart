// Resting motion floor per strap: |‖gravity‖ − 1| (g) asleep vs awake, the
// number the held-ceiling motion gate must clear.
//   dart run tool/prior_art/motion_floor.dart <name> <a.tsv> [b.tsv]
import 'dart:math' as math;

import 'package:metrics/metrics.dart';

import 'replay.dart';

void main(List<String> a) {
  final p = Person.load(a[0], a.sublist(1), sex: Sex.male);
  String q(List<double> v) {
    v.sort();
    double at(double f) => v[(f * (v.length - 1)).round()];
    return 'n=${v.length} p50 ${at(.5).toStringAsFixed(3)} p90 ${at(.9).toStringAsFixed(3)} p99 ${at(.99).toStringAsFixed(3)}';
  }

  double m(Second s) => (math.sqrt(s.ax! * s.ax! + s.ay! * s.ay! + s.az! * s.az!) - 1).abs();
  final asleep = [for (final d in p.days) for (final s in d.night) if (s.ax != null) m(s)];
  final awake = [for (final d in p.days) for (final s in d.awake) if (s.ax != null && s.hr != null && s.hr! > 100) m(s)];
  print('${a[0]} asleep ${q(asleep)}');
  print('${a[0]} awake, HR > 100: ${q(awake)}');
}
