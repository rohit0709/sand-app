import 'package:model/model.dart';

import 'csv.dart';

/// The four files in a WHOOP data export.
enum WhoopFile { cycles, sleeps, workouts, journal }

/// Everything parsed from one WHOOP export.
class WhoopExport {
  const WhoopExport({
    this.cycles = const [],
    this.sleeps = const [],
    this.workouts = const [],
    this.journal = const [],
    this.skippedRows = 0,
  });

  final List<DailyCycle> cycles;
  final List<SleepRecord> sleeps;
  final List<WorkoutRecord> workouts;
  final List<JournalAnswer> journal;

  /// Rows that could not be read (missing or malformed timestamps).
  final int skippedRows;
}

/// Reads the CSV files from a WHOOP data export, or from NOOP's "Export CSV"
/// zip (the same four files, in UTC, with a Source column).
///
/// Timestamps in the export are local wall-clock times plus a "Cycle timezone"
/// column such as `UTC+05:30`; they are converted to exact instants here.
class WhoopExportImporter {
  const WhoopExportImporter();

  /// NOOP's export adds a Source column; its own computed rows read
  /// "noop (APPROXIMATE)". A WHOOP export has no such column.
  static DataSource _source(Map<String, String> r) =>
      (r['Source'] ?? '').trim().toLowerCase().startsWith('noop') ? DataSource.noopExport : DataSource.whoopExport;

  /// Identifies which export file a CSV is, from its header line.
  static WhoopFile? detect(String csvText) {
    final firstLine = csvText.split('\n').first;
    if (firstLine.contains('Question text')) return WhoopFile.journal;
    if (firstLine.contains('Activity name')) return WhoopFile.workouts;
    if (firstLine.contains('Recovery score %')) return WhoopFile.cycles;
    if (firstLine.contains('Sleep onset') && firstLine.contains('Nap')) {
      return WhoopFile.sleeps;
    }
    return null;
  }

  /// Parses any subset of the four files. Pass the raw CSV text of each.
  WhoopExport parse({
    String? cyclesCsv,
    String? sleepsCsv,
    String? workoutsCsv,
    String? journalCsv,
  }) {
    var skipped = 0;
    final cycles = <DailyCycle>[];
    final sleeps = <SleepRecord>[];
    final workouts = <WorkoutRecord>[];
    final journal = <JournalAnswer>[];

    for (final r in _rows(cyclesCsv)) {
      final c = _cycle(r);
      c == null ? skipped++ : cycles.add(c);
    }
    for (final r in _rows(sleepsCsv)) {
      final s = _sleep(r);
      s == null ? skipped++ : sleeps.add(s);
    }
    for (final r in _rows(workoutsCsv)) {
      final w = _workout(r);
      w == null ? skipped++ : workouts.add(w);
    }
    for (final r in _rows(journalCsv)) {
      final j = _journal(r);
      j == null ? skipped++ : journal.add(j);
    }

    return WhoopExport(
      cycles: cycles,
      sleeps: sleeps,
      workouts: workouts,
      journal: journal,
      skippedRows: skipped,
    );
  }

  List<Map<String, String>> _rows(String? csv) =>
      csv == null ? const [] : parseCsvWithHeader(csv);

  DailyCycle? _cycle(Map<String, String> r) {
    final offset = parseUtcOffset(r['Cycle timezone']);
    if (offset == null) return null;
    final start = parseLocal(r['Cycle start time'], offset);
    if (start == null) return null;
    final wake = parseLocal(r['Wake onset'], offset);
    return DailyCycle(
      source: _source(r),
      day: wake?.localDay ?? cycleDay(start),
      start: start,
      end: parseLocal(r['Cycle end time'], offset),
      recoveryPct: _num(r['Recovery score %']),
      restingHr: _num(r['Resting heart rate (bpm)']),
      hrvMs: _num(r['Heart rate variability (ms)']),
      skinTempC: _num(r['Skin temp (celsius)']),
      spo2Pct: _num(r['Blood oxygen %']),
      dayStrain: _num(r['Day Strain']),
      energyKcal: _num(r['Energy burned (cal)']),
      maxHr: _num(r['Max HR (bpm)']),
      avgHr: _num(r['Average HR (bpm)']),
    );
  }

  SleepRecord? _sleep(Map<String, String> r) {
    final offset = parseUtcOffset(r['Cycle timezone']);
    if (offset == null) return null;
    final onset = parseLocal(r['Sleep onset'], offset);
    final wake = parseLocal(r['Wake onset'], offset);
    if (onset == null || wake == null) return null;
    return SleepRecord(
      source: _source(r),
      onset: onset,
      wake: wake,
      isNap: r['Nap']?.toLowerCase() == 'true',
      performancePct: _num(r['Sleep performance %']),
      respiratoryRate: _num(r['Respiratory rate (rpm)']),
      asleepMin: _num(r['Asleep duration (min)']),
      inBedMin: _num(r['In bed duration (min)']),
      lightMin: _num(r['Light sleep duration (min)']),
      deepMin: _num(r['Deep (SWS) duration (min)']),
      remMin: _num(r['REM duration (min)']),
      awakeMin: _num(r['Awake duration (min)']),
      needMin: _num(r['Sleep need (min)']),
      debtMin: _num(r['Sleep debt (min)']),
      efficiencyPct: _num(r['Sleep efficiency %']),
      consistencyPct: _num(r['Sleep consistency %']),
    );
  }

  WorkoutRecord? _workout(Map<String, String> r) {
    final offset = parseUtcOffset(r['Cycle timezone']);
    if (offset == null) return null;
    final start = parseLocal(r['Workout start time'], offset);
    final end = parseLocal(r['Workout end time'], offset);
    if (start == null || end == null) return null;
    return WorkoutRecord(
      source: _source(r),
      start: start,
      end: end,
      activityName: r['Activity name'] ?? 'Activity',
      strain: _num(r['Activity Strain']),
      energyKcal: _num(r['Energy burned (cal)']),
      maxHr: _num(r['Max HR (bpm)']),
      avgHr: _num(r['Average HR (bpm)']),
      hrZonePct: [
        for (var z = 1; z <= 5; z++) _num(r['HR Zone $z %']) ?? 0,
      ],
      gpsEnabled: r['GPS enabled']?.toLowerCase() == 'true',
    );
  }

  JournalAnswer? _journal(Map<String, String> r) {
    final offset = parseUtcOffset(r['Cycle timezone']);
    if (offset == null) return null;
    final start = parseLocal(r['Cycle start time'], offset);
    final question = r['Question text'];
    if (start == null || question == null || question.isEmpty) return null;
    final notes = r['Notes'];
    return JournalAnswer(
      source: _source(r),
      day: cycleDay(start),
      question: question,
      answeredYes: r['Answered yes']?.toLowerCase() == 'true',
      notes: (notes == null || notes.isEmpty) ? null : notes,
    );
  }

  static double? _num(String? s) =>
      (s == null || s.isEmpty) ? null : double.tryParse(s);
}

/// Parses `UTC+05:30`, `UTC-04:00` or `UTC` into an offset.
Duration? parseUtcOffset(String? s) {
  if (s == null) return null;
  final t = s.trim();
  if (t == 'UTC' || t == 'Z') return Duration.zero;
  final m = RegExp(r'^UTC([+-])(\d{1,2}):?(\d{2})$').firstMatch(t);
  if (m == null) return null;
  final d = Duration(hours: int.parse(m[2]!), minutes: int.parse(m[3]!));
  return m[1] == '-' ? -d : d;
}

/// Parses `2026-10-09 19:12:00` as wall-clock time at [offset].
LocalTime? parseLocal(String? s, Duration offset) {
  if (s == null || s.isEmpty) return null;
  final wall = DateTime.tryParse('${s.replaceFirst(' ', 'T')}Z');
  if (wall == null) return null;
  return LocalTime(wall.subtract(offset), offset);
}

/// The morning a cycle belongs to, judged from when it started (sleep onset).
/// Falling asleep in the evening (18:00 or later) belongs to the next morning.
DateTime cycleDay(LocalTime start) {
  final day = start.localDay;
  return start.wallClock.hour >= 18 ? day.add(const Duration(days: 1)) : day;
}
