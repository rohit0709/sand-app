// SAND's stress index against labelled public data (docs/metrics/prior-art/stress.md).
//
//   dart run tool/bench_stress.dart <folder of <subject>.tsv> [--baseline <label>] [--out <summary.tsv>] [--window <s>]
//
// Each subject file is written by a converter in docs/metrics/prior-art/tool/
// (data never stored in this repository). Lines, tab-separated:
//   K <key> <value>          age, sex (m/f), rest (bpm; else the baseline median)
//   B <unix s> <rr ms>       one beat interval, timed at the beat that ends it
//   G <unix s> <gx> <gy> <gz>  gravity for that second (g); without any G
//                            lines every second counts as still
//   L <t0> <t1> <label>      a labelled span [t0, t1)
//
// Two scores per subject and label:
//   gated:   stressWindows() exactly as the app runs it (5-min clock windows,
//            still, under 30 % of reserve, ≥ 60 % of beats kept);
//   ungated: every 5-min stretch inside one label (step 60 s) with the same
//            beat cleaning and quality rule, no stillness or heart-rate gate.
// Against the baseline label: the share of subjects whose median index is
// higher, the within-subject AUC (chance a label window beats a baseline
// window), and the same for mean heart rate (higher) and RMSSD (lower).

import 'dart:io';
import 'dart:math' as math;

import 'package:metrics/metrics.dart';

class Subject {
  Subject(this.id);
  final String id;
  final keys = <String, String>{};
  final beats = <(double, double)>[];
  final gravity = <int, (double, double, double)>{};
  final labels = <(int, int, String)>[];
}

class Win {
  Win(this.label, this.si, this.hr, this.rmssd);
  final String label;
  final double si, hr;
  final double? rmssd;
}

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/bench_stress.dart <folder> [--baseline <label>] [--out <summary.tsv>] [--window <s>]');
    exit(64);
  }
  final bi = args.indexOf('--baseline'), oi = args.indexOf('--out');
  final baseline = bi >= 0 ? args[bi + 1] : null;
  // A shorter ungated window, for labels shorter than the app's 5 minutes; gated stays 5 minutes.
  final wi = args.indexOf('--window');
  final window = wi >= 0 ? int.parse(args[wi + 1]) : kStressWindowSec;
  final minBeats = kStressMinBeats * window ~/ kStressWindowSec;
  final files = Directory(args.first).listSync().whereType<File>().where((f) => f.path.endsWith('.tsv')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final gatedAll = <String, Map<String, List<Win>>>{}, freeAll = <String, Map<String, List<Win>>>{};
  final secondsByLabel = <String, int>{};
  final out = StringBuffer('subject\tlabel\tgated_n\tgated_si\tfree_n\tfree_si\tfree_hr\tfree_rmssd\n');
  for (final f in files) {
    final s = _read(f);
    if (s.beats.length < 200) continue;
    final (seconds, labelOf) = _seconds(s);
    for (final l in s.labels) {
      secondsByLabel[l.$3] = (secondsByLabel[l.$3] ?? 0) + (l.$2 - l.$1);
    }
    final hrs = <String, List<double>>{};
    for (final x in seconds) {
      if (x.hr != null) hrs.putIfAbsent(labelOf(x.ts) ?? '', () => []).add(x.hr!.toDouble());
    }
    final rest = double.tryParse(s.keys['rest'] ?? '') ??
        (baseline != null && hrs[baseline] != null ? median(hrs[baseline]!) : _pct(hrs.values.expand((v) => v).toList(), 0.05));
    final age = double.tryParse(s.keys['age'] ?? '') ?? 30;
    final sex = s.keys['sex'] == 'f' ? Sex.female : Sex.male;
    final hrMax = hrMaxForAge(age, sex: sex);

    final gated = <String, List<Win>>{};
    for (final w in stressWindows(seconds, restingHr: rest, hrMax: hrMax)) {
      final l = _majority(labelOf, w.start, w.start + kStressWindowSec);
      if (l != null) gated.putIfAbsent(l, () => []).add(Win(l, w.si, 0, null));
    }
    final free = <String, List<Win>>{};
    final byTs = {for (final x in seconds) x.ts: x};
    for (final l in s.labels) {
      for (var t = l.$1; t + window <= l.$2; t += 60) {
        final ss = [for (var k = t; k < t + window; k++) ?byTs[k]];
        if (ss.length < window * 0.8) continue;
        final c = cleanBeats(ss);
        if (c.keptFraction < kStressMinKept || c.kept.length < minBeats) continue;
        final nn = [for (final b in c.kept) b.rrMs];
        final si = baevskySi(nn);
        if (si == null || !si.isFinite) continue;
        free.putIfAbsent(l.$3, () => []).add(Win(l.$3, si, 60000 / mean(nn), rmssdOf(c.kept)));
      }
    }
    gatedAll[s.id] = gated;
    freeAll[s.id] = free;
    for (final l in {...gated.keys, ...free.keys}) {
      final g = gated[l] ?? [], fr = free[l] ?? [];
      String m(Iterable<double> v) => v.isEmpty ? '' : median(v.toList()).toStringAsFixed(2);
      out.writeln([
        s.id, l, g.length, m(g.map((w) => w.si)), fr.length, m(fr.map((w) => w.si)), m(fr.map((w) => w.hr)),
        m([for (final w in fr) if (w.rmssd != null) w.rmssd!]),
      ].join('\t'));
    }
  }
  if (oi >= 0) File(args[oi + 1]).writeAsStringSync(out.toString());

  final labels = secondsByLabel.keys.toList()..sort();
  stdout.writeln('${freeAll.length} subjects\n');
  stdout.writeln('label: hours | windows gated / ungated (share of 5-min stretches kept by the app\'s gates) | '
      'median index gated, ungated | median HR, RMSSD (ungated)');
  for (final l in labels) {
    final g = [for (final m in gatedAll.values) ...?m[l]], fr = [for (final m in freeAll.values) ...?m[l]];
    final possible = secondsByLabel[l]! / kStressWindowSec;
    String md(Iterable<double> v) => v.isEmpty ? '-' : median(v.toList()).toStringAsFixed(1);
    stdout.writeln('  ${l.padRight(16)} ${(secondsByLabel[l]! / 3600).toStringAsFixed(1).padLeft(5)} h | '
        '${g.length} / ${fr.length} (${(g.length / possible * 100).toStringAsFixed(0)} % of ${possible.round()}) | '
        '${md(g.map((w) => w.si))}, ${md(fr.map((w) => w.si))} | ${md(fr.map((w) => w.hr))} bpm, '
        '${md([for (final w in fr) if (w.rmssd != null) w.rmssd!])} ms');
  }
  if (baseline == null) return;
  for (final mode in ['ungated', 'gated']) {
    final all = mode == 'gated' ? gatedAll : freeAll;
    stdout.writeln('\nAgainst "$baseline" ($mode): subjects with both | index higher: share, median ratio, AUC | '
        'HR higher: AUC | RMSSD lower: AUC | windows at or above the person\'s "stressed" band (baseline median + 1 robust SD, log)');
    for (final l in labels) {
      if (l == baseline) continue;
      var n = 0, higher = 0, flagged = 0, total = 0;
      final ratios = <double>[], aucSi = <double>[], aucHr = <double>[], aucRm = <double>[];
      for (final m in all.values) {
        final b = m[baseline] ?? [], x = m[l] ?? [];
        if (b.length < 2 || x.isEmpty) continue;
        n++;
        final mb = median([for (final w in b) w.si]), mx = median([for (final w in x) w.si]);
        if (mx > mb) higher++;
        ratios.add(mx / mb);
        aucSi.add(_auc([for (final w in x) w.si], [for (final w in b) w.si]));
        if (mode == 'ungated') {
          aucHr.add(_auc([for (final w in x) w.hr], [for (final w in b) w.hr]));
          final rx = [for (final w in x) if (w.rmssd != null) -w.rmssd!], rb = [for (final w in b) if (w.rmssd != null) -w.rmssd!];
          if (rx.isNotEmpty && rb.isNotEmpty) aucRm.add(_auc(rx, rb));
        }
        final lb = [for (final w in b) math.log(w.si)]..sort();
        final med = lb[lb.length ~/ 2];
        final dev = [for (final v in lb) (v - med).abs()]..sort();
        final sd = math.max(dev[dev.length ~/ 2] * 1.4826, 0.05);
        flagged += x.where((w) => math.log(w.si) >= med + sd).length;
        total += x.length;
      }
      if (n == 0) {
        stdout.writeln('  ${l.padRight(16)} no subject has both');
        continue;
      }
      String a(List<double> v) => v.isEmpty ? '-' : mean(v).toStringAsFixed(2);
      stdout.writeln('  ${l.padRight(16)} $n | $higher/$n, ×${median(ratios).toStringAsFixed(2)}, ${a(aucSi)} | '
          '${a(aucHr)} | ${a(aucRm)} | ${(flagged / total * 100).toStringAsFixed(0)} % of $total');
    }
  }
}

Subject _read(File f) {
  final s = Subject(f.uri.pathSegments.last.replaceAll('.tsv', ''));
  for (final line in f.readAsLinesSync()) {
    final p = line.split('\t');
    switch (p[0]) {
      case 'K':
        s.keys[p[1]] = p[2];
      case 'B':
        s.beats.add((double.parse(p[1]), double.parse(p[2])));
      case 'G':
        s.gravity[int.parse(p[1])] = (double.parse(p[2]), double.parse(p[3]), double.parse(p[4]));
      case 'L':
        s.labels.add((int.parse(p[1]), int.parse(p[2]), p[3]));
    }
  }
  s.beats.sort((a, b) => a.$1.compareTo(b.$1));
  return s;
}

/// 1-Hz seconds over the labelled spans: the beats ending in each second,
/// heart rate from the latest beat (within 3 s), gravity if given.
(List<Second>, String? Function(int)) _seconds(Subject s) {
  final t0 = s.labels.map((l) => l.$1).reduce(math.min), t1 = s.labels.map((l) => l.$2).reduce(math.max);
  final rr = <int, List<int>>{};
  for (final b in s.beats) {
    if (b.$1 >= t0 && b.$1 < t1) rr.putIfAbsent(b.$1.floor(), () => []).add(b.$2.round());
  }
  final still = s.gravity.isEmpty;
  final out = <Second>[];
  int? lastRr;
  var lastAt = -100;
  for (var t = t0; t < t1; t++) {
    final here = rr[t] ?? const <int>[];
    if (here.isNotEmpty) {
      lastRr = here.last;
      lastAt = t;
    }
    final hr = lastRr != null && t - lastAt <= 3 ? (60000 / lastRr).round() : null;
    final g = still ? (0.0, 0.0, 1.0) : s.gravity[t];
    out.add(Second(ts: t, hr: hr, rrMs: here, ax: g?.$1, ay: g?.$2, az: g?.$3));
  }
  String? labelOf(int t) {
    for (final l in s.labels) {
      if (t >= l.$1 && t < l.$2) return l.$3;
    }
    return null;
  }

  return (out, labelOf);
}

String? _majority(String? Function(int) labelOf, int a, int b) {
  final c = <String, int>{};
  for (var t = a; t < b; t++) {
    final l = labelOf(t);
    if (l != null) c[l] = (c[l] ?? 0) + 1;
  }
  for (final e in c.entries) {
    if (e.value >= 0.8 * (b - a)) return e.key;
  }
  return null;
}

double _pct(List<double> v, double q) {
  final s = [...v]..sort();
  return s[(q * (s.length - 1)).round()];
}

/// Chance that a value from [x] exceeds one from [y] (ties count half).
double _auc(List<double> x, List<double> y) {
  var w = 0.0;
  for (final a in x) {
    for (final b in y) {
      w += a > b ? 1 : (a == b ? 0.5 : 0);
    }
  }
  return w / (x.length * y.length);
}
