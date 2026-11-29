import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart' show Value;
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

/// Version of the methods that produced a stored night. Bump when a metric
/// changes so stored nights are recomputed.
const kNightAlgorithm = 'sleep-v4+hrv-v1+stages-v2+breath-v3'; // breath-v3: the peak refined between the 0.3 /min grid steps; sleep-v4: heart rate trims the motion window only when it covers 60 % of it

Second _toSecond(StrapSampleRow r) => Second(
  ts: r.tsEpoch,
  hr: r.hr,
  rrMs: r.rrMs.isEmpty ? const [] : [for (final v in r.rrMs.split(',')) int.parse(v)],
  ax: r.accelX,
  ay: r.accelY,
  az: r.accelZ,
  skinTempC: r.skinTempC,
);

/// Local noon that starts the analysis day containing [t]'s most recent
/// morning (before noon: yesterday noon).
int analysisDayStart(DateTime t) {
  final noonToday = DateTime(t.year, t.month, t.day, 12);
  final start = t.isBefore(noonToday) ? noonToday.subtract(const Duration(days: 1)) : noonToday;
  return start.millisecondsSinceEpoch ~/ 1000;
}

bool _running = false;

/// Analyses every stored day into a night. Days already analysed with the
/// current methods are skipped, except the last two (data may still arrive).
Future<void> updateNights(AppDatabase db) async {
  if (_running) return;
  _running = true;
  try {
    final cov = await db.watchStrapCoverage().first;
    if (cov.first == null || cov.last == null) return;
    final firstDay = analysisDayStart(DateTime.fromMillisecondsSinceEpoch(cov.first! * 1000));
    final lastDay = analysisDayStart(DateTime.fromMillisecondsSinceEpoch(cov.last! * 1000));
    for (var day = firstDay; day <= lastDay; day = _nextNoon(day)) {
      final stored = await db.nightFor(day);
      final recent = lastDay - day < 2 * 86400;
      if (stored != null && stored.algorithmVersion == kNightAlgorithm && !recent) continue;
      // Past 90 days the phone keeps motion only per minute: keep the night
      // analysed at full detail rather than redo it on thinned data. Newer
      // methods are re-run on those days from the Mac's day files.
      if (stored != null && lastDay - day > AppDatabase.thinAfterDays * 86400) continue;
      final rows = await db.strapSamplesBetween(day, day + 86400);
      if (rows.length < 3600) continue;
      final seconds = [for (final r in rows) _toSecond(r)];
      final payload = await Isolate.run(() => _analyse(seconds, day));
      if (payload == null) continue;
      await db.saveNight(SleepNightsCompanion.insert(
        dayStart: Value(day),
        onset: payload['onset'] as int,
        wake: payload['wake'] as int,
        asleepSeconds: payload['asleep'] as int,
        payload: jsonEncode(payload),
        algorithmVersion: kNightAlgorithm,
        computedAtUtc: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      ));
    }
  } finally {
    _running = false;
  }
}

/// Next local noon (handles daylight-saving days of 23 or 25 hours).
int _nextNoon(int noonEpoch) {
  final d = DateTime.fromMillisecondsSinceEpoch(noonEpoch * 1000);
  return DateTime(d.year, d.month, d.day + 1, 12).millisecondsSinceEpoch ~/ 1000;
}

Map<String, Object?>? _analyse(List<Second> seconds, int dayStart) {
  final n0 = detectSleep(seconds, dayStart);
  if (n0 == null || n0.windowSeconds < 3 * 3600) return null;
  // Back to sleep within 45 min of waking is still the night (sleep-v3).
  final rest0 = restingHr([for (final s in seconds) if (s.ts >= n0.onset && s.ts < n0.wake) s], n0.onset, n0.wake).lowest30;
  final n = extendForResleep(n0, seconds, restingHr: rest0 ?? 55);
  final night = [for (final s in seconds) if (s.ts >= n.onset && s.ts < n.wake) s];
  final d = sleepDetails(n, seconds);
  final h = nightlyHrv(night, n.onset, n.wake);
  final r = restingHr(night, n.onset, n.wake);
  final st = stageNight(night, n.onset, n.wake, wakeBouts: n.wakeBouts);
  final wakeDay = DateTime.fromMillisecondsSinceEpoch(n.wake * 1000).weekday;
  // Waking within 15 min of the last stored second may just be where the
  // download stops: provisional until more data arrives.
  final lastTs = seconds.isEmpty ? n.wake : seconds.last.ts;
  return {
    'onset': n.onset,
    'wake': n.wake,
    'asleep': n.asleepSeconds,
    'window': n.windowSeconds,
    'efficiency': n.efficiency,
    'usedHr': n.usedHeartRate,
    'agree': n.methodsAgree,
    'confidence': n.confidence,
    'motionOnset': n.motionOnset,
    'wakeBouts': [for (final b in n.wakeBouts) [b.$1, b.$2]],
    'naps': [for (final b in n.naps) [b.$1, b.$2]],
    'awakenings': d.awakenings,
    'longestAwake': d.longestAwakeningSeconds,
    'stillBefore': d.stillBeforeSleepSeconds,
    'midpoint': d.midpoint,
    'hrDip': d.hrDipPct,
    'hrDipBand': d.hrDipBand,
    'breathing': d.breathingRate,
    'breathingConfidence': d.breathingConfidence,
    'hrv': h.rmssd,
    'lnHrv': h.lnRmssd,
    'sdnnIndex': h.sdnnIndex,
    'hrvWindows': h.validWindows,
    'hrvTotalWindows': h.totalWindows,
    'beatsKept': h.keptFraction,
    'hrvQuiet': h.quietRmssd,
    'hrvConfidence': h.confidence,
    'rhr': r.lowest30,
    'rhr5': r.lowest5,
    'sleepHrMean': r.sleepMean,
    'skinTemp': nightlySkinTemp(night, n.onset, n.wake),
    'stages': st?.encode(),
    'stagesStart': st?.start,
    'stagesEpoch': st?.epochSec,
    'stagesConfidence': st?.confidence,
    // Weekend nights count as free nights for sleep need (spec 21).
    'free': wakeDay == DateTime.saturday || wakeDay == DateTime.sunday,
    'provisional': lastTs - n.wake < 15 * 60,
  };
}

/// A stored night, decoded for the screens.
class StoredNight {
  StoredNight(this.row) : p = jsonDecode(row.payload) as Map<String, dynamic>;
  final SleepNightRow row;
  final Map<String, dynamic> p;

  int get onset => row.onset;
  int get wake => row.wake;
  int get asleep => row.asleepSeconds;
  int get window => p['window'] as int;
  double get efficiency => (p['efficiency'] as num).toDouble();
  bool get usedHr => p['usedHr'] as bool;
  bool get agree => p['agree'] as bool;
  double get confidence => (p['confidence'] as num).toDouble();
  List<(int, int)> get wakeBouts => [for (final b in p['wakeBouts'] as List) ((b as List)[0] as int, b[1] as int)];
  List<(int, int)> get naps => [for (final b in p['naps'] as List) ((b as List)[0] as int, b[1] as int)];
  int get awakenings => p['awakenings'] as int;
  int get longestAwake => p['longestAwake'] as int;
  int? get stillBefore => p['stillBefore'] as int?;

  /// When the night's still stretch began (the motion window's start), at or
  /// before [onset].
  int? get motionOnset => p['motionOnset'] as int?;
  double? _d(String k) => (p[k] as num?)?.toDouble();
  double? get hrDip => _d('hrDip');
  String? get hrDipBand => p['hrDipBand'] as String?;
  double? get breathing => _d('breathing');
  double get breathingConfidence => _d('breathingConfidence') ?? 0;
  double? get hrv => _d('hrv');
  double? get lnHrv => _d('lnHrv');
  int get hrvWindows => p['hrvWindows'] as int;
  double get beatsKept => _d('beatsKept') ?? 0;
  double? get hrvQuiet => _d('hrvQuiet');
  double? get rhr => _d('rhr');
  double? get sleepHrMean => _d('sleepHrMean');
  bool get free => p['free'] as bool;

  /// Settled skin temperature (°C), on straps that measure it.
  double? get skinTemp => _d('skinTemp');

  /// Sleep stages (an estimate; docs/metrics/22-sleep-stages.md), or null.
  SleepStages? get stages {
    final s = p['stages'] as String?;
    if (s == null || s.isEmpty) return null;
    return SleepStages.decode(s,
        start: p['stagesStart'] as int, epochSec: p['stagesEpoch'] as int? ?? 30, confidence: _d('stagesConfidence') ?? 0);
  }

  /// Waking time not final: the stored data ends near it.
  bool get provisional => p['provisional'] as bool? ?? false;

  NightSummary get summary => NightSummary(
    dayStart: row.dayStart,
    onset: onset,
    wake: wake,
    asleepSeconds: asleep,
    wakeBouts: wakeBouts,
    free: free,
  );
}

/// Everything the sleep screens show: last night plus multi-night measures.
class SleepPicture {
  const SleepPicture(
      {required this.last, required this.recent, required this.regularity, required this.need, this.window = const []});
  final StoredNight last;

  /// Up to 30 nights, oldest first.
  final List<StoredNight> recent;

  /// Up to 60 nights, oldest first, for [byDay]; [recent] when empty.
  final List<StoredNight> window;

  /// [v] for each of the last 60 calendar days up to last night's wake,
  /// oldest first, null where there was no night. Pass it to `baselineOf`:
  /// the 7-day trend then covers 7 days and the normal 60, however many
  /// nights are missing (S1; design spec data-gaps §3.8).
  List<double?> byDay(double? Function(StoredNight) v) => nightsByDay(window.isEmpty ? recent : window, v);
  final Regularity regularity;
  final SleepNeed need;
}

/// [v] per calendar day (by wake date) over the [days] days up to the last
/// night, oldest first; null for a day without a night, the latest night when
/// two woke on one day.
List<double?> nightsByDay(List<StoredNight> nights, double? Function(StoredNight) v, {int days = 60}) {
  if (nights.isEmpty) return const [];
  DateTime date(int t) {
    final d = DateTime.fromMillisecondsSinceEpoch(t * 1000);
    return DateTime.utc(d.year, d.month, d.day);
  }

  final end = date(nights.last.wake);
  final out = List<double?>.filled(days, null);
  for (final n in nights) {
    final i = days - 1 - end.difference(date(n.wake)).inDays;
    if (i >= 0 && i < days) out[i] = v(n) ?? out[i];
  }
  return out;
}

/// The sleep picture as of the night that woke at [upToWake] (unix s), or the
/// latest night when null.
Future<SleepPicture?> loadSleepPicture(AppDatabase db, {int? upToWake}) async {
  final rows = upToWake == null ? await db.watchRecentNights(limit: 60).first : await db.nightsUpTo(upToWake);
  if (rows.isEmpty) return null;
  final nights = [for (final r in rows.reversed) StoredNight(r)];
  final last7 = nights.length > 7 ? nights.sublist(nights.length - 7) : nights;
  // The SRI compares each day with the next, so it needs consecutive days.
  var consecutive = true;
  for (var i = 1; i < last7.length; i++) {
    final gap = last7[i].row.dayStart - last7[i - 1].row.dayStart;
    if (gap < 82800 || gap > 90000) consecutive = false;
  }
  final reg = regularity([for (final n in last7) n.summary]);
  return SleepPicture(
    last: nights.last,
    recent: nights.length > 30 ? nights.sublist(nights.length - 30) : nights,
    regularity: consecutive
        ? reg
        : Regularity(sri: null, onsetSdMin: reg.onsetSdMin, wakeSdMin: reg.wakeSdMin, nights: reg.nights),
    need: sleepNeed([for (final n in nights) n.summary]),
    window: nights.length > 60 ? nights.sublist(nights.length - 60) : nights,
  );
}
