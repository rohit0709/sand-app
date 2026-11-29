import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';
import 'package:training_os/data/export.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/you_export_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const paths = MethodChannel('plugins.flutter.io/path_provider');

  late Directory docs;
  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    docs = await Directory.systemTemp.createTemp('sand-export-sheet');
    messenger.setMockMethodCallHandler(paths, (_) async => docs.path);
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    messenger.setMockMethodCallHandler(paths, null);
    await db.close();
    await docs.delete(recursive: true);
  });

  Widget host(ExportSheet sheet) =>
      MaterialApp(theme: signalTheme(SignalColors.light), home: Scaffold(body: SingleChildScrollView(child: sheet)));

  testWidgets('a failing export shows the warning line and the button returns', (tester) async {
    final sheet = ExportSheet(
      db: db,
      cancel: ExportCancel(),
      exporter: (db, {onProgress, cancel}) async => throw const ExportNoSpace(60000000),
    );
    await tester.pumpWidget(host(sheet));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.tap(find.text('Export'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Not enough free space: needs 60.0 MB.'), findsOneWidget);
    expect(find.text('Export'), findsOneWidget);
  });

  testWidgets("a finished export saves its time for You's row and hands the file to the share sheet", (tester) async {
    File? shared;
    exportLast.value = null;
    final file = File('${docs.path}/x.gz')..writeAsBytesSync([1]);
    await tester.pumpWidget(MaterialApp(
      theme: signalTheme(SignalColors.light),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            builder: (_) => ExportSheet(
              db: db,
              cancel: ExportCancel(),
              exporter: (db, {onProgress, cancel}) async => file,
              sharer: (f) async => shared = f,
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(exportLast.value, startsWith('Last '));
    expect(shared, file);
    expect(find.text('Export everything'), findsNothing);
  });

  testWidgets('cancelling leaves nothing in exports/', (tester) async {
    await tester.runAsync(() async {
      await db.customStatement('CREATE TABLE filler (b BLOB)');
      await db.customStatement('INSERT INTO filler VALUES (randomblob(2000000))');
    });
    final cancel = ExportCancel();
    await tester.pumpWidget(host(ExportSheet(db: db, cancel: cancel)));
    await tester.tap(find.text('Export'));
    await tester.pump();
    await tester.runAsync(() async {
      cancel.cancel();
      await Future<void>.delayed(const Duration(seconds: 2));
    });
    await tester.pump();
    final left = Directory('${docs.path}/exports').existsSync() ? Directory('${docs.path}/exports').listSync() : [];
    expect(left, isEmpty);
  });
}
