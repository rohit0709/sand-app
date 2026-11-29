// Half-hour blocks of awake heart rate and wrist movement, for reading a day
// by eye.  dart run tool/prior_art/probe.dart <name> <a.tsv> [b.tsv]
import 'package:metrics/metrics.dart';

import 'candidates.dart';
import 'replay.dart';

void main(List<String> a) {
  final p = Person.load(a[0], a.sublist(1), sex: Sex.male);
  for (final d in p.days) {
    final mv = movementPerSecond(d.awake);
    print('${d.label} onset ${hm(d.sleep.onset)} wake ${hm(d.sleep.wake)} naps ${d.sleep.naps.map((n) => '${hm(n.$1)}-${hm(n.$2)}')}');
    final blocks = <int, List<int>>{}, mvb = <int, List<double>>{};
    for (var i = 0; i < d.awake.length; i++) {
      final s = d.awake[i];
      final k = s.ts ~/ 1800;
      if (s.hr != null) blocks.putIfAbsent(k, () => []).add(s.hr!);
      if (mv[i] != null) mvb.putIfAbsent(k, () => []).add(mv[i]!);
    }
    for (final k in blocks.keys) {
      final v = blocks[k]!;
      print('  ${hm(k * 1800)} n=${v.length} hr=${(v.reduce((a, b) => a + b) / v.length).toStringAsFixed(0)} '
          'mv=${mvb[k] == null ? '-' : median(mvb[k]!).toStringAsFixed(2)}');
    }
  }
}

