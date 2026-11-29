import 'dart:async';
import 'dart:io';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:store/store.dart';

/// Stops an [exportDatabase] under way: it then throws [ExportCancelled].
/// The database copy cannot be interrupted, so during that first step the
/// export stops as soon as the copy ends; a caller need not wait for it.
class ExportCancel {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
}

/// The export was stopped through its [ExportCancel]. Nothing is left behind.
class ExportCancelled implements Exception {
  const ExportCancelled();
}

/// The phone ran out of room while exporting. Nothing is left behind.
class ExportNoSpace implements Exception {
  const ExportNoSpace(this.needBytes);

  /// Room to ask for: the copy, and at worst a packed file of the same size.
  final int needBytes;
}

/// How much of the progress bar the copy takes; packing takes the rest.
const _copyShare = 0.3;

/// Exports everything SAND has stored, as one compressed SQLite file in
/// Files › SAND › exports (sand-YYYY-MM-DD-HHMM.sqlite.gz), to share for
/// analysis or keep as a backup. Returns the file.
///
/// [onProgress] gets 0–1, at most once per percent, ending on 1. Throws
/// [ExportCancelled] or [ExportNoSpace]; on any failure the unfinished files
/// are gone, and earlier exports are untouched.
Future<File> exportDatabase(AppDatabase db, {void Function(double)? onProgress, ExportCancel? cancel}) async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/exports');
  await dir.create(recursive: true);
  // Left by an export the app was killed in.
  for (final f in await dir.list().toList()) {
    if (f is File && f.uri.pathSegments.last.startsWith('.sand-')) await f.delete();
  }
  final now = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  final stamp = '${now.year}-${two(now.month)}-${two(now.day)}-${two(now.hour)}${two(now.minute)}';
  final tmp = File('${dir.path}/.sand-$stamp.sqlite');
  final part = File('${dir.path}/.sand-$stamp.sqlite.gz.part');

  var shown = -1;
  void report(double done) {
    final percent = (done * 100).floor();
    if (percent <= shown) return;
    shown = percent;
    onProgress?.call(percent / 100);
  }

  void check() {
    if (cancel?.isCancelled ?? false) throw const ExportCancelled();
  }

  final size = (await db.customSelect('SELECT page_count * page_size AS b FROM pragma_page_count(), pragma_page_size()').getSingle()).read<int>('b');
  try {
    check();
    report(0);
    // A consistent copy of the live database, without stopping the app. It
    // runs on the database's own isolate and reports nothing, so its file is
    // watched as it grows.
    final watch = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (size > 0 && tmp.existsSync()) report((tmp.lengthSync() / size).clamp(0, 1) * _copyShare);
    });
    try {
      await db.customStatement('VACUUM INTO ?', [tmp.path]);
    } finally {
      watch.cancel();
    }
    check();
    report(_copyShare);

    final total = await tmp.length();
    var read = 0;
    final file = await part.open(mode: FileMode.write);
    try {
      final input = tmp.openRead().map((chunk) {
        check();
        read += chunk.length;
        report(_copyShare + (1 - _copyShare) * read / total);
        return chunk;
      });
      await for (final packed in input.transform(gzip.encoder)) {
        await file.writeFrom(packed);
      }
    } finally {
      await file.close();
    }
    final out = await part.rename('${dir.path}/sand-$stamp.sqlite.gz');
    report(1);
    return out;
  } catch (e) {
    if (isNoSpace(e)) throw ExportNoSpace(size * 2);
    rethrow;
  } finally {
    for (final f in [tmp, part]) {
      if (await f.exists()) await f.delete();
    }
  }
}

/// A full disk, from SQLite (the copy) or the file system (ENOSPC, packing).
/// SQLite's error reaches here across the database's isolate, so by its text.
@visibleForTesting
bool isNoSpace(Object e) =>
    e is FileSystemException ? e.osError?.errorCode == 28 : e.toString().contains('disk is full');

/// Opens the share sheet on [file] (AirDrop, Files, Mail); the file stays
/// where it is. An iPad anchors the sheet's popover on [origin], a rectangle
/// in global coordinates; it has no use on a phone.
Future<void> shareFile(File file, {Rect? origin}) async {
  await SharePlus.instance.share(ShareParams(
    files: [XFile(file.path, mimeType: 'application/gzip')],
    sharePositionOrigin: origin,
  ));
}
