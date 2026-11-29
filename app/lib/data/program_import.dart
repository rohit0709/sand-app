import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:store/store.dart';

import 'exercises.dart';

/// A program spec ("sand-program-1"): one or more programs with sessions,
/// items and week-by-week targets, plus exercises not in the library. Made
/// from a spreadsheet by app/tool/build_program.py, or by hand.
class ProgramSpec {
  ProgramSpec(this.json);
  final Map<String, Object?> json;

  List<Map<String, Object?>> get programs => [for (final p in json['programs'] as List) (p as Map).cast<String, Object?>()];
  String get title => programs.map((p) => p['name']).join(' + ');
  String? get startDay => programs.first['startDay'] as String?;
  int get sessionCount => programs.fold(0, (a, p) => a + (p['sessions'] as List).length);

  static ProgramSpec? parse(String text) {
    try {
      final j = jsonDecode(text) as Map<String, Object?>;
      if (j['format'] != 'sand-program-1' || j['programs'] is! List) return null;
      return ProgramSpec(j);
    } catch (_) {
      return null;
    }
  }
}

/// Programs bundled with this build (your own converted plans).
Future<List<ProgramSpec>> bundledPrograms() async {
  try {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final out = <ProgramSpec>[];
    for (final a in manifest.listAssets().where((a) => a.startsWith('assets/programs/') && a.endsWith('.json'))) {
      final s = ProgramSpec.parse(await rootBundle.loadString(a));
      if (s != null) out.add(s);
    }
    return out;
  } catch (_) {
    return const [];
  }
}

/// Adds every program in [spec], starting on [startDay] ('YYYY-MM-DD',
/// default the spec's own). Returns the new program ids. Everything it
/// creates is ordinary and editable afterwards.
Future<List<int>> importProgram(AppDatabase db, ProgramSpec spec, {String? startDay}) async {
  final ids = <int>[];
  await db.transaction(() async {
    for (final e in (spec.json['customExercises'] as List?) ?? const []) {
      final m = (e as Map).cast<String, Object?>();
      await db.saveCustomExercise(CustomExercisesCompanion.insert(
        id: m['id'] as String,
        name: m['name'] as String,
        details: jsonEncode({'primary': m['primary'], 'secondary': m['secondary'], 'pattern': 'other'}),
        createdAtUtc: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      ));
    }
    for (final p in spec.programs) {
      final pid = await db.addProgram(
        name: p['name'] as String,
        goal: p['goal'] as String? ?? '',
        startDay: startDay ?? p['startDay'] as String,
        weeks: (p['weeks'] as num?)?.toInt(),
        fixed: p['fixed'] as bool? ?? false,
        notes: p['notes'] as String? ?? '',
      );
      ids.add(pid);
      for (final (si, s) in (p['sessions'] as List).indexed) {
        final sm = (s as Map).cast<String, Object?>();
        final sid = await db.addPlannedSession(PlannedSessionsCompanion.insert(
          programId: pid,
          name: sm['name'] as String,
          sport: sm['sport'] as String,
          schedule: jsonEncode(sm['schedule']),
          position: Value(si),
        ));
        for (final (ii, it) in ((sm['items'] as List?) ?? const []).indexed) {
          final im = (it as Map).cast<String, Object?>();
          final weeks = im['byWeek'] as List?;
          Object? first = im['target'];
          for (final w in weeks ?? const []) {
            if (first != null) break;
            first = w;
          }
          first ??= {'kind': 'done'};
          await db.addPlannedItem(PlannedItemsCompanion.insert(
            sessionId: sid,
            position: ii,
            exerciseId: Value(im['exerciseId'] as String?),
            title: im['title'] as String,
            target: jsonEncode(first),
            byWeek: Value(weeks == null ? null : jsonEncode(weeks)),
            notes: Value(im['tip'] as String? ?? ''),
          ));
        }
      }
    }
  });
  await ExerciseLibrary.load(db, refresh: true);
  return ids;
}

/// The whole program as a spec, to duplicate it or share it.
Future<ProgramSpec> exportProgram(AppDatabase db, int programId) async {
  final p = (await db.programById(programId))!;
  final sessions = <Map<String, Object?>>[];
  for (final s in await db.sessionsOf(programId)) {
    sessions.add({
      'name': s.name,
      'sport': s.sport,
      'schedule': jsonDecode(s.schedule),
      'items': [
        for (final i in await db.itemsOf(s.id))
          {
            'title': i.title,
            'exerciseId': i.exerciseId,
            'tip': i.notes,
            if (i.byWeek != null) 'byWeek': jsonDecode(i.byWeek!) else 'byWeek': null,
            'target': jsonDecode(i.target),
            if (i.progression != null) 'progression': jsonDecode(i.progression!),
          },
      ],
    });
  }
  return ProgramSpec({
    'format': 'sand-program-1',
    'programs': [
      {'name': p.name, 'goal': p.goal, 'weeks': p.weeks, 'startDay': p.startDay, 'fixed': p.fixed, 'notes': p.notes, 'sessions': sessions},
    ],
  });
}

/// A copy of a program (named "… copy"), with its sessions, items, targets
/// and progressions.
Future<int> duplicateProgram(AppDatabase db, int programId) async {
  final spec = await exportProgram(db, programId);
  final p = spec.programs.first;
  p['name'] = '${p['name']} copy';
  // Items without week-by-week targets keep their base target and progression.
  final ids = await importProgram(db, spec);
  for (final s in await db.sessionsOf(ids.first)) {
    final src = (p['sessions'] as List).cast<Map<String, Object?>>().firstWhere((x) => x['name'] == s.name);
    final items = await db.itemsOf(s.id);
    for (final (k, i) in items.indexed) {
      final from = (src['items'] as List)[k] as Map;
      await db.updatePlannedItem(PlannedItemsCompanion(
        id: Value(i.id),
        target: Value(jsonEncode(from['target'])),
        progression: Value(from['progression'] == null ? null : jsonEncode(from['progression'])),
      ));
    }
  }
  return ids.first;
}
