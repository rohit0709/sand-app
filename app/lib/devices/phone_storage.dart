import 'dart:io';

import 'package:store/store.dart';

/// Keeps SAND small on the phone (docs/devices/sync-and-storage.md, step 4):
/// exports go after a day (they are meant to be shared), an oversized old
/// strap log goes, and motion experiment files go after 14 days.
Future<void> tidyDocuments(Directory docs, {DateTime? now}) async {
  final t = now ?? DateTime.now();
  Future<void> dropOlder(Directory dir, Duration age, bool Function(String name) match) async {
    if (!dir.existsSync()) return;
    for (final f in dir.listSync().whereType<File>()) {
      if (match(f.uri.pathSegments.last) && t.difference(f.lastModifiedSync()) > age) f.deleteSync();
    }
  }

  await dropOlder(Directory('${docs.path}/exports'), const Duration(days: 1), (n) => n.endsWith('.sqlite.gz'));
  await dropOlder(Directory('${docs.path}/motion'), const Duration(days: 14), (n) => n.endsWith('.bin'));
  // The log rolls at 4 MB; a bigger previous log is from before rolling.
  final prev = File('${docs.path}/strap-log-previous.txt');
  if (prev.existsSync() && prev.lengthSync() > 6 * 1000 * 1000) prev.deleteSync();
}

/// One line of You › Storage.
class StoragePart {
  const StoragePart(this.label, this.bytes, this.note);
  final String label;
  final int bytes;
  final String note;
}

/// What SAND takes on this phone, part by part.
Future<({int total, List<StoragePart> parts, List<String> lostDays})> phoneStorage(AppDatabase db, Directory docs) async {
  int size(Directory d, bool Function(String) match) => !d.existsSync()
      ? 0
      : d.listSync(recursive: true).whereType<File>().where((f) => match(f.uri.pathSegments.last)).fold(0, (a, f) => a + f.lengthSync());
  final use = await db.storageUse();
  final archive = Directory('${docs.path}/archive');
  final waiting = archive.existsSync() ? archive.listSync().whereType<File>().where((f) => f.path.endsWith('.sandday')).length : 0;
  final lost = File('${archive.path}/lost.txt');
  final lostDays = lost.existsSync()
      ? [for (final l in lost.readAsLinesSync()) if (l.trim().length >= 10) l.trim().substring(0, 10)]
      : <String>[];
  final strap = use.seconds + use.fresh;
  final parts = [
    StoragePart('Strap data', strap, 'Every second for 90 days, then heart rate and beat gaps'),
    if (use.motion > 0) StoragePart('Motion captures', use.motion, 'The last 14 days, at most 50 MB'),
    StoragePart('Other app data', (use.file - strap - use.motion - use.raw).clamp(0, 1 << 62), 'Nights, days, training, places'),
    if (use.raw > 0) StoragePart('Raw strap packets', use.raw, 'Until the day is written for the Mac'),
    StoragePart('Waiting for the Mac', size(archive, (n) => n.endsWith('.sandday')),
        '$waiting ${waiting == 1 ? 'day' : 'days'} at full detail; kept up to 14 days'),
    StoragePart('Strap log', size(docs, (n) => n.startsWith('strap-log')), 'For fixing Bluetooth problems; at most 8 MB'),
    StoragePart('Exports', size(Directory('${docs.path}/exports'), (n) => n.endsWith('.gz')), 'Removed a day after you make one'),
  ];
  return (
    total: parts.fold(0, (a, p) => a + p.bytes),
    parts: [for (final p in parts) if (p.bytes >= 1000) p],
    lostDays: lostDays,
  );
}

/// "7.2 MB", "840 KB".
String storageSize(int bytes) => bytes >= 1000 * 1000
    ? '${(bytes / 1e6).toStringAsFixed(bytes >= 100e6 ? 0 : 1)} MB'
    : '${(bytes / 1000).round()} KB';
