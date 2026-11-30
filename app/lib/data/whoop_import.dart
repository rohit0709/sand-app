import 'package:file_picker/file_picker.dart';
import 'package:importers/importers.dart';
import 'package:store/store.dart';

import 'imported_nights.dart';
import 'tank.dart' show kNormalDays;

/// Result of importing a WHOOP or NOOP export, for display.
class WhoopImportResult {
  const WhoopImportResult(this.counts, this.skippedRows, this.unknownFiles, this.recentNights);

  final ImportCounts counts;
  final int skippedRows;
  final List<String> unknownFiles;

  /// Imported nights recent enough (within [kNormalDays]) to start Reserve.
  final int recentNights;
}

/// Lets the user pick a WHOOP export's CSV files, or NOOP's "Export CSV" zip,
/// and saves them (docs/features/switching-from-whoop-noop.md). Returns null
/// if the user cancelled; throws [FormatException] if nothing was an export.
Future<WhoopImportResult?> pickAndImportWhoopExport(AppDatabase db, DateTime now) async {
  final picked = await FilePicker.pickFiles(
    dialogTitle: 'Select your WHOOP export CSVs or NOOP\'s export zip',
    type: FileType.custom,
    allowedExtensions: ['csv', 'zip'],
  );
  if (picked.isEmpty) return null;

  final files = <String, List<int>>{
    for (final f in picked) f.name: await f.xFile.readAsBytes(),
  };
  final found = readExportFiles(files);
  if (found.isEmpty) throw const FormatException('no export files');

  final export = found.parse();
  final counts = await db.saveAll(
    cycles: export.cycles,
    sleeps: export.sleeps,
    workouts: export.workouts,
    journal: export.journal,
  );
  final since = now.millisecondsSinceEpoch ~/ 1000 - kNormalDays * 86400;
  final recent = (await importedNights(db)).where((n) => n.wake >= since).length;
  return WhoopImportResult(counts, export.skippedRows, found.unknown, recent);
}
