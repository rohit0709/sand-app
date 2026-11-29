import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:store/store.dart';

/// One exercise: from the bundled library (free-exercise-db, public domain)
/// or added by you (docs/areas/exercise-library.md).
class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    this.primary = const [],
    this.secondary = const [],
    this.equipment = 'none',
    this.category,
    this.level,
    this.mechanic,
    this.pattern = 'other',
    this.qualities = const [],
    this.instructions = const [],
    this.custom = false,
  });

  final String id;
  final String name;
  final List<String> primary;
  final List<String> secondary;
  final String equipment;
  final String? category;
  final String? level;
  final String? mechanic;
  final String pattern;
  final List<String> qualities;
  final List<String> instructions;
  final bool custom;

  static Exercise fromJson(Map<String, Object?> j, {bool custom = false}) => Exercise(
        id: j['id'] as String,
        name: j['name'] as String,
        primary: [for (final m in (j['primary'] as List?) ?? const []) m as String],
        secondary: [for (final m in (j['secondary'] as List?) ?? const []) m as String],
        equipment: j['equipment'] as String? ?? 'none',
        category: j['category'] as String?,
        level: j['level'] as String?,
        mechanic: j['mechanic'] as String?,
        pattern: j['pattern'] as String? ?? 'other',
        qualities: [for (final q in (j['qualities'] as List?) ?? const []) q as String],
        instructions: [for (final s in (j['instructions'] as List?) ?? const []) s as String],
        custom: custom,
      );

  Map<String, Object?> toJson() => {
        'id': id, 'name': name, 'primary': primary, 'secondary': secondary, 'equipment': equipment,
        'pattern': pattern, 'qualities': qualities, 'instructions': instructions,
      };

  /// Words to search on.
  String get haystack => '$name ${primary.join(' ')} ${secondary.join(' ')} $equipment $pattern ${qualities.join(' ')}'.toLowerCase();
}

/// The library: bundled exercises plus yours, loaded once.
class ExerciseLibrary {
  ExerciseLibrary._(this.all) : byId = {for (final e in all) e.id: e};
  final List<Exercise> all;
  final Map<String, Exercise> byId;

  static ExerciseLibrary? _cache;
  static Future<ExerciseLibrary> load(AppDatabase db, {bool refresh = false}) async {
    if (_cache != null && !refresh) return _cache!;
    List<Exercise> bundled;
    try {
      final raw = jsonDecode(await rootBundle.loadString('assets/data/exercises.json')) as Map<String, Object?>;
      bundled = [for (final e in raw['exercises'] as List) Exercise.fromJson((e as Map).cast<String, Object?>())];
    } catch (_) {
      bundled = const [];
    }
    final mine = [
      for (final r in await db.allCustomExercises())
        Exercise.fromJson({...(jsonDecode(r.details) as Map).cast<String, Object?>(), 'id': r.id, 'name': r.name}, custom: true),
    ];
    return _cache = ExerciseLibrary._([...mine, ...bundled]);
  }

  /// Search by words (all must match), and filter by muscle, equipment, pattern.
  List<Exercise> search(String q, {String? muscle, String? equipment, String? pattern}) {
    final words = q.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return [
      for (final e in all)
        if (words.every(e.haystack.contains) &&
            (muscle == null || e.primary.contains(muscle) || e.secondary.contains(muscle)) &&
            (equipment == null || e.equipment == equipment) &&
            (pattern == null || e.pattern == pattern))
          e,
    ];
  }

  List<String> get muscles => {for (final e in all) ...e.primary}.toList()..sort();
  List<String> get equipments => {for (final e in all) e.equipment}.toList()..sort();
  List<String> get patterns => {for (final e in all) e.pattern}.toList()..sort();

  /// For sets-per-muscle: id → (primary, secondary).
  Map<String, (List<String>, List<String>)> get muscleMap => {for (final e in all) e.id: (e.primary, e.secondary)};

  /// Alternatives: same pattern and an overlapping primary muscle.
  List<Exercise> alternatives(Exercise e) => [
        for (final x in all)
          if (x.id != e.id && x.pattern == e.pattern && x.primary.any(e.primary.contains)) x,
      ];
}

String capitalise(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
