import 'dart:convert';

import 'package:drift/drift.dart';

import 'gaps.dart';

// Storage conventions:
// - instants are stored as Unix seconds (UTC) in `*Utc` columns,
//   with the UTC offset that applied in `offsetMin`;
// - calendar days are stored as 'YYYY-MM-DD' text;
// - `source` is the DataSource name, so one table can hold data from WHOOP,
//   OpenStrap Edge, our own strap connection and manual entries side by side.

@DataClassName('CycleRow')
class DailyCycles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get source => text()();
  TextColumn get day => text()();
  IntColumn get startUtc => integer()();
  IntColumn get offsetMin => integer()();
  IntColumn get endUtc => integer().nullable()();
  RealColumn get recoveryPct => real().nullable()();
  RealColumn get restingHr => real().nullable()();
  RealColumn get hrvMs => real().nullable()();
  RealColumn get skinTempC => real().nullable()();
  RealColumn get spo2Pct => real().nullable()();
  RealColumn get dayStrain => real().nullable()();
  RealColumn get energyKcal => real().nullable()();
  RealColumn get maxHr => real().nullable()();
  RealColumn get avgHr => real().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {source, startUtc},
  ];
}

@DataClassName('SleepRow')
class Sleeps extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get source => text()();
  IntColumn get onsetUtc => integer()();
  IntColumn get wakeUtc => integer()();
  IntColumn get offsetMin => integer()();
  BoolColumn get isNap => boolean()();
  RealColumn get performancePct => real().nullable()();
  RealColumn get respiratoryRate => real().nullable()();
  RealColumn get asleepMin => real().nullable()();
  RealColumn get inBedMin => real().nullable()();
  RealColumn get lightMin => real().nullable()();
  RealColumn get deepMin => real().nullable()();
  RealColumn get remMin => real().nullable()();
  RealColumn get awakeMin => real().nullable()();
  RealColumn get needMin => real().nullable()();
  RealColumn get debtMin => real().nullable()();
  RealColumn get efficiencyPct => real().nullable()();
  RealColumn get consistencyPct => real().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {source, onsetUtc},
  ];
}

@DataClassName('WorkoutRow')
class Workouts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get source => text()();
  IntColumn get startUtc => integer()();
  IntColumn get endUtc => integer()();
  IntColumn get offsetMin => integer()();
  TextColumn get activityName => text()();
  RealColumn get strain => real().nullable()();
  RealColumn get energyKcal => real().nullable()();
  RealColumn get maxHr => real().nullable()();
  RealColumn get avgHr => real().nullable()();

  /// Percent of time in HR zones 1–5, comma separated.
  TextColumn get hrZonePct => text().withDefault(const Constant(''))();
  BoolColumn get gpsEnabled => boolean().withDefault(const Constant(false))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {source, startUtc},
  ];
}

@DataClassName('JournalRow')
class JournalAnswers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get source => text()();
  TextColumn get day => text()();
  TextColumn get question => text()();
  BoolColumn get answeredYes => boolean()();
  TextColumn get notes => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {source, day, question},
  ];
}

/// One second of decoded strap data (WHOOP 4.0 historical record).
@DataClassName('StrapSampleRow')
class StrapSamples extends Table {
  TextColumn get deviceId => text()();
  IntColumn get tsEpoch => integer()();
  IntColumn get hr => integer().nullable()();

  /// Beat-to-beat intervals in ms, comma separated.
  TextColumn get rrMs => text().withDefault(const Constant(''))();
  RealColumn get accelX => real().nullable()();
  RealColumn get accelY => real().nullable()();
  RealColumn get accelZ => real().nullable()();
  IntColumn get ppgGreen => integer().nullable()();
  IntColumn get opticalRaw => integer().nullable()();
  IntColumn get ambientRaw => integer().nullable()();

  /// °C, on straps that measure it (WHOOP 5.0).
  RealColumn get skinTempC => real().nullable()();
  IntColumn get layoutVersion => integer()();

  @override
  Set<Column> get primaryKey => {deviceId, tsEpoch};
}

/// Straps by a small number, so hour chunks don't repeat a 36-character id.
@DataClassName('StrapDeviceRow')
class StrapDevices extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get uuid => text().unique()();
}

/// One hour of strap seconds, packed (strap_pack.dart). Finished hours move
/// here from [StrapSamples], which keeps only the newest ones.
@DataClassName('StrapHourRow')
class StrapHours extends Table {
  IntColumn get device => integer()();

  /// Unix seconds at the start of the hour.
  IntColumn get hour => integer()();
  IntColumn get format => integer()();
  IntColumn get count => integer()();
  IntColumn get firstTs => integer()();
  IntColumn get lastTs => integer()();
  BlobColumn get seconds => blob()();

  @override
  Set<Column> get primaryKey => {device, hour};

  @override
  bool get withoutRowId => true;
}

/// One hour of raw strap packets, packed (strap_pack.dart). Kept until it is
/// written to a day file and the Mac has it (docs/devices/sync-and-storage.md).
@DataClassName('RawHourRow')
class RawHours extends Table {
  IntColumn get device => integer()();
  IntColumn get hour => integer()();
  IntColumn get format => integer()();
  IntColumn get count => integer()();
  BlobColumn get packets => blob()();

  @override
  Set<Column> get primaryKey => {device, hour};

  @override
  bool get withoutRowId => true;
}

/// Raw bytes of every strap packet worth keeping (historical records,
/// including ones no decoder understands yet).
@DataClassName('RawStrapRow')
class RawStrapRecords extends Table {
  TextColumn get deviceId => text()();
  TextColumn get key => text()();
  IntColumn get packetType => integer()();
  IntColumn get receivedAtUtc => integer()();
  IntColumn get tsEpoch => integer().nullable()();
  BoolColumn get decoded => boolean()();
  BlobColumn get bytes => blob()();

  @override
  Set<Column> get primaryKey => {deviceId, key};
}

/// One analysed night (noon-to-noon day). Measures are stored as JSON so new
/// fields need no migration; [algorithmVersion] says which methods made it.
@DataClassName('SleepNightRow')
class SleepNights extends Table {
  /// Local noon that starts the analysis day (unix seconds).
  IntColumn get dayStart => integer()();
  IntColumn get onset => integer()();
  IntColumn get wake => integer()();
  IntColumn get asleepSeconds => integer()();
  TextColumn get payload => text()();
  TextColumn get algorithmVersion => text()();
  IntColumn get computedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {dayStart};
}

/// A place you named: home, gym, academy, pool and so on.
@DataClassName('PlaceRow')
class Places extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// One of home, office, gym, academy, pool, pitch, other.
  TextColumn get kind => text()();
  RealColumn get lat => real()();
  RealColumn get lon => real()();
  RealColumn get radiusM => real().withDefault(const Constant(150))();
  IntColumn get createdAtUtc => integer()();
}

/// A stay somewhere, from iOS visit monitoring.
@DataClassName('VisitRow')
class Visits extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Null when iOS did not see the arrival (or departure) itself.
  IntColumn get arriveUtc => integer().nullable()();
  IntColumn get departUtc => integer().nullable()();
  RealColumn get lat => real()();
  RealColumn get lon => real()();
  RealColumn get accuracyM => real()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {arriveUtc, lat, lon},
  ];
}

/// What an activity was: the label you gave it, with the features it had,
/// so recognition can learn from it (docs/metrics/42-activity-recognition.md).
@DataClassName('ActivityLabelRow')
class ActivityLabels extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get startUtc => integer()();
  IntColumn get endUtc => integer()();

  /// An ActivityLabel name: lift, bjj, football, walk, …
  TextColumn get label => text()();

  /// Whether it counts as training (your choice, or the label's default).
  BoolColumn get training => boolean()();

  /// ActivityFeatures as JSON, at the time you labelled it.
  TextColumn get features => text()();

  /// What the app had guessed, and how sure it was, for validation.
  TextColumn get guessed => text().nullable()();
  RealColumn get guessedConfidence => real().nullable()();
  IntColumn get labelledAtUtc => integer()();
}

/// One day, from waking to the next sleep: Load, energy, steps, zones, the
/// activities and what they were, the morning level and the forecast made
/// for the next morning. Stored as JSON so new measures need no migration;
/// [algorithmVersion] says which methods made it. [isFinal] once the next
/// night exists (the day is over).
@DataClassName('DailySummaryRow')
class DailySummaries extends Table {
  /// Local date of waking, 'YYYY-MM-DD'.
  TextColumn get day => text()();
  IntColumn get wakeUtc => integer()();
  TextColumn get payload => text()();
  TextColumn get algorithmVersion => text()();
  BoolColumn get isFinal => boolean()();
  IntColumn get computedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {day};
}

// ---- training (docs/areas/program-builder.md, session-logging.md) ----------

/// An exercise you added (the bundled library is read from the app's assets).
@DataClassName('CustomExerciseRow')
class CustomExercises extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// JSON: primary, secondary, equipment, pattern, qualities, notes, link.
  TextColumn get details => text()();
  IntColumn get createdAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A program: a goal, a start, a length, and its sessions.
@DataClassName('ProgramRow')
class Programs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get goal => text().withDefault(const Constant(''))();

  /// 'YYYY-MM-DD'.
  TextColumn get startDay => text()();

  /// Null = open-ended.
  IntColumn get weeks => integer().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();

  /// A fixed commitment (a class, a match): planned around, not built.
  BoolColumn get fixed => boolean().withDefault(const Constant(false))();
  IntColumn get createdAtUtc => integer()();

  /// The program's own rules and notes, shown with it.
  TextColumn get notes => text().withDefault(const Constant(''))();
}

/// A session template inside a program, with its schedule.
@DataClassName('PlannedSessionRow')
class PlannedSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get programId => integer()();
  TextColumn get name => text()();

  /// lift, bjj, run, swim, football, mobility, other.
  TextColumn get sport => text()();

  /// JSON: {kind: weekdays|perWeek|everyNDays, days: [1..7], times: n, n: n, at: 'HH:MM'}.
  TextColumn get schedule => text()();
  IntColumn get position => integer().withDefault(const Constant(0))();
}

/// A change to one planned session on one day, made from Today or the plan:
/// done later that day, skipped, or moved to another day. The program's own
/// schedule never changes; the latest change for a (session, day) wins.
@DataClassName('PlanChangeRow')
class PlanChanges extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get plannedId => integer()();

  /// 'YYYY-MM-DD': the day the session was due.
  TextColumn get day => text()();

  /// skip, later or move.
  TextColumn get action => text()();

  /// 'YYYY-MM-DD' for a move.
  TextColumn get toDay => text().nullable()();
  IntColumn get createdAtUtc => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {plannedId, day},
  ];
}

/// One thing to do in a planned session, with its target and optional
/// progression.
@DataClassName('PlannedItemRow')
class PlannedItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sessionId => integer()();
  IntColumn get position => integer()();

  /// An exercise id, or null for a free item (a drill, a class).
  TextColumn get exerciseId => text().nullable()();
  TextColumn get title => text()();

  /// JSON target: {kind: sets|time|distance|rounds|done, sets, reps, kg, rpe,
  /// seconds, meters, rounds, roundSeconds, restSeconds}.
  TextColumn get target => text()();

  /// JSON progression or null: {what: kg|reps|sets|seconds|meters, step,
  /// everySessions, onlyIfCompleted, deloadEvery, deloadPct}.
  TextColumn get progression => text().nullable()();

  /// JSON list of targets, one per program week (null = not that week), for
  /// plans written week by week; overrides [target] and [progression].
  TextColumn get byWeek => text().nullable()();

  /// A coaching tip shown while doing it.
  TextColumn get notes => text().withDefault(const Constant(''))();
}

/// A session you did: planned or not, live or logged afterwards. The strap
/// supplies heart rate and Load for its time window.
@DataClassName('TrainingSessionRow')
class TrainingSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get plannedId => integer().nullable()();
  TextColumn get sport => text()();
  TextColumn get title => text()();
  IntColumn get startUtc => integer()();
  IntColumn get endUtc => integer().nullable()();

  /// Session RPE 0–10 (Foster), asked at the end.
  RealColumn get rpe => real().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();

  /// Sport-specific JSON (rounds, route, laps, ...).
  TextColumn get extra => text().withDefault(const Constant('{}'))();
}

/// One logged set (or round, lap, timed effort).
@DataClassName('SetLogRow')
class SetLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sessionId => integer()();
  IntColumn get itemId => integer().nullable()();
  TextColumn get exerciseId => text().nullable()();
  TextColumn get title => text()();
  IntColumn get position => integer()();
  IntColumn get setIndex => integer()();
  IntColumn get reps => integer().nullable()();
  RealColumn get kg => real().nullable()();
  IntColumn get seconds => integer().nullable()();
  RealColumn get meters => real().nullable()();
  RealColumn get rpe => real().nullable()();
  BoolColumn get warmup => boolean().withDefault(const Constant(false))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get loggedAtUtc => integer().nullable()();
}

/// A planned route for a run, walk or ride: drawn on the map or imported
/// from GPX (docs/metrics/71-running.md).
@DataClassName('RouteRow')
class Routes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// run, walk, ride, or '' for any.
  TextColumn get sport => text().withDefault(const Constant(''))();

  /// JSON list of [lat, lon] pairs, in order.
  TextColumn get points => text()();

  /// Length along the points, metres.
  RealColumn get meters => real()();

  /// drawn or gpx.
  TextColumn get source => text().withDefault(const Constant('drawn'))();
  IntColumn get createdAtUtc => integer()();
}

/// One second of the strap's 100 Hz accelerometer, recorded only while an
/// activity is being captured (spec 44, step 0). Raw counts as int16
/// little-endian, planar: x[n], y[n], z[n]. Kept 90 days, for retraining.
@DataClassName('MotionSecondRow')
class MotionSeconds extends Table {
  TextColumn get deviceId => text()();

  /// The strap's own second (unix seconds).
  IntColumn get tsEpoch => integer()();

  /// Samples per axis in [samples] (100 on WHOOP 4.0).
  IntColumn get count => integer()();

  /// Raw counts per g (4096 on both generations).
  RealColumn get countsPerG => real()();
  BlobColumn get samples => blob()();

  @override
  Set<Column> get primaryKey => {deviceId, tsEpoch};
}

/// One stretch of motion capture: started when heart rate rose into an
/// activity, stopped when it settled (spec 44, step 0).
@DataClassName('MotionCaptureRow')
class MotionCaptures extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get deviceId => text()();
  IntColumn get startUtc => integer()();
  IntColumn get endUtc => integer().nullable()();

  /// Why it ended: settled, cap, disconnected, off.
  TextColumn get stopReason => text().nullable()();
  IntColumn get seconds => integer().withDefault(const Constant(0))();
}

/// The phone's speed while a stretch is open (docs/features/
/// activity-detection-fixes.md, change 1): one row per iOS location update at
/// the default distance filter, no coordinates. Kept 90 days.
@DataClassName('SpeedSampleRow')
class SpeedSamples extends Table {
  /// When iOS measured it (unix seconds).
  IntColumn get t => integer()();

  /// Metres per second; null when iOS reports a negative (unknown) speed.
  RealColumn get speedMps => real().nullable()();

  /// Horizontal accuracy of the fix, metres.
  RealColumn get accuracyM => real()();

  @override
  Set<Column> get primaryKey => {t};
}

/// Which minutes of each UTC hour have strap data, and which were worn
/// (docs/design/data-gaps-and-notifications.md, P3). Two 60-bit masks, bit i
/// for minute i; kept up to date as batches are saved. For coverage and gaps
/// without reading the seconds.
@DataClassName('StrapMinuteRow')
class StrapMinutes extends Table {
  /// UTC hour start, unix seconds.
  IntColumn get hour => integer()();
  IntColumn get recorded => integer()();
  IntColumn get worn => integer()();

  @override
  Set<Column> get primaryKey => {hour};

  @override
  bool get withoutRowId => true;
}

/// Spans with no worn data, with their cause (spec §2, P2), worked out
/// after each download from [StrapMinutes] and the times the phone heard
/// nothing. Shorter than 10 min is not stored.
@DataClassName('StrapGapRow')
class StrapGaps extends Table {
  IntColumn get startUtc => integer()();
  IntColumn get endUtc => integer()();
  TextColumn get cause => textEnum<GapCause>()();
  BoolColumn get confirmed => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {startUtc};
}

/// The strap's WRIST_ON and WRIST_OFF events (one row per event, strap time).
/// Neither strap stores seconds while off the wrist (P7, 2026-10-31), so
/// these are what tell an off-wrist stretch from a flat battery (P2).
@DataClassName('StrapWristRow')
class StrapWrist extends Table {
  IntColumn get ts => integer()();
  BoolColumn get isOn => boolean()();

  @override
  Set<Column> get primaryKey => {ts, isOn};
}

/// One weigh-in (add-sheet.md W1). The profile's weight is the latest entry.
@DataClassName('WeightRow')
class WeightEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get atUtc => integer()();
  RealColumn get kg => real()();

  /// Copied from the profile's one value when the log began: [atUtc] is when
  /// it was copied, not when it was weighed, so it is not a weigh-in.
  BoolColumn get carried => boolean().withDefault(const Constant(false))();
}

/// What a day note is about. A night is the one that ended on the morning of
/// the note's day, so "last night" and "today" share a day.
enum NoteFor { day, night }

/// Tags as a JSON list, sorted so the same tags always read the same.
class TagSetConverter extends TypeConverter<Set<String>, String> {
  const TagSetConverter();

  @override
  Set<String> fromSql(String fromDb) => (jsonDecode(fromDb) as List).cast<String>().toSet();

  @override
  String toSql(Set<String> value) => jsonEncode(value.toList()..sort());
}

/// Tags and a line of text on a day or a night (add-sheet.md N1). One note
/// each; editing it replaces it. Its own table, not `JournalAnswers`: those are
/// imported yes/no answers that the data-sources screen counts.
@DataClassName('DayNoteRow')
class DayNotes extends Table {
  /// Local calendar day, 'YYYY-MM-DD'.
  TextColumn get day => text()();
  TextColumn get forWhat => textEnum<NoteFor>()();
  TextColumn get tags => text().map(const TagSetConverter())();
  TextColumn get note => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {day, forWhat};
}
