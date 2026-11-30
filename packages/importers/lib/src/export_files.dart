import 'dart:convert';

import 'package:archive/archive.dart';

import 'whoop_export.dart';

/// The export's CSV texts by kind, and the names of files that were not one.
class ExportFiles {
  const ExportFiles(this.texts, this.unknown);

  final Map<WhoopFile, String> texts;
  final List<String> unknown;

  bool get isEmpty => texts.isEmpty;

  /// Parses whatever was found.
  WhoopExport parse() => const WhoopExportImporter().parse(
    cyclesCsv: texts[WhoopFile.cycles],
    sleepsCsv: texts[WhoopFile.sleeps],
    workoutsCsv: texts[WhoopFile.workouts],
    journalCsv: texts[WhoopFile.journal],
  );
}

/// Sorts picked files ([name] → bytes) into the four export CSVs. A `.zip`
/// (WHOOP's download or NOOP's "Export CSV") is opened and its CSVs read;
/// anything else in a zip (NOOP's JSON sidecar, macOS folders) is ignored.
ExportFiles readExportFiles(Map<String, List<int>> files) {
  final texts = <WhoopFile, String>{};
  final unknown = <String>[];

  void add(String name, List<int> bytes) {
    final text = utf8.decode(bytes, allowMalformed: true);
    final kind = WhoopExportImporter.detect(text);
    kind == null ? unknown.add(name) : texts[kind] = text;
  }

  for (final MapEntry(key: name, value: bytes) in files.entries) {
    if (!name.toLowerCase().endsWith('.zip')) {
      add(name, bytes);
      continue;
    }
    final Archive zip;
    try {
      zip = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      unknown.add(name);
      continue;
    }
    var csvs = 0;
    for (final f in zip) {
      final base = f.name.split('/').last;
      if (!f.isFile || f.name.startsWith('__MACOSX/') || base.startsWith('.')) continue;
      if (!base.toLowerCase().endsWith('.csv')) continue;
      add(base, f.content);
      csvs++;
    }
    // Not a zip after all, or one with no CSVs in it.
    if (csvs == 0) unknown.add(name);
  }
  return ExportFiles(texts, unknown);
}
