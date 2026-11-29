// Max heart rate and VO₂max against graded treadmill tests
// (docs/metrics/prior-art/max-hr.md, vo2max.md).
//
// Dataset: PhysioNet "Treadmill Maximal Exercise Tests from the Exercise
// Physiology and Human Performance Lab of the University of Malaga" 1.0.1
// (Mongin et al. 2021; CC BY-NC-SA 4.0). 992 tests, breath-by-breath VO₂ and
// heart rate. Never stored in this repository: pass the folder holding
// subject-info.csv and test_measure.csv (or test_measure.csv.gz).
//
//   dart run tool/bench_treadmill.dart <folder> [--per-test <out.tsv>]
//
// Reference values per test: HRmax = highest 5-breath median heart rate while
// the belt was speeding up; VO₂max = highest 30-s mean VO₂ (ml/kg/min); a test
// counts as maximal when RER (VCO₂/VO₂) over that window is ≥ 1.10.
// No resting heart rate was measured: the lowest heart rate in the first
// minute (standing, then walking at 5 km/h) stands in, which is above lying
// rest, so ratio methods that divide by it read low.

import 'dart:io';
import 'dart:math' as math;

import 'package:metrics/metrics.dart';

class Sample {
  Sample(this.t, this.speed, this.hr, this.vo2, this.vco2);
  final double t, speed;
  final double? hr, vo2, vco2;
}

class Test {
  Test(this.id, this.age, this.weight, this.female, this.samples);
  final String id;
  final double age, weight;
  final bool female;
  final List<Sample> samples;
}

class Result {
  Result(this.t, this.hrMax, this.vo2max, this.rer, this.rest, this.ceiling, this.topSecond, this.peakSpeed,
      this.extAcsmPred, this.extAcsmMeas, this.extVo2Pred, this.extVo2Meas, this.swainPred, this.acsmBias);
  final Test t;
  final double hrMax, vo2max, rer, rest, peakSpeed;
  final int? ceiling;
  final double topSecond;
  // HR–speed: VO₂ from speed (ACSM) or measured VO₂, extrapolated to the
  // predicted (Tanaka/Gulati) or the measured max.
  final double? extAcsmPred, extAcsmMeas, extVo2Pred, extVo2Meas, swainPred;
  final double? acsmBias; // mean ACSM − measured VO₂ on submaximal running points
  /// HR–speed on running seconds only (≥ 8 km/h), speed taken [lag] s before
  /// the heart rate (the ramp's heart rate trails the belt), to the predicted max.
  Map<int, double?> runLag = {};
}

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/bench_treadmill.dart <folder> [--per-test <out.tsv>]');
    exit(64);
  }
  final dir = args.first;
  final pi = args.indexOf('--per-test');
  final tests = _load(dir);
  final results = <Result>[];
  var skipped = 0;
  for (final t in tests) {
    final r = _analyse(t);
    if (r == null) {
      skipped++;
    } else {
      results.add(r);
    }
  }
  stdout.writeln('${tests.length} tests, ${results.length} analysed ($skipped without heart rate or VO₂).');
  final maximal = [for (final r in results) if (r.rer >= 1.10) r];
  final adults = [for (final r in maximal) if (r.t.age >= 18) r];
  stdout.writeln('Maximal (RER ≥ 1.10): ${maximal.length}; adults: ${adults.length} '
      '(${adults.where((r) => !r.t.female).length} men, ${adults.where((r) => r.t.female).length} women).');
  final ages = [for (final r in adults) r.t.age]..sort();
  stdout.writeln('Adult age median ${ages[ages.length ~/ 2]}, range ${ages.first}–${ages.last}.\n');

  final groups = <String, List<Result>>{
    'men 18–29': [for (final r in adults) if (!r.t.female && r.t.age < 30) r],
    'men 30–39': [for (final r in adults) if (!r.t.female && r.t.age >= 30 && r.t.age < 40) r],
    'men 40+': [for (final r in adults) if (!r.t.female && r.t.age >= 40) r],
    'women 18–29': [for (final r in adults) if (r.t.female && r.t.age < 30) r],
    'women 30+': [for (final r in adults) if (r.t.female && r.t.age >= 30) r],
    'all men': [for (final r in adults) if (!r.t.female) r],
    'all women': [for (final r in adults) if (r.t.female) r],
    'under 18 (all)': [for (final r in maximal) if (r.t.age < 18) r],
  };

  stdout.writeln('## Max HR: predicted − measured (bpm): bias / SD / MAE / within ±10');
  final formulas = <String, double Function(Result)>{
    'Fox 220−age': (r) => 220 - r.t.age,
    'Tanaka': (r) => 208 - 0.7 * r.t.age,
    'Gulati': (r) => 206 - 0.88 * r.t.age,
    'Nes': (r) => 211 - 0.64 * r.t.age,
    'SAND default (by sex)': (r) => hrMaxForAge(r.t.age, sex: r.t.female ? Sex.female : Sex.male),
    'held ceiling (15 s)': (r) => r.ceiling!.toDouble(),
    'highest second': (r) => r.topSecond,
  };
  for (final g in groups.entries) {
    final measured = [for (final r in g.value) r.hrMax];
    stdout.writeln('${g.key} (n ${g.value.length}, measured ${_ms(measured)})');
    for (final f in formulas.entries) {
      final e = [for (final r in g.value) if (f.key != 'held ceiling (15 s)' || r.ceiling != null) f.value(r) - r.hrMax];
      stdout.writeln('  ${f.key.padRight(24)} ${_err(e, 10)}');
    }
  }

  stdout.writeln('\n## VO₂max (ml/kg/min): estimate − measured: bias / SD / MAE / within ±10 % / r');
  final methods = <String, double? Function(Result)>{
    'Uth by sex, first-minute HR as rest': (r) =>
        vo2maxUth(hrMax: hrMaxForAge(r.t.age, sex: r.t.female ? Sex.female : Sex.male), restingHr: r.rest,
            sex: r.t.female ? Sex.female : Sex.male),
    'Uth by sex, measured max': (r) =>
        vo2maxUth(hrMax: r.hrMax, restingHr: r.rest, sex: r.t.female ? Sex.female : Sex.male),
    'Swain %HRR≈%VO₂R, ACSM, pred. max': (r) => r.swainPred,
    'HR–speed, ACSM VO₂, pred. max': (r) => r.extAcsmPred,
    'HR–speed, running only, lag 0 s': (r) => r.runLag[0],
    'HR–speed, running only, lag 30 s': (r) => r.runLag[30],
    'HR–speed, running only, lag 60 s': (r) => r.runLag[60],
    'HR–speed, ACSM VO₂, measured max': (r) => r.extAcsmMeas,
    'HR–VO₂ (measured), pred. max': (r) => r.extVo2Pred,
    'HR–VO₂ (measured), measured max': (r) => r.extVo2Meas,
  };
  for (final g in groups.entries) {
    stdout.writeln('${g.key} (n ${g.value.length}, measured ${_ms([for (final r in g.value) r.vo2max])})');
    for (final m in methods.entries) {
      final pairs = [
        for (final r in g.value)
          if (m.value(r) case final v?) (v, r.vo2max),
      ];
      final e = [for (final p in pairs) (p.$1 - p.$2) / p.$2 * 100];
      final abs = [for (final p in pairs) p.$1 - p.$2];
      stdout.writeln('  ${m.key.padRight(36)} ${_err(abs, null)}  |  % ${_err(e, 10)}  r ${_r(pairs).toStringAsFixed(2)}');
    }
  }
  final bias = [for (final r in adults) ?r.acsmBias];
  stdout.writeln('\nACSM running equation (0 % grade) − measured VO₂ on submaximal running seconds, '
      'mean per test: ${_err(bias, null)}');
  final rests = [for (final r in adults) r.rest]..sort();
  stdout.writeln('First-minute heart rate (rest proxy): median ${rests[rests.length ~/ 2]}, '
      'IQR ${rests[rests.length ~/ 4]}–${rests[rests.length * 3 ~/ 4]}');

  if (pi >= 0) {
    final b = StringBuffer('test\tage\tfemale\tweight\trer\thr_max\tvo2max\trest\tceiling\ttop_second\tpeak_speed\t'
        'ext_acsm_pred\text_acsm_meas\text_vo2_pred\text_vo2_meas\tswain_pred\tacsm_bias\n');
    String f(double? v) => v == null ? '' : v.toStringAsFixed(2);
    for (final r in results) {
      b.writeln([
        r.t.id, r.t.age, r.t.female ? 1 : 0, r.t.weight, f(r.rer), f(r.hrMax), f(r.vo2max), f(r.rest),
        r.ceiling ?? '', f(r.topSecond), f(r.peakSpeed), f(r.extAcsmPred), f(r.extAcsmMeas), f(r.extVo2Pred),
        f(r.extVo2Meas), f(r.swainPred), f(r.acsmBias),
      ].join('\t'));
    }
    File(args[pi + 1]).writeAsStringSync(b.toString());
  }
}

List<Test> _load(String dir) {
  final info = <String, List<String>>{};
  final lines = File('$dir/subject-info.csv').readAsLinesSync();
  for (final l in lines.skip(1)) {
    final p = l.split(',');
    if (p.length >= 8) info[p[7].trim()] = p;
  }
  final plain = File('$dir/test_measure.csv');
  final text = plain.existsSync()
      ? plain.readAsStringSync()
      : String.fromCharCodes(gzip.decode(File('$dir/test_measure.csv.gz').readAsBytesSync()));
  final byTest = <String, List<Sample>>{};
  for (final l in text.split('\n').skip(1)) {
    final p = l.split(',');
    if (p.length < 9) continue;
    final t = double.tryParse(p[0]), sp = double.tryParse(p[1]);
    if (t == null || sp == null) continue;
    byTest.putIfAbsent(p[7].trim(), () => []).add(Sample(t, sp, double.tryParse(p[2]), double.tryParse(p[3]), double.tryParse(p[4])));
  }
  return [
    for (final e in byTest.entries)
      if (info[e.key] case final i?)
        Test(e.key, double.parse(i[0]), double.parse(i[1]), i[5].trim() == '1', e.value..sort((a, b) => a.t.compareTo(b.t))),
  ];
}

/// ACSM metabolic equations, level ground (ml/kg/min); km/h in.
double acsmVo2(double kmh) {
  final mMin = kmh * 1000 / 60;
  return kmh >= 8 ? 0.2 * mMin + 3.5 : 0.1 * mMin + 3.5;
}

Result? _analyse(Test t) {
  final s = t.samples;
  if (s.length < 60) return null;
  // Exercise phase: up to the moment of peak speed.
  var peakI = 0;
  for (var i = 0; i < s.length; i++) {
    if (s[i].speed > s[peakI].speed) peakI = i;
  }
  final ex = s.sublist(0, peakI + 1);
  final hrs = [for (final x in ex) x.hr];
  if (hrs.whereType<double>().where((h) => h > 30).length < 30) return null;
  // HRmax: highest median of 5 consecutive breaths.
  var hrMax = 0.0;
  for (var i = 0; i + 5 <= ex.length; i++) {
    final w = [for (var k = i; k < i + 5; k++) if (ex[k].hr case final h? when h > 30 && h < 240) h];
    if (w.length >= 3) hrMax = math.max(hrMax, median(w));
  }
  // VO₂max: highest 30-s mean, with RER over the same window.
  var vo2 = 0.0, rer = 0.0;
  for (var i = 0; i < ex.length; i++) {
    var sv = 0.0, sc = 0.0, n = 0;
    for (var k = i; k < ex.length && ex[k].t < ex[i].t + 30; k++) {
      if (ex[k].vo2 case final v? when v > 0) {
        sv += v;
        sc += ex[k].vco2 ?? 0;
        n++;
      }
    }
    if (n >= 5 && sv / n > vo2) {
      vo2 = sv / n;
      rer = sc / sv;
    }
  }
  if (vo2 == 0 || hrMax == 0) return null;
  final vo2max = vo2 / t.weight;
  final first = [for (final x in s) if (x.t <= 60 && x.hr != null && x.hr! > 30) x.hr!];
  if (first.isEmpty) return null;
  final rest = first.reduce(math.min);

  // 1-Hz series (last breath carried forward) for the held ceiling.
  final secs = <Second>[];
  var j = 0;
  for (var sec = 0; sec <= ex.last.t.floor(); sec++) {
    while (j + 1 < ex.length && ex[j + 1].t <= sec) {
      j++;
    }
    final h = ex[j].hr;
    if (h != null && h > 30) secs.add(Second(ts: sec, hr: h.round(), ax: 0, ay: 0, az: 1.1)); // on the belt: moving
  }
  final ceiling = activityHrCeiling(secs);
  final top = [for (final x in ex) if (x.hr case final h? when h < 240) h].reduce(math.max);

  // HR–speed: submaximal seconds of the ramp (belt above 5 km/h, heart rate
  // under 85 % of the predicted max), as a steady run or walk would give.
  final sex = t.female ? Sex.female : Sex.male;
  final predMax = hrMaxForAge(t.age, sex: sex);
  final ptsA = <(double, double)>[], ptsV = <(double, double)>[];
  final acsmErr = <double>[];
  for (final x in ex) {
    final h = x.hr;
    if (h == null || h < 30 || x.speed <= 5.05 || h > 0.85 * predMax) continue;
    ptsA.add((acsmVo2(x.speed), h));
    if (x.vo2 case final v? when v > 0) {
      ptsV.add((v / t.weight, h));
      if (x.speed >= 8) acsmErr.add(acsmVo2(x.speed) - v / t.weight);
    }
  }
  double? extrapolate(List<(double, double)> pts, double toHr) {
    if (pts.length < 10) return null;
    final xs = [for (final p in pts) p.$1], ys = [for (final p in pts) p.$2];
    final mx = mean(xs), my = mean(ys);
    var sxy = 0.0, sxx = 0.0;
    for (var i = 0; i < pts.length; i++) {
      sxy += (xs[i] - mx) * (ys[i] - my);
      sxx += (xs[i] - mx) * (xs[i] - mx);
    }
    if (sxx == 0 || sxy <= 0) return null;
    final slope = sxy / sxx;
    // Too little HR range to extrapolate from.
    if (ys.reduce(math.max) - ys.reduce(math.min) < 20) return null;
    return mx + (toHr - my) / slope;
  }

  // Swain: each submaximal second gives VO₂max = 3.5 + (VO₂ − 3.5) / %HRR;
  // the median over seconds between 40 and 85 % of reserve.
  final sw = <double>[];
  for (final p in ptsA) {
    final x = (p.$2 - rest) / (predMax - rest);
    if (x >= 0.40 && x <= 0.85) sw.add(3.5 + (p.$1 - 3.5) / x);
  }
  final runLag = <int, double?>{};
  for (final lag in [0, 30, 60]) {
    final pts = <(double, double)>[];
    var k = 0;
    for (final x in ex) {
      final h = x.hr;
      if (h == null || h < 30 || h > 0.85 * predMax) continue;
      while (k + 1 < ex.length && ex[k + 1].t <= x.t - lag) {
        k++;
      }
      if (ex[k].t > x.t - lag) continue;
      if (ex[k].speed >= 8) pts.add((acsmVo2(ex[k].speed), h));
    }
    runLag[lag] = extrapolate(pts, predMax);
  }
  return Result(
    t, hrMax, vo2max, rer, rest, ceiling, top, s[peakI].speed,
    extrapolate(ptsA, predMax), extrapolate(ptsA, hrMax), extrapolate(ptsV, predMax), extrapolate(ptsV, hrMax),
    sw.length >= 10 ? median(sw) : null,
    acsmErr.length >= 10 ? mean(acsmErr) : null,
  )..runLag = runLag;
}

String _ms(List<double> v) => v.isEmpty ? '-' : '${mean(v).toStringAsFixed(1)} ± ${sampleSd(v).toStringAsFixed(1)}';

String _err(List<double> e, double? band) {
  if (e.isEmpty) return '-';
  final mu = mean(e), sd = sampleSd(e);
  final mae = mean([for (final x in e) x.abs()]);
  final w = band == null ? '' : '  ±${band.toStringAsFixed(0)} ${(e.where((x) => x.abs() <= band).length / e.length * 100).toStringAsFixed(0)} %';
  return '${mu.toStringAsFixed(1).padLeft(6)} ${sd.toStringAsFixed(1).padLeft(5)} ${mae.toStringAsFixed(1).padLeft(5)}$w  (n ${e.length})';
}

double _r(List<(double, double)> p) {
  if (p.length < 3) return double.nan;
  final xs = [for (final q in p) q.$1], ys = [for (final q in p) q.$2];
  final mx = mean(xs), my = mean(ys);
  var sxy = 0.0, sxx = 0.0, syy = 0.0;
  for (var i = 0; i < p.length; i++) {
    sxy += (xs[i] - mx) * (ys[i] - my);
    sxx += (xs[i] - mx) * (xs[i] - mx);
    syy += (ys[i] - my) * (ys[i] - my);
  }
  return sxy / math.sqrt(sxx * syy);
}
