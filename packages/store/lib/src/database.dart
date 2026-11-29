import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:model/model.dart';
import 'package:strap/strap.dart' show EventId, Packet, readEvent;

import 'day_file.dart';
import 'gaps.dart';
import 'strap_pack.dart';
import 'tables.dart';

part 'database.g.dart';

/// Counts of rows written by one import.
class ImportCounts {
  const ImportCounts({
    this.cycles = 0,
    this.sleeps = 0,
    this.workouts = 0,
    this.journal = 0,
  });

  final int cycles;
  final int sleeps;
  final int workouts;
  final int journal;

  int get total => cycles + sleeps + workouts + journal;
}

/// The local Training OS database.
///
/// The platform-specific connection (native file, browser storage, in-memory
/// for tests) is passed in, so this class runs unchanged on every platform.
@DriftDatabase(tables: [DailyCycles, Sleeps, Workouts, JournalAnswers, StrapSamples, RawStrapRecords, SleepNights, Places, Visits, ActivityLabels, DailySummaries, CustomExercises, Programs, PlannedSessions, PlannedItems, TrainingSessions, SetLogs, Routes, MotionSeconds, MotionCaptures, StrapDevices, StrapHours, RawHours, PlanChanges, SpeedSamples, StrapMinutes, StrapGaps, StrapWrist, WeightEntries, DayNotes])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 15;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(_rawByHourIndex);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // v2: strap data.
        await m.createTable(strapSamples);
        await m.createTable(rawStrapRecords);
      }
      if (from < 3) {
        // v3: analysed nights.
        await m.createTable(sleepNights);
      }
      if (from < 4) {
        // v4: places, visits and activity labels.
        await m.createTable(places);
        await m.createTable(visits);
        await m.createTable(activityLabels);
      }
      if (from < 5) {
        // v5: daily history.
        await m.createTable(dailySummaries);
      }
      if (from < 6) {
        // v6: skin temperature (WHOOP 5.0).
        await m.addColumn(strapSamples, strapSamples.skinTempC);
      }
      if (from < 7) {
        // v7: programs, sessions and logged sets.
        for (final TableInfo<Table, dynamic> t in [customExercises, programs, plannedSessions, plannedItems, trainingSessions, setLogs]) {
          await m.createTable(t);
        }
      }
      if (from < 8) {
        // v8: week-by-week targets, tips and program notes.
        await m.addColumn(programs, programs.notes);
        await m.addColumn(plannedItems, plannedItems.byWeek);
        await m.addColumn(plannedItems, plannedItems.notes);
      }
      if (from < 9) {
        // v9: planned routes.
        await m.createTable(routes);
      }
      if (from < 10) {
        // v10: motion capture (spec 44).
        await m.createTable(motionSeconds);
        await m.createTable(motionCaptures);
      }
      if (from < 11) {
        // v11: strap data packed by the hour. Existing seconds move over the
        // first time packStrapHours runs, not here, so opening stays quick.
        await m.createTable(strapDevices);
        await m.createTable(strapHours);
        await m.createTable(rawHours);
        await customStatement(_rawByHourIndex);
      }
      if (from < 12) {
        // v12: skipped, later and moved planned sessions (docs/tasks/R12).
        await m.createTable(planChanges);
      }
      if (from < 13) {
        // v13: phone speed during a stretch (activity-detection-fixes change 1).
        await m.createTable(speedSamples);
      }
      if (from < 14) {
        // v14: minutes with data and the gaps record (data-gaps-and-notifications
        // P2, P3). Filled from stored seconds by the app's store repair 3.
        await m.createTable(strapMinutes);
        await m.createTable(strapGaps);
        await m.createTable(strapWrist);
      }
      if (from < 15) {
        // v15: weight log and day notes (add-sheet W1, N1). The profile's one
        // weight lives outside the database: followWeightLog copies it in.
        await m.createTable(weightEntries);
        await m.createTable(dayNotes);
      }
    },
  );

  // ---- weight log -----------------------------------------------------------

  /// Saves a weigh-in; the same weight as last time is still one.
  Future<int> saveWeight(DateTime at, double kg, {bool carried = false}) =>
      into(weightEntries).insert(WeightEntriesCompanion.insert(atUtc: _secs(at), kg: kg, carried: Value(carried)));

  Future<void> deleteWeight(int id) => (delete(weightEntries)..where((t) => t.id.equals(id))).go();

  SimpleSelectStatement<$WeightEntriesTable, WeightRow> _newestWeight() => select(weightEntries)
    ..orderBy([(t) => OrderingTerm.desc(t.atUtc), (t) => OrderingTerm.desc(t.id)])
    ..limit(1);

  Future<WeightRow?> latestWeight() => _newestWeight().getSingleOrNull();
  Stream<WeightRow?> watchLatestWeight() => _newestWeight().watchSingleOrNull();

  /// Entries from [from] on, oldest first.
  Future<List<WeightRow>> weightsSince(DateTime from) => (select(weightEntries)
        ..where((t) => t.atUtc.isBiggerOrEqualValue(_secs(from)))
        ..orderBy([(t) => OrderingTerm.asc(t.atUtc), (t) => OrderingTerm.asc(t.id)]))
      .get();

  // ---- day notes -------------------------------------------------------------

  /// Replaces the note on [day] ('YYYY-MM-DD'). No tags and no text removes it.
  Future<void> saveDayNote(String day, NoteFor forWhat, Set<String> tags, String text) async {
    final line = text.trim();
    if (tags.isEmpty && line.isEmpty) {
      await (delete(dayNotes)..where((t) => t.day.equals(day) & t.forWhat.equalsValue(forWhat))).go();
      return;
    }
    await into(dayNotes).insertOnConflictUpdate(DayNotesCompanion.insert(day: day, forWhat: forWhat, tags: tags, note: Value(line)));
  }

  Future<DayNoteRow?> dayNote(String day, NoteFor forWhat) =>
      (select(dayNotes)..where((t) => t.day.equals(day) & t.forWhat.equalsValue(forWhat))).getSingleOrNull();

  /// Notes from day [from] to day [to], inclusive, oldest first.
  Stream<List<DayNoteRow>> watchDayNotes(String from, String to) => (select(dayNotes)
        ..where((t) => t.day.isBetweenValues(from, to))
        ..orderBy([(t) => OrderingTerm.asc(t.day), (t) => OrderingTerm.asc(t.forWhat)]))
      .watch();

  // ---- motion capture (spec 44) ---------------------------------------------

  /// Saves decoded motion seconds; a second already stored is kept (the strap
  /// sometimes sends one twice).
  Future<void> insertMotionSeconds(List<MotionSecondsCompanion> rows) async {
    if (rows.isEmpty) return;
    await batch((b) => b.insertAll(motionSeconds, rows, mode: InsertMode.insertOrIgnore));
  }

  /// Motion seconds from [from] to [to] (unix seconds, inclusive), oldest first.
  Future<List<MotionSecondRow>> motionBetween(String deviceId, int from, int to) => (select(motionSeconds)
        ..where((t) => t.deviceId.equals(deviceId) & t.tsEpoch.isBetweenValues(from, to))
        ..orderBy([(t) => OrderingTerm.asc(t.tsEpoch)]))
      .get();

  /// Any device's motion seconds between [from] and [to], oldest first.
  Future<List<MotionSecondRow>> motionAnyBetween(int from, int to) => (select(motionSeconds)
        ..where((t) => t.tsEpoch.isBetweenValues(from, to))
        ..orderBy([(t) => OrderingTerm.asc(t.tsEpoch)]))
      .get();

  Future<int> startMotionCapture(String deviceId, int startUtc) =>
      into(motionCaptures).insert(MotionCapturesCompanion.insert(deviceId: deviceId, startUtc: startUtc));

  Future<void> endMotionCapture(int id, {required int endUtc, required String reason, required int seconds}) =>
      (update(motionCaptures)..where((t) => t.id.equals(id))).write(MotionCapturesCompanion(
        endUtc: Value(endUtc),
        stopReason: Value(reason),
        seconds: Value(seconds),
      ));

  /// Captures, newest first.
  Stream<List<MotionCaptureRow>> watchMotionCaptures({int limit = 20}) => (select(motionCaptures)
        ..orderBy([(t) => OrderingTerm.desc(t.startUtc)])
        ..limit(limit))
      .watch();

  /// Closes captures left open (the app died mid-capture) at their last second.
  Future<void> closeOpenMotionCaptures() async {
    final open = await (select(motionCaptures)..where((t) => t.endUtc.isNull())).get();
    for (final c in open) {
      final last = await customSelect(
        'SELECT MAX(ts_epoch) AS m, COUNT(*) AS n FROM motion_seconds WHERE device_id = ? AND ts_epoch >= ?',
        variables: [Variable.withString(c.deviceId), Variable.withInt(c.startUtc)],
      ).getSingle();
      final end = last.read<int?>('m') ?? c.startUtc;
      await endMotionCapture(c.id, endUtc: end, reason: 'interrupted', seconds: last.read<int>('n'));
    }
  }

  /// Deletes raw motion older than [before] (unix seconds); captures stay.
  Future<int> pruneMotion(int before) => (delete(motionSeconds)..where((t) => t.tsEpoch.isSmallerThanValue(before))).go();

  // ---- speed (activity-detection-fixes change 1) --------------------------------

  /// Saves speed samples; a second already stored is kept.
  Future<void> insertSpeedSamples(List<SpeedSamplesCompanion> rows) async {
    if (rows.isEmpty) return;
    await batch((b) => b.insertAll(speedSamples, rows, mode: InsertMode.insertOrIgnore));
  }

  /// Speed samples from [from] to [to] (unix seconds, inclusive), oldest first.
  Future<List<SpeedSampleRow>> speedBetween(int from, int to) => (select(speedSamples)
        ..where((t) => t.t.isBetweenValues(from, to))
        ..orderBy([(t) => OrderingTerm.asc(t.t)]))
      .get();

  /// The newest stored sample's time, or null when there are none.
  Future<int?> lastSpeedAt() async {
    final m = speedSamples.t.max();
    return (await (selectOnly(speedSamples)..addColumns([m])).getSingle()).read(m);
  }

  Future<int> pruneSpeed(int before) => (delete(speedSamples)..where((t) => t.t.isSmallerThanValue(before))).go();

  // ---- routes ---------------------------------------------------------------

  /// Saved routes, newest first.
  Stream<List<RouteRow>> watchRoutes() =>
      (select(routes)..orderBy([(t) => OrderingTerm.desc(t.createdAtUtc), (t) => OrderingTerm.desc(t.id)])).watch();
  Future<List<RouteRow>> allRoutes() =>
      (select(routes)..orderBy([(t) => OrderingTerm.desc(t.createdAtUtc), (t) => OrderingTerm.desc(t.id)])).get();
  Future<RouteRow?> routeById(int id) => (select(routes)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// Saves a route of [points] (lat, lon pairs) [meters] long.
  Future<int> addRoute({
    required String name,
    required List<List<double>> points,
    required double meters,
    String sport = '',
    String source = 'drawn',
  }) =>
      into(routes).insert(RoutesCompanion.insert(
        name: name,
        sport: Value(sport),
        points: jsonEncode(points),
        meters: meters,
        source: Value(source),
        createdAtUtc: _nowUtc(),
      ));

  Future<void> renameRoute(int id, String name) =>
      (update(routes)..where((t) => t.id.equals(id))).write(RoutesCompanion(name: Value(name)));
  Future<void> updateRoutePoints(int id, List<List<double>> points, double meters) =>
      (update(routes)..where((t) => t.id.equals(id)))
          .write(RoutesCompanion(points: Value(jsonEncode(points)), meters: Value(meters)));
  Future<void> deleteRoute(int id) => (delete(routes)..where((t) => t.id.equals(id))).go();

  // ---- training -------------------------------------------------------------

  int _nowUtc() => DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;

  Stream<List<ProgramRow>> watchPrograms() =>
      (select(programs)..orderBy([(t) => OrderingTerm.asc(t.createdAtUtc)])).watch();
  Future<List<ProgramRow>> allPrograms() => select(programs).get();
  Future<ProgramRow?> programById(int id) => (select(programs)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> addProgram({required String name, String goal = '', required String startDay, int? weeks, bool fixed = false, String notes = ''}) =>
      into(programs).insert(ProgramsCompanion.insert(
        name: name, goal: Value(goal), startDay: startDay, weeks: Value(weeks), fixed: Value(fixed), createdAtUtc: _nowUtc(),
        notes: Value(notes),
      ));

  Future<void> updateProgram(ProgramsCompanion p) => (update(programs)..where((t) => t.id.equals(p.id.value))).write(p);

  /// Deletes a program with its sessions and items; logged sessions stay.
  Future<void> deleteProgram(int id) => transaction(() async {
        final ss = await sessionsOf(id);
        for (final s in ss) {
          await (delete(plannedItems)..where((t) => t.sessionId.equals(s.id))).go();
        }
        await (delete(plannedSessions)..where((t) => t.programId.equals(id))).go();
        await (delete(programs)..where((t) => t.id.equals(id))).go();
      });

  Future<List<PlannedSessionRow>> sessionsOf(int programId) => (select(plannedSessions)
        ..where((t) => t.programId.equals(programId))
        ..orderBy([(t) => OrderingTerm.asc(t.position)]))
      .get();
  Stream<List<PlannedSessionRow>> watchSessionsOf(int programId) => (select(plannedSessions)
        ..where((t) => t.programId.equals(programId))
        ..orderBy([(t) => OrderingTerm.asc(t.position)]))
      .watch();
  Stream<List<PlannedSessionRow>> watchAllPlannedSessions() => select(plannedSessions).watch();
  Future<List<PlannedSessionRow>> allPlannedSessions() => select(plannedSessions).get();

  /// Plan changes for due days from [fromDay] to [toDay] ('YYYY-MM-DD'), and
  /// moves landing in that span.
  Future<List<PlanChangeRow>> planChangesBetween(String fromDay, String toDay) => (select(planChanges)
        ..where((c) =>
            c.day.isBetweenValues(fromDay, toDay) | c.toDay.isBetweenValues(fromDay, toDay)))
      .get();

  /// Records a change; it replaces any earlier one for the same session and day.
  Future<void> upsertPlanChange(PlanChangesCompanion c) => into(planChanges).insert(
        c,
        onConflict: DoUpdate((_) => c, target: [planChanges.plannedId, planChanges.day]),
      );

  /// Undoes the change for [plannedId] on [day].
  Future<void> deletePlanChange(int plannedId, String day) =>
      (delete(planChanges)..where((c) => c.plannedId.equals(plannedId) & c.day.equals(day))).go();
  Future<PlannedSessionRow?> plannedById(int id) =>
      (select(plannedSessions)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> addPlannedSession(PlannedSessionsCompanion s) => into(plannedSessions).insert(s);
  Future<void> updatePlannedSession(PlannedSessionsCompanion s) =>
      (update(plannedSessions)..where((t) => t.id.equals(s.id.value))).write(s);
  Future<void> deletePlannedSession(int id) => transaction(() async {
        await (delete(plannedItems)..where((t) => t.sessionId.equals(id))).go();
        await (delete(plannedSessions)..where((t) => t.id.equals(id))).go();
      });

  Future<List<PlannedItemRow>> itemsOf(int sessionId) => (select(plannedItems)
        ..where((t) => t.sessionId.equals(sessionId))
        ..orderBy([(t) => OrderingTerm.asc(t.position)]))
      .get();
  Stream<List<PlannedItemRow>> watchItemsOf(int sessionId) => (select(plannedItems)
        ..where((t) => t.sessionId.equals(sessionId))
        ..orderBy([(t) => OrderingTerm.asc(t.position)]))
      .watch();
  Future<int> addPlannedItem(PlannedItemsCompanion i) => into(plannedItems).insert(i);
  Future<void> updatePlannedItem(PlannedItemsCompanion i) =>
      (update(plannedItems)..where((t) => t.id.equals(i.id.value))).write(i);
  Future<void> deletePlannedItem(int id) => (delete(plannedItems)..where((t) => t.id.equals(id))).go();

  Future<int> startTrainingSession(TrainingSessionsCompanion s) => into(trainingSessions).insert(s);
  Future<void> updateTrainingSession(TrainingSessionsCompanion s) =>
      (update(trainingSessions)..where((t) => t.id.equals(s.id.value))).write(s);
  Future<TrainingSessionRow?> trainingSessionById(int id) =>
      (select(trainingSessions)..where((t) => t.id.equals(id))).getSingleOrNull();
  Stream<List<TrainingSessionRow>> watchTrainingSessions() =>
      (select(trainingSessions)..orderBy([(t) => OrderingTerm.desc(t.startUtc)])).watch();
  Future<List<TrainingSessionRow>> allTrainingSessions() =>
      (select(trainingSessions)..orderBy([(t) => OrderingTerm.asc(t.startUtc)])).get();
  Future<void> deleteTrainingSession(int id) => transaction(() async {
        await (delete(setLogs)..where((t) => t.sessionId.equals(id))).go();
        await (delete(trainingSessions)..where((t) => t.id.equals(id))).go();
      });

  Future<List<SetLogRow>> setsOf(int sessionId) => (select(setLogs)
        ..where((t) => t.sessionId.equals(sessionId))
        ..orderBy([(t) => OrderingTerm.asc(t.position), (t) => OrderingTerm.asc(t.setIndex)]))
      .get();
  Stream<List<SetLogRow>> watchSetsOf(int sessionId) => (select(setLogs)
        ..where((t) => t.sessionId.equals(sessionId))
        ..orderBy([(t) => OrderingTerm.asc(t.position), (t) => OrderingTerm.asc(t.setIndex)]))
      .watch();
  Future<int> addSet(SetLogsCompanion s) => into(setLogs).insert(s);
  Future<void> updateSet(SetLogsCompanion s) => (update(setLogs)..where((t) => t.id.equals(s.id.value))).write(s);
  Future<void> deleteSet(int id) => (delete(setLogs)..where((t) => t.id.equals(id))).go();

  /// Every completed working set of an exercise, oldest first.
  Future<List<SetLogRow>> setsForExercise(String exerciseId) => (select(setLogs)
        ..where((t) => t.exerciseId.equals(exerciseId) & t.done.equals(true) & t.warmup.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.loggedAtUtc)]))
      .get();
  Future<List<SetLogRow>> allDoneSets() =>
      (select(setLogs)..where((t) => t.done.equals(true) & t.warmup.equals(false))).get();

  Future<List<CustomExerciseRow>> allCustomExercises() => select(customExercises).get();
  Future<void> saveCustomExercise(CustomExercisesCompanion e) => into(customExercises).insertOnConflictUpdate(e);

  // ---- daily history ----------------------------------------------------------

  Future<void> saveDay(DailySummariesCompanion row) => into(dailySummaries).insertOnConflictUpdate(row);

  Future<DailySummaryRow?> dayFor(String day) =>
      (select(dailySummaries)..where((t) => t.day.equals(day))).getSingleOrNull();

  /// Every stored day, oldest first.
  Future<List<DailySummaryRow>> allDays() =>
      (select(dailySummaries)..orderBy([(t) => OrderingTerm.asc(t.wakeUtc)])).get();

  Stream<List<DailySummaryRow>> watchDays() =>
      (select(dailySummaries)..orderBy([(t) => OrderingTerm.asc(t.wakeUtc)])).watch();

  /// The [limit] most recent nights that woke at or before [wakeUtc].
  Future<List<SleepNightRow>> nightsUpTo(int wakeUtc, {int limit = 60}) =>
      (select(sleepNights)
            ..where((t) => t.wake.isSmallerOrEqualValue(wakeUtc))
            ..orderBy([(t) => OrderingTerm.desc(t.dayStart)])
            ..limit(limit))
          .get();

  // ---- places and activity labels --------------------------------------------

  Future<List<PlaceRow>> allPlaces() => select(places).get();
  Stream<List<PlaceRow>> watchPlaces() => select(places).watch();

  Future<int> addPlace({required String name, required String kind, required double lat, required double lon}) =>
      into(places).insert(PlacesCompanion.insert(
        name: name, kind: kind, lat: lat, lon: lon,
        createdAtUtc: DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000,
      ));

  Future<void> updatePlace(int id, {required String name, required String kind}) =>
      (update(places)..where((t) => t.id.equals(id))).write(PlacesCompanion(name: Value(name), kind: Value(kind)));

  Future<void> deletePlace(int id) => (delete(places)..where((t) => t.id.equals(id))).go();

  /// Saves visits from the phone; a departure completes an earlier arrival.
  Future<void> saveVisits(List<VisitsCompanion> rows) => transaction(() async {
        for (final r in rows) {
          final a = r.arriveUtc.value;
          if (a != null) {
            final n = await (update(visits)
                  ..where((t) => t.arriveUtc.equals(a) & t.lat.equals(r.lat.value) & t.lon.equals(r.lon.value)))
                .write(VisitsCompanion(departUtc: r.departUtc));
            if (n > 0) continue;
          }
          await into(visits).insert(r, mode: InsertMode.insertOrIgnore);
        }
      });

  /// Visits that overlap [fromUtc, toUtc).
  Future<List<VisitRow>> visitsBetween(int fromUtc, int toUtc) =>
      (select(visits)
            ..where((t) =>
                (t.arriveUtc.isNull() | t.arriveUtc.isSmallerThanValue(toUtc)) &
                (t.departUtc.isNull() | t.departUtc.isBiggerOrEqualValue(fromUtc)))
            ..orderBy([(t) => OrderingTerm.asc(t.arriveUtc)]))
          .get();

  Future<List<VisitRow>> allVisits() => select(visits).get();

  Future<int?> lastVisitArrival() async {
    final r = await customSelect('SELECT MAX(COALESCE(depart_utc, arrive_utc)) AS t FROM visits', readsFrom: {visits})
        .getSingle();
    return r.readNullable<int>('t');
  }

  Future<List<ActivityLabelRow>> allActivityLabels() =>
      (select(activityLabels)..orderBy([(t) => OrderingTerm.asc(t.startUtc)])).get();

  Stream<List<ActivityLabelRow>> watchActivityLabels() => select(activityLabels).watch();

  /// Labels an activity, replacing any label that overlaps it.
  Future<void> labelActivity(ActivityLabelsCompanion row) => transaction(() async {
        final s = row.startUtc.value, e = row.endUtc.value;
        await (delete(activityLabels)
              ..where((t) => t.startUtc.isSmallerThanValue(e) & t.endUtc.isBiggerThanValue(s)))
            .go();
        await into(activityLabels).insert(row);
      });

  // ---- strap data -----------------------------------------------------------

  /// Saves one batch from the strap in a single transaction. Called BEFORE the
  /// strap is told the batch was received (it then deletes it from its
  /// memory), so a crash can never lose data the strap already dropped.
  Future<void> saveStrapBatch(List<StrapSample> samples, List<RawStrapRecord> raws) async {
    await transaction(() async {
      await batch((b) {
        b.insertAll(strapSamples, samples.map(_sampleRow), mode: InsertMode.insertOrReplace);
        b.insertAll(rawStrapRecords, raws.map(_rawRow), mode: InsertMode.insertOrIgnore);
        b.insertAll(strapWrist, [
          for (final r in raws) ?_wristOf(r.packetType, r.bytes, r.receivedAt.millisecondsSinceEpoch ~/ 1000),
        ], mode: InsertMode.insertOrIgnore);
      });
      if (samples.isNotEmpty) {
        var lo = samples.first.tsEpoch, hi = lo;
        for (final x in samples) {
          if (x.tsEpoch < lo) lo = x.tsEpoch;
          if (x.tsEpoch > hi) hi = x.tsEpoch;
        }
        await _updateMinutes(lo, hi + 1);
      }
    });
    _strapSaved.add(null);
  }

  // ---- coverage and gaps (data-gaps-and-notifications P2, P3) ---------------

  /// Works out [StrapMinutes] again for the UTC hours touching [fromEpoch,
  /// toEpoch) from the stored seconds, and picks up wrist events from the
  /// raw packets still on the phone there. Returns how many hours had data.
  Future<int> updateStrapMinutes(int fromEpoch, int toEpoch) => transaction(() async {
        final devices = await _devices();
        final packed = await (select(rawHours)
              ..where((t) => t.hour.isBiggerOrEqualValue(fromEpoch - fromEpoch % 3600) & t.hour.isSmallerThanValue(toEpoch)))
            .get();
        final events = <StrapWristCompanion>[];
        for (final h in packed) {
          for (final r in unpackRaw(h.packets, deviceId: devices[h.device]!, hourStart: h.hour)) {
            if (_wristOf(r.packetType, r.bytes, r.receivedAtUtc) case final w?) events.add(w);
          }
        }
        final fresh = await (select(rawStrapRecords)..where((t) => t.packetType.equals(Packet.event))).get();
        for (final r in fresh) {
          if (_wristOf(r.packetType, r.bytes, r.receivedAtUtc) case final w?) events.add(w);
        }
        await batch((b) => b.insertAll(strapWrist, events, mode: InsertMode.insertOrIgnore));
        return _updateMinutes(fromEpoch, toEpoch);
      });

  /// A WRIST_ON/OFF event packet as a row; null for anything else, and for
  /// one dated ahead of its arrival (a wrong strap clock after running flat).
  static StrapWristCompanion? _wristOf(int type, List<int> bytes, int receivedAt) {
    if (type != Packet.event) return null;
    final e = readEvent(Uint8List.fromList(bytes));
    if (e == null || (e.id != EventId.wristOn && e.id != EventId.wristOff)) return null;
    if (e.unix <= 0 || e.unix > receivedAt + 120) return null;
    return StrapWristCompanion.insert(ts: e.unix, isOn: e.id == EventId.wristOn);
  }

  /// A wrist change the phone saw live (outside a download).
  Future<void> saveWristEvent(int ts, {required bool on}) =>
      into(strapWrist).insert(StrapWristCompanion.insert(ts: ts, isOn: on), mode: InsertMode.insertOrIgnore);

  Future<int> _updateMinutes(int fromEpoch, int toEpoch) async {
    var n = 0;
    for (var h = fromEpoch - fromEpoch % 3600; h < toEpoch; h += 3600) {
      final rows = await _samplesBetween(h, h + 3600, null);
      final m = minuteMasksOf([for (final r in rows) (r.tsEpoch, r.hr != null)])[h];
      if (m == null) {
        await (delete(strapMinutes)..where((t) => t.hour.equals(h))).go();
        continue;
      }
      n++;
      await into(strapMinutes).insertOnConflictUpdate(StrapMinutesCompanion.insert(hour: h, recorded: m.recorded, worn: m.worn));
    }
    return n;
  }

  Future<Map<int, MinuteMasks>> _minutesBetween(int fromEpoch, int toEpoch) async {
    final rows = await (select(strapMinutes)
          ..where((t) => t.hour.isBiggerOrEqualValue(fromEpoch - fromEpoch % 3600) & t.hour.isSmallerThanValue(toEpoch)))
        .get();
    return {for (final r in rows) r.hour: MinuteMasks(r.recorded, r.worn)};
  }

  /// The first and the last minute with strap data at or after [sinceEpoch]
  /// (unix seconds; the last one's end), or null when there is none.
  Future<({int first, int end})?> recordedSpan({int sinceEpoch = 0}) async {
    Future<StrapMinuteRow?> one(OrderingMode o) => (select(strapMinutes)
          ..where((t) => t.hour.isBiggerOrEqualValue(sinceEpoch - sinceEpoch % 3600))
          ..orderBy([(t) => OrderingTerm(expression: t.hour, mode: o)])
          ..limit(1))
        .getSingleOrNull();
    final a = await one(OrderingMode.asc), b = await one(OrderingMode.desc);
    if (a == null || b == null) return null;
    var lo = 0;
    while ((a.recorded >> lo) & 1 == 0) {
      lo++;
    }
    var hi = 59;
    while ((b.recorded >> hi) & 1 == 0) {
      hi--;
    }
    final first = a.hour + lo * 60;
    return (first: first < sinceEpoch ? sinceEpoch - sinceEpoch % 60 : first, end: b.hour + hi * 60 + 60);
  }

  /// Hour start (local) → minutes with worn data, 0–60, for the hours from
  /// [from] to [to]. A missing key means no data at all in that hour.
  Future<Map<DateTime, int>> coverageByHour(DateTime from, DateTime to) async {
    final f = from.toLocal(), t0 = DateTime(f.year, f.month, f.day, f.hour);
    final end = to.millisecondsSinceEpoch ~/ 1000;
    final masks = await _minutesBetween(t0.millisecondsSinceEpoch ~/ 1000, end);
    final out = <DateTime, int>{};
    if (masks.isEmpty) return out;
    // Local hours need not line up with UTC ones (UTC+5:30), so minute by minute.
    for (var h = t0; h.millisecondsSinceEpoch ~/ 1000 < end; h = DateTime(h.year, h.month, h.day, h.hour + 1)) {
      final s = h.millisecondsSinceEpoch ~/ 1000;
      final next = DateTime(h.year, h.month, h.day, h.hour + 1).millisecondsSinceEpoch ~/ 1000;
      var any = false, worn = 0;
      for (var m = s; m < next; m += 60) {
        final u = m - m % 3600, mm = masks[u];
        if (mm == null) continue;
        final i = (m - u) ~/ 60;
        if (mm.has(i)) any = true;
        if (mm.wornAt(i)) worn++;
      }
      if (any) out[h] = worn;
    }
    return out;
  }

  /// Stored gaps that overlap [from, to), oldest first.
  Future<List<StrapGap>> gapsBetween(DateTime from, DateTime to) async {
    final f = from.millisecondsSinceEpoch ~/ 1000, t = to.millisecondsSinceEpoch ~/ 1000;
    final rows = await (select(strapGaps)
          ..where((g) => g.endUtc.isBiggerThanValue(f) & g.startUtc.isSmallerThanValue(t))
          ..orderBy([(g) => OrderingTerm.asc(g.startUtc)]))
        .get();
    return [for (final r in rows) _gapOf(r)];
  }

  static StrapGap _gapOf(StrapGapRow r) => StrapGap(
        start: DateTime.fromMillisecondsSinceEpoch(r.startUtc * 1000),
        end: DateTime.fromMillisecondsSinceEpoch(r.endUtc * 1000),
        cause: r.cause,
        confirmed: r.confirmed,
      );

  /// Works out the gaps in [fromEpoch, toEpoch) again and replaces the stored
  /// ones there (spec §2.2). The window is widened to take in a stored gap it
  /// cuts, so a gap is never split by where the last run stopped. [toEpoch]
  /// should be the end of the downloaded data: past it, nothing is known yet.
  /// Returns the gaps now stored in the window.
  Future<List<StrapGap>> updateGaps(int fromEpoch, int toEpoch, {List<AwayWindow> away = const []}) =>
      transaction(() async {
        var from = fromEpoch - fromEpoch % 60;
        final cut = await (select(strapGaps)
              ..where((g) => g.startUtc.isSmallerThanValue(from) & g.endUtc.isBiggerOrEqualValue(from)))
            .get();
        for (final g in cut) {
          if (g.startUtc < from) from = g.startUtc;
        }
        if (toEpoch <= from) return const <StrapGap>[];
        final masks = await _minutesBetween(from, toEpoch);
        final wrist = await (select(strapWrist)
              ..where((t) => t.ts.isBiggerOrEqualValue(from - 2 * 86400) & t.ts.isSmallerThanValue(toEpoch))
              ..orderBy([(t) => OrderingTerm.asc(t.ts)]))
            .get();
        final gaps = gapsOf(
          from: from,
          to: toEpoch,
          masks: (h) => masks[h],
          away: away,
          offWrist: offWristSpans([for (final w in wrist) (w.ts, w.isOn)], masks: (h) => masks[h], to: toEpoch, away: away),
        );
        await (delete(strapGaps)..where((g) => g.startUtc.isBiggerOrEqualValue(from) & g.startUtc.isSmallerThanValue(toEpoch))).go();
        await batch((b) => b.insertAll(strapGaps, [
              for (final g in gaps)
                StrapGapsCompanion.insert(
                  startUtc: Value(g.start.millisecondsSinceEpoch ~/ 1000),
                  endUtc: g.end.millisecondsSinceEpoch ~/ 1000,
                  cause: g.cause,
                  confirmed: Value(g.confirmed),
                ),
            ], mode: InsertMode.insertOrReplace));
        return gaps;
      });

  final _strapSaved = StreamController<void>.broadcast();

  /// Fires after each saved strap batch. Cheaper to listen to than
  /// [watchStrapCoverage], which counts every stored second on each batch.
  Stream<void> get strapSaved => _strapSaved.stream;

  /// Samples in [fromEpoch, toEpoch), oldest first: packed hours plus the
  /// newest seconds not packed yet (those win if a second is in both).
  /// One transaction, so a pack running meanwhile can't hide seconds.
  Future<List<StrapSampleRow>> strapSamplesBetween(int fromEpoch, int toEpoch, {String? deviceId}) =>
      transaction(() => _samplesBetween(fromEpoch, toEpoch, deviceId));

  Future<List<StrapSampleRow>> _samplesBetween(int fromEpoch, int toEpoch, String? deviceId) async {
    final devices = await _devices();
    final wanted = deviceId == null ? null : devices.entries.where((e) => e.value == deviceId).map((e) => e.key).toList();
    final byKey = <String, StrapSampleRow>{};
    if (wanted == null || wanted.isNotEmpty) {
      final chunks = await (select(strapHours)
            ..where((t) => t.hour.isBiggerOrEqualValue(fromEpoch - fromEpoch % 3600) & t.hour.isSmallerThanValue(toEpoch))
            ..where((t) => wanted == null ? const Constant(true) : t.device.isIn(wanted)))
          .get();
      for (final c in chunks) {
        for (final r in unpackHour(c.format, c.seconds, deviceId: devices[c.device]!, hourStart: c.hour)) {
          if (r.tsEpoch >= fromEpoch && r.tsEpoch < toEpoch) byKey['${r.deviceId}:${r.tsEpoch}'] = r;
        }
      }
    }
    final fresh = await (select(strapSamples)
          ..where((t) => t.tsEpoch.isBiggerOrEqualValue(fromEpoch) & t.tsEpoch.isSmallerThanValue(toEpoch))
          ..where((t) => deviceId == null ? const Constant(true) : t.deviceId.equals(deviceId)))
        .get();
    for (final r in fresh) {
      byKey['${r.deviceId}:${r.tsEpoch}'] = r;
    }
    return byKey.values.toList()..sort((a, b) => a.tsEpoch.compareTo(b.tsEpoch));
  }

  // Lets packStrapHours find an hour's raw packets without reading them all.
  static const _rawByHourIndex = 'CREATE INDEX IF NOT EXISTS raw_strap_records_hour '
      'ON raw_strap_records (device_id, COALESCE(ts_epoch, received_at_utc))';

  Map<int, String>? _deviceCache;

  Future<Map<int, String>> _devices() async =>
      _deviceCache ??= {for (final d in await select(strapDevices).get()) d.id: d.uuid};

  Future<int> _deviceId(String uuid) async {
    final known = (await _devices()).entries.where((e) => e.value == uuid);
    if (known.isNotEmpty) return known.first.key;
    final id = await into(strapDevices).insert(StrapDevicesCompanion.insert(uuid: uuid));
    _deviceCache![id] = uuid;
    return id;
  }

  /// Moves finished hours (those starting before the hour that holds
  /// [before], default 15 min ago) out of the per-second tables into packed
  /// hour chunks. Seconds that arrive late for an hour already packed are
  /// merged in. Returns how many hours were packed.
  Future<int> packStrapHours({int? before}) async {
    final b = before ?? DateTime.now().millisecondsSinceEpoch ~/ 1000 - 900;
    final cut = b - b % 3600;
    final hours = await customSelect(
      'SELECT device_id AS d, ts_epoch / 3600 * 3600 AS h FROM strap_samples WHERE ts_epoch < ?1 '
      'UNION SELECT device_id, COALESCE(ts_epoch, received_at_utc) / 3600 * 3600 FROM raw_strap_records '
      'WHERE COALESCE(ts_epoch, received_at_utc) < ?1',
      variables: [Variable.withInt(cut)],
      readsFrom: {strapSamples, rawStrapRecords},
    ).get();
    for (final row in hours) {
      await transaction(() => _packHour(row.read<String>('d'), row.read<int>('h')));
      await Future<void>.delayed(Duration.zero); // let the app breathe between hours
    }
    return hours.length;
  }

  Future<void> _packHour(String uuid, int hour) async {
    final id = await _deviceId(uuid);
    final end = hour + 3600;

    final fresh = await (select(strapSamples)
          ..where((t) => t.deviceId.equals(uuid) & t.tsEpoch.isBiggerOrEqualValue(hour) & t.tsEpoch.isSmallerThanValue(end)))
        .get();
    if (fresh.isNotEmpty) {
      final old = await (select(strapHours)..where((t) => t.device.equals(id) & t.hour.equals(hour))).getSingleOrNull();
      final byTs = <int, StrapSampleRow>{
        if (old != null)
          for (final r in unpackHour(old.format, old.seconds, deviceId: uuid, hourStart: hour)) r.tsEpoch: r,
        for (final r in fresh) r.tsEpoch: r, // newer copy wins, as insertOrReplace did
      };
      final rows = byTs.values.toList()..sort((a, b) => a.tsEpoch.compareTo(b.tsEpoch));
      await into(strapHours).insertOnConflictUpdate(StrapHoursCompanion.insert(
        device: id,
        hour: hour,
        format: kSecondsFormat,
        count: rows.length,
        firstTs: rows.first.tsEpoch,
        lastTs: rows.last.tsEpoch,
        seconds: packSeconds(rows, hourStart: hour),
      ));
      await (delete(strapSamples)
            ..where((t) => t.deviceId.equals(uuid) & t.tsEpoch.isBiggerOrEqualValue(hour) & t.tsEpoch.isSmallerThanValue(end)))
          .go();
    }

    Expression<bool> inHour(RawStrapRecords t) {
      final at = coalesce([t.tsEpoch, t.receivedAtUtc]);
      return t.deviceId.equals(uuid) & at.isBiggerOrEqualValue(hour) & at.isSmallerThanValue(end);
    }

    final raw = await (select(rawStrapRecords)..where(inHour)).get();
    if (raw.isNotEmpty) {
      final old = await (select(rawHours)..where((t) => t.device.equals(id) & t.hour.equals(hour))).getSingleOrNull();
      final byKey = <String, RawStrapRow>{
        for (final r in raw) r.key: r,
        if (old != null)
          for (final r in unpackRaw(old.packets, deviceId: uuid, hourStart: hour)) r.key: r, // first copy kept, as insertOrIgnore did
      };
      await into(rawHours).insertOnConflictUpdate(RawHoursCompanion.insert(
        device: id,
        hour: hour,
        format: kRawFormat,
        count: byKey.length,
        packets: packRaw(byKey.values.toList(), hourStart: hour),
      ));
      await (delete(rawStrapRecords)..where(inHour)).go();
    }
  }

  /// Every packed hour (seconds or raw), by strap, oldest first.
  Future<List<({String device, int hour})>> packedHours() async {
    final devices = await _devices();
    final rows = await customSelect(
      'SELECT device AS d, hour AS h FROM strap_hours UNION SELECT device, hour FROM raw_hours ORDER BY 2',
      readsFrom: {strapHours, rawHours},
    ).get();
    return [for (final r in rows) (device: devices[r.read<int>('d')]!, hour: r.read<int>('h'))];
  }

  /// The packed hours of one strap that start in [from, to), seconds first,
  /// exactly as stored, for a day file.
  Future<List<DayPart>> dayParts(String device, int from, int to) async {
    final id = await _deviceId(device);
    final secs = await (select(strapHours)
          ..where((t) => t.device.equals(id) & t.hour.isBiggerOrEqualValue(from) & t.hour.isSmallerThanValue(to))
          ..orderBy([(t) => OrderingTerm.asc(t.hour)]))
        .get();
    final raw = await (select(rawHours)
          ..where((t) => t.device.equals(id) & t.hour.isBiggerOrEqualValue(from) & t.hour.isSmallerThanValue(to))
          ..orderBy([(t) => OrderingTerm.asc(t.hour)]))
        .get();
    final motion = await (select(motionSeconds)
          ..where((t) => t.deviceId.equals(device) & t.tsEpoch.isBiggerOrEqualValue(from) & t.tsEpoch.isSmallerThanValue(to)))
        .get();
    final motionByHour = <int, List<MotionSecondRow>>{};
    for (final m in motion) {
      motionByHour.putIfAbsent(m.tsEpoch - m.tsEpoch % 3600, () => []).add(m);
    }
    return [
      for (final h in secs) DayPart(kind: 'seconds', hour: h.hour, format: h.format, count: h.count, bytes: h.seconds),
      for (final h in raw) DayPart(kind: 'raw', hour: h.hour, format: h.format, count: h.count, bytes: h.packets),
      for (final h in (motionByHour.keys.toList()..sort()))
        DayPart(kind: 'motion', hour: h, format: kMotionFormat, count: motionByHour[h]!.length, bytes: packMotion(motionByHour[h]!, hourStart: h)),
    ];
  }

  /// Hours older than this keep heart rate and beat gaps every second, but
  /// motion and skin temperature only per minute (strap_pack.dart, format 2).
  /// Their full detail is in the Mac's day files.
  static const thinAfterDays = 90;

  /// Thins up to [limit] full-detail hours that start before [before].
  /// Returns how many were thinned.
  Future<int> thinStrapHours({required int before, int limit = 48}) async {
    final old = await (select(strapHours)
          ..where((t) => t.format.equals(kSecondsFormat) & t.hour.isSmallerThanValue(before))
          ..orderBy([(t) => OrderingTerm.asc(t.hour)])
          ..limit(limit))
        .get();
    final devices = await _devices();
    for (final h in old) {
      final rows = unpackSeconds(h.seconds, deviceId: devices[h.device]!, hourStart: h.hour);
      await (update(strapHours)..where((t) => t.device.equals(h.device) & t.hour.equals(h.hour)))
          .write(StrapHoursCompanion(format: const Value(kThinFormat), seconds: Value(packThin(rows, hourStart: h.hour))));
      await Future<void>.delayed(Duration.zero);
    }
    return old.length;
  }

  /// Keeps motion capture seconds (100 Hz, spec 44) to the last [keepDays]
  /// days and at most [maxBytes]; older ones are in the Mac's day files.
  /// Returns how many seconds were dropped.
  Future<int> trimMotion({required int now, int keepDays = 14, int maxBytes = 50 * 1000 * 1000}) async {
    var dropped = await (delete(motionSeconds)..where((t) => t.tsEpoch.isSmallerThanValue(now - keepDays * 86400))).go();
    while (true) {
      final r = await customSelect('SELECT COALESCE(SUM(LENGTH(samples)), 0) AS b, MIN(ts_epoch) AS a FROM motion_seconds',
          readsFrom: {motionSeconds}).getSingle();
      final oldest = r.readNullable<int>('a');
      if (r.read<int>('b') <= maxBytes || oldest == null) return dropped;
      // Oldest day first.
      dropped += await (delete(motionSeconds)..where((t) => t.tsEpoch.isSmallerThanValue(oldest + 86400))).go();
    }
  }

  /// What the database holds, in bytes: the file, and its strap parts
  /// (tables with their indexes). Exact where SQLite has dbstat; otherwise
  /// the stored bytes plus a typical per-row overhead.
  Future<({int file, int seconds, int raw, int motion, int fresh})> storageUse() async {
    Future<int> one(String sql) async => (await customSelect(sql).getSingle()).data.values.first as int? ?? 0;
    try {
      final pages = {
        for (final r in await customSelect('SELECT name, SUM(pgsize) AS b FROM dbstat GROUP BY name').get())
          r.read<String>('name'): r.read<int>('b'),
      };
      int sum(bool Function(String) match) => pages.entries.where((e) => match(e.key)).fold(0, (a, e) => a + e.value);
      return (
        file: await one('SELECT page_count * page_size FROM pragma_page_count(), pragma_page_size()'),
        seconds: sum((n) => n == 'strap_hours' || n == 'strap_devices'),
        raw: sum((n) => n.contains('raw_hours') || n.contains('raw_strap_records')),
        motion: sum((n) => n.contains('motion_seconds')),
        fresh: sum((n) => n.contains('strap_samples')),
      );
    } catch (_) {
      // No dbstat in this SQLite build.
    }
    return (
      file: await one('SELECT page_count * page_size FROM pragma_page_count(), pragma_page_size()'),
      seconds: await one('SELECT SUM(LENGTH(seconds)) FROM strap_hours'),
      raw: await one('SELECT SUM(LENGTH(packets)) FROM raw_hours') + await one('SELECT COUNT(*) * 225 FROM raw_strap_records'),
      motion: await one('SELECT SUM(LENGTH(samples) + 60) FROM motion_seconds'),
      fresh: await one('SELECT COUNT(*) * 145 FROM strap_samples'),
    );
  }

  /// Drops one strap's raw packets for hours starting in [from, to), once a
  /// day file holds them.
  Future<void> dropRawHours(String device, int from, int to) async {
    final id = await _deviceId(device);
    await (delete(rawHours)
          ..where((t) => t.device.equals(id) & t.hour.isBiggerOrEqualValue(from) & t.hour.isSmallerThanValue(to)))
        .go();
  }

  /// Gives freed pages back to the phone. The first time, this switches the
  /// file to incremental vacuum, which needs one full VACUUM (seconds, once).
  Future<void> reclaimSpace() async {
    final mode = await customSelect('PRAGMA auto_vacuum').getSingle();
    if (mode.data.values.first != 2) {
      await customStatement('PRAGMA auto_vacuum = INCREMENTAL');
      await customStatement('VACUUM');
    } else {
      await customStatement('PRAGMA incremental_vacuum');
    }
  }

  Future<void> saveNight(SleepNightsCompanion night) =>
      into(sleepNights).insertOnConflictUpdate(night);

  Future<SleepNightRow?> nightFor(int dayStart) =>
      (select(sleepNights)..where((t) => t.dayStart.equals(dayStart))).getSingleOrNull();

  /// Analysed nights, oldest first.
  Future<List<SleepNightRow>> nightsSince(int fromDayStart) =>
      (select(sleepNights)
            ..where((t) => t.dayStart.isBiggerOrEqualValue(fromDayStart))
            ..orderBy([(t) => OrderingTerm.asc(t.dayStart)]))
          .get();

  Stream<List<SleepNightRow>> watchRecentNights({int limit = 30}) =>
      (select(sleepNights)
            ..orderBy([(t) => OrderingTerm.desc(t.dayStart)])
            ..limit(limit))
          .watch();

  /// How much strap data is stored: count and time span.
  Stream<({int count, int? first, int? last})> watchStrapCoverage() =>
      customSelect(
            'SELECT (SELECT COALESCE(SUM(count), 0) FROM strap_hours) + (SELECT COUNT(*) FROM strap_samples) AS n, '
            'MIN(COALESCE(h.a, s.a), COALESCE(s.a, h.a)) AS a, MAX(COALESCE(h.b, s.b), COALESCE(s.b, h.b)) AS b '
            'FROM (SELECT MIN(first_ts) AS a, MAX(last_ts) AS b FROM strap_hours) h, '
            '(SELECT MIN(ts_epoch) AS a, MAX(ts_epoch) AS b FROM strap_samples) s',
            readsFrom: {strapSamples, strapHours},
          )
          .watchSingle()
          .map((r) => (count: r.read<int>('n'), first: r.readNullable<int>('a'), last: r.readNullable<int>('b')));

  static StrapSamplesCompanion _sampleRow(StrapSample s) => StrapSamplesCompanion.insert(
    deviceId: s.deviceId,
    tsEpoch: s.tsEpoch,
    hr: Value(s.hr),
    rrMs: Value(s.rrMs.join(',')),
    accelX: Value(s.accelX),
    accelY: Value(s.accelY),
    accelZ: Value(s.accelZ),
    ppgGreen: Value(s.ppgGreen),
    opticalRaw: Value(s.opticalRaw),
    ambientRaw: Value(s.ambientRaw),
    skinTempC: Value(s.skinTempC),
    layoutVersion: s.layoutVersion,
  );

  static RawStrapRecordsCompanion _rawRow(RawStrapRecord r) => RawStrapRecordsCompanion.insert(
    deviceId: r.deviceId,
    key: r.key,
    packetType: r.packetType,
    receivedAtUtc: r.receivedAt.toUtc().millisecondsSinceEpoch ~/ 1000,
    tsEpoch: Value(r.tsEpoch),
    decoded: r.decoded,
    bytes: Uint8List.fromList(r.bytes),
  );

  // ---- writes -------------------------------------------------------------

  /// Saves records, replacing any earlier copy from the same source, so
  /// importing the same export twice changes nothing.
  Future<ImportCounts> saveAll({
    List<DailyCycle> cycles = const [],
    List<SleepRecord> sleeps = const [],
    List<WorkoutRecord> workouts = const [],
    List<JournalAnswer> journal = const [],
  }) async {
    await batch((b) {
      // Replace on the (source, time) unique keys, not only the row id.
      const mode = InsertMode.insertOrReplace;
      b.insertAll(dailyCycles, cycles.map(_cycleRow), mode: mode);
      b.insertAll(this.sleeps, sleeps.map(_sleepRow), mode: mode);
      b.insertAll(this.workouts, workouts.map(_workoutRow), mode: mode);
      b.insertAll(journalAnswers, journal.map(_journalRow), mode: mode);
    });
    return ImportCounts(
      cycles: cycles.length,
      sleeps: sleeps.length,
      workouts: workouts.length,
      journal: journal.length,
    );
  }

  // ---- reads --------------------------------------------------------------

  /// Daily cycles, newest first.
  Stream<List<CycleRow>> watchCycles({int limit = 30}) =>
      (select(dailyCycles)
            ..orderBy([(t) => OrderingTerm.desc(t.startUtc)])
            ..limit(limit))
          .watch();

  /// Daily cycles on or after [fromDay] ('YYYY-MM-DD'), oldest first.
  Stream<List<CycleRow>> watchCyclesSince(String fromDay) =>
      (select(dailyCycles)
            ..where((t) => t.day.isBiggerOrEqualValue(fromDay))
            ..orderBy([(t) => OrderingTerm.asc(t.startUtc)]))
          .watch();

  /// Main sleeps (not naps), newest first.
  Stream<List<SleepRow>> watchMainSleeps({int limit = 30}) =>
      (select(sleeps)
            ..where((t) => t.isNap.equals(false))
            ..orderBy([(t) => OrderingTerm.desc(t.onsetUtc)])
            ..limit(limit))
          .watch();

  /// Workouts, newest first.
  Stream<List<WorkoutRow>> watchWorkouts({int limit = 50}) =>
      (select(workouts)
            ..orderBy([(t) => OrderingTerm.desc(t.startUtc)])
            ..limit(limit))
          .watch();

  /// Row counts per table, for the data-sources screen.
  Stream<ImportCounts> watchCounts() =>
      customSelect(
            'SELECT (SELECT COUNT(*) FROM daily_cycles) AS c, '
            '(SELECT COUNT(*) FROM sleeps) AS s, '
            '(SELECT COUNT(*) FROM workouts) AS w, '
            '(SELECT COUNT(*) FROM journal_answers) AS j',
            readsFrom: {dailyCycles, sleeps, workouts, journalAnswers},
          )
          .watchSingle()
          .map(
            (r) => ImportCounts(
              cycles: r.read<int>('c'),
              sleeps: r.read<int>('s'),
              workouts: r.read<int>('w'),
              journal: r.read<int>('j'),
            ),
          );

  // ---- mapping ------------------------------------------------------------

  static int _secs(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;
  static int _min(Duration d) => d.inMinutes;

  DailyCyclesCompanion _cycleRow(DailyCycle c) => DailyCyclesCompanion.insert(
    source: c.source.name,
    day: dayKey(c.day),
    startUtc: _secs(c.start.utc),
    offsetMin: _min(c.start.offset),
    endUtc: Value(c.end == null ? null : _secs(c.end!.utc)),
    recoveryPct: Value(c.recoveryPct),
    restingHr: Value(c.restingHr),
    hrvMs: Value(c.hrvMs),
    skinTempC: Value(c.skinTempC),
    spo2Pct: Value(c.spo2Pct),
    dayStrain: Value(c.dayStrain),
    energyKcal: Value(c.energyKcal),
    maxHr: Value(c.maxHr),
    avgHr: Value(c.avgHr),
  );

  SleepsCompanion _sleepRow(SleepRecord s) => SleepsCompanion.insert(
    source: s.source.name,
    onsetUtc: _secs(s.onset.utc),
    wakeUtc: _secs(s.wake.utc),
    offsetMin: _min(s.onset.offset),
    isNap: s.isNap,
    performancePct: Value(s.performancePct),
    respiratoryRate: Value(s.respiratoryRate),
    asleepMin: Value(s.asleepMin),
    inBedMin: Value(s.inBedMin),
    lightMin: Value(s.lightMin),
    deepMin: Value(s.deepMin),
    remMin: Value(s.remMin),
    awakeMin: Value(s.awakeMin),
    needMin: Value(s.needMin),
    debtMin: Value(s.debtMin),
    efficiencyPct: Value(s.efficiencyPct),
    consistencyPct: Value(s.consistencyPct),
  );

  WorkoutsCompanion _workoutRow(WorkoutRecord w) => WorkoutsCompanion.insert(
    source: w.source.name,
    startUtc: _secs(w.start.utc),
    endUtc: _secs(w.end.utc),
    offsetMin: _min(w.start.offset),
    activityName: w.activityName,
    strain: Value(w.strain),
    energyKcal: Value(w.energyKcal),
    maxHr: Value(w.maxHr),
    avgHr: Value(w.avgHr),
    hrZonePct: Value(w.hrZonePct.join(',')),
    gpsEnabled: Value(w.gpsEnabled),
  );

  JournalAnswersCompanion _journalRow(JournalAnswer j) =>
      JournalAnswersCompanion.insert(
        source: j.source.name,
        day: dayKey(j.day),
        question: j.question,
        answeredYes: j.answeredYes,
        notes: Value(j.notes),
      );
}

/// 'YYYY-MM-DD' for a calendar day.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
