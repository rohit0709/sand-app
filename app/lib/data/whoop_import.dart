import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:importers/importers.dart';
import 'package:store/store.dart';

/// Result of importing a WHOOP export, for display.
class WhoopImportResult {
  const WhoopImportResult(this.counts, this.skippedRows, this.unknownFiles);

  final ImportCounts counts;
  final int skippedRows;
  final List<String> unknownFiles;
}

/// Lets the user pick the CSV files from a WHOOP export and saves them.
/// Returns null if the user cancelled.
Future<WhoopImportResult?> pickAndImportWhoopExport(AppDatabase db) async {
  final picked = await FilePicker.pickFiles(
    dialogTitle: 'Select the CSV files from your WHOOP export',
    type: FileType.custom,
    allowedExtensions: ['csv'],
  );
  if (picked.isEmpty) return null;

  final texts = <WhoopFile, String>{};
  final unknown = <String>[];
  for (final f in picked) {
    final bytes = await f.xFile.readAsBytes();
    final text = utf8.decode(bytes, allowMalformed: true);
    final kind = WhoopExportImporter.detect(text);
    kind == null ? unknown.add(f.name) : texts[kind] = text;
  }

  final export = const WhoopExportImporter().parse(
    cyclesCsv: texts[WhoopFile.cycles],
    sleepsCsv: texts[WhoopFile.sleeps],
    workoutsCsv: texts[WhoopFile.workouts],
    journalCsv: texts[WhoopFile.journal],
  );
  final counts = await db.saveAll(
    cycles: export.cycles,
    sleeps: export.sleeps,
    workouts: export.workouts,
    journal: export.journal,
  );
  return WhoopImportResult(counts, export.skippedRows, unknown);
}
