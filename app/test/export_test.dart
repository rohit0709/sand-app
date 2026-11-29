import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:training_os/data/export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  const share = MethodChannel('dev.fluttercommunity.plus/share');

  late Directory docs;
  late AppDatabase db;
  List<String> files() => [
        for (final f in Directory('${docs.path}/exports').listSync()) f.uri.pathSegments.last,
      ];

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('sand-export');
    messenger.setMockMethodCallHandler(paths, (_) async => docs.path);
    db = AppDatabase(NativeDatabase.memory());
    // Enough that packing takes many chunks; random, so it does not shrink.
    await db.customStatement('CREATE TABLE filler (b BLOB)');
    await db.customStatement('INSERT INTO filler VALUES (randomblob(2000000))');
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(paths, null);
    await db.close();
    await docs.delete(recursive: true);
  });

  test('packs the whole database and reports progress up to 1', () async {
    final seen = <double>[];
    final f = await exportDatabase(db, onProgress: seen.add);

    expect(f.uri.pathSegments.last, matches(RegExp(r'^sand-\d{4}-\d\d-\d\d-\d{4}\.sqlite\.gz$')));
    expect(files(), [f.uri.pathSegments.last], reason: 'no temp file stays behind');
    final copy = gzip.decode(await f.readAsBytes());
    expect(String.fromCharCodes(copy.take(15)), 'SQLite format 3');
    expect(copy.length, greaterThan(2000000));

    expect(seen.first, 0);
    expect(seen.last, 1);
    expect(seen.length, greaterThan(5), reason: 'packing moves it along');
    for (var i = 1; i < seen.length; i++) {
      expect(seen[i], greaterThan(seen[i - 1]));
    }
  });

  test('works without a progress callback or a cancel', () async {
    expect(await (await exportDatabase(db)).exists(), isTrue);
  });

  test('cancelled while packing: nothing left, earlier exports kept', () async {
    final earlier = await File('${docs.path}/exports/sand-2026-10-30-0800.sqlite.gz').create(recursive: true);
    final cancel = ExportCancel();
    final seen = <double>[];
    await expectLater(
      exportDatabase(db, cancel: cancel, onProgress: (p) {
        seen.add(p);
        if (p > 0.5) cancel.cancel();
      }),
      throwsA(isA<ExportCancelled>()),
    );
    expect(seen.last, lessThan(1));
    expect(files(), [earlier.uri.pathSegments.last]);
  });

  test('cancelled during the copy: stops when the copy ends, nothing left', () async {
    final cancel = ExportCancel();
    final export = exportDatabase(db, cancel: cancel, onProgress: (p) => cancel.cancel());
    await expectLater(export, throwsA(isA<ExportCancelled>()));
    expect(files(), isEmpty);
  });

  test('cancelled before it starts', () async {
    final cancel = ExportCancel()..cancel();
    await expectLater(exportDatabase(db, cancel: cancel), throwsA(isA<ExportCancelled>()));
    expect(files(), isEmpty);
  });

  test('clears what a killed export left', () async {
    final dir = await Directory('${docs.path}/exports').create();
    await File('${dir.path}/.sand-2026-10-30-0800.sqlite').writeAsBytes([1]);
    await File('${dir.path}/.sand-2026-10-30-0800.sqlite.gz.part').writeAsBytes([1]);
    final f = await exportDatabase(db);
    expect(files(), [f.uri.pathSegments.last]);
  });

  test('tells a full disk from other failures', () {
    expect(isNoSpace(const FileSystemException('x', 'y', OSError('No space left on device', 28))), isTrue);
    expect(isNoSpace(Exception('SqliteException(13): database or disk is full')), isTrue);
    expect(isNoSpace(const FileSystemException('x', 'y', OSError('Permission denied', 13))), isFalse);
    expect(isNoSpace(const ExportCancelled()), isFalse);
  });

  test('a full disk during the copy is ExportNoSpace, with nothing left', () async {
    final full = _FailingCopy('SqliteException(13): database or disk is full');
    addTearDown(full.close);
    await expectLater(
      exportDatabase(full),
      throwsA(isA<ExportNoSpace>().having((e) => e.needBytes, 'needBytes', greaterThan(0))),
    );
    expect(files(), isEmpty);
  });

  test('another failure comes through as it is, with nothing left', () async {
    final broken = _FailingCopy('disk I/O error');
    addTearDown(broken.close);
    await expectLater(exportDatabase(broken), throwsA(isNot(isA<ExportNoSpace>())));
    expect(files(), isEmpty);
  });

  test('shareFile hands the file to the share sheet, and it stays', () async {
    MethodCall? call;
    messenger.setMockMethodCallHandler(share, (c) async {
      call = c;
      return 'dev.fluttercommunity.plus/share/unavailable';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(share, null));

    final f = await exportDatabase(db);
    await shareFile(f);

    expect(call!.method, 'share');
    expect((call!.arguments as Map)['paths'], [f.path]);
    expect((call!.arguments as Map)['mimeTypes'], ['application/gzip']);
    expect(await f.exists(), isTrue);
  });
}

/// Fails the copy part way, its unfinished file already written.
class _FailingCopy extends AppDatabase {
  _FailingCopy(this.error) : super(NativeDatabase.memory());

  final String error;

  @override
  Future<void> customStatement(String statement, [List<dynamic>? args]) async {
    if (!statement.startsWith('VACUUM')) return super.customStatement(statement, args);
    await File(args!.single as String).writeAsBytes([1]);
    throw Exception(error);
  }
}
