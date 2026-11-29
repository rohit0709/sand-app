import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/devices/phone_storage.dart';

void main() {
  late Directory docs;
  setUp(() async => docs = await Directory.systemTemp.createTemp('sand_docs'));
  tearDown(() => docs.delete(recursive: true));

  File put(String path, int bytes, {Duration age = Duration.zero}) {
    final f = File('${docs.path}/$path')..createSync(recursive: true);
    f.writeAsBytesSync(List.filled(bytes, 0));
    f.setLastModifiedSync(DateTime.now().subtract(age));
    return f;
  }

  test('old exports, an oversized old log and old motion files go; the rest stays', () async {
    final oldExport = put('exports/sand-1.sqlite.gz', 10, age: const Duration(days: 2));
    final newExport = put('exports/sand-2.sqlite.gz', 10, age: const Duration(hours: 2));
    final bigLog = put('strap-log-previous.txt', 7 * 1000 * 1000);
    final log = put('strap-log.txt', 10);
    final oldMotion = put('motion/motion-1.bin', 10, age: const Duration(days: 15));
    final newMotion = put('motion/motion-2.bin', 10, age: const Duration(days: 3));
    await tidyDocuments(docs);
    expect([oldExport, bigLog, oldMotion].map((f) => f.existsSync()), [false, false, false]);
    expect([newExport, log, newMotion].map((f) => f.existsSync()), [true, true, true]);
  });

  test('sizes read as people say them', () {
    expect(storageSize(7200000), '7.2 MB');
    expect(storageSize(840000), '840 KB');
    expect(storageSize(123400000), '123 MB');
  });
}
