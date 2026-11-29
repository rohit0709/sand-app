import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:training_os/devices/day_archive.dart';

const dev = '00000000-0000-4000-8000-000000000001';
int at(int d, int h) => DateTime(2026, 10, d, h).millisecondsSinceEpoch ~/ 1000;

/// The first whole UTC hour from local midnight on [d]: hour chunks follow
/// UTC hours, so in India a local day's first chunk starts at 00:30.
int dayFrom(int d) => (at(d, 0) + 3599) ~/ 3600 * 3600;

/// Every 10th second from [from] to [to], with one raw packet each.
Future<void> fill(AppDatabase db, int from, int to) async {
  final s = <StrapSample>[], r = <RawStrapRecord>[];
  for (var t = from; t < to; t += 10) {
    s.add(StrapSample(deviceId: dev, tsEpoch: t, hr: 60, layoutVersion: 12));
    r.add(RawStrapRecord(
        deviceId: dev,
        key: 'k$t',
        packetType: 47,
        receivedAt: DateTime.fromMillisecondsSinceEpoch(t * 1000),
        bytes: Uint8List(95),
        decoded: true,
        tsEpoch: t));
  }
  await db.saveStrapBatch(s, r);
  await db.packStrapHours(before: to + 7200);
}

void main() {
  late AppDatabase db;
  late Directory dir;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    dir = await Directory.systemTemp.createTemp('sand_archive');
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  List<String> files() => dir.listSync().map((f) => f.uri.pathSegments.last).toList()..sort();
  Future<int> rawHours() async => (await db.select(db.rawHours).get()).length;

  test('a finished day becomes a file, its raw packets leave the database, its seconds stay', () async {
    await fill(db, dayFrom(18), at(19, 6)); // the 18th, and the start of the 19th
    final a = DayArchive(db, dir, now: () => DateTime(2026, 10, 19, 7));
    expect((await a.run()).written, 1);
    expect(files(), ['2026-10-18-00000000.sandday']);
    final day = DayFile.parse(File('${dir.path}/2026-10-18-00000000.sandday').readAsBytesSync());
    expect(day.parts.where((p) => p.kind == 'seconds').length, 24);
    expect(day.parts.where((p) => p.kind == 'raw').length, 24);
    expect(await rawHours(), 6); // the 19th is still going
    expect((await db.strapSamplesBetween(at(18, 0), at(19, 0))).length, greaterThan(8000));
    expect((await a.run()).written, 0); // nothing twice
  });

  test('a day still being downloaded waits', () async {
    await fill(db, dayFrom(18), at(18, 20));
    expect((await DayArchive(db, dir, now: () => DateTime(2026, 10, 19, 7)).run()).written, 0);
    expect(await rawHours(), 20);
  });

  test('a file goes once the Mac lists it, and is never written again', () async {
    await fill(db, dayFrom(18), at(19, 1));
    final a = DayArchive(db, dir, now: () => DateTime(2026, 10, 19, 7));
    await a.run();
    a.onMacFile.writeAsStringSync('2026-10-18-00000000.sandday\n');
    expect((await a.run()).confirmed, 1);
    expect(files(), ['on-mac.txt']);
    await a.run();
    expect(files(), ['on-mac.txt']);
  });

  test('after 14 days without the Mac a file is dropped and noted, once', () async {
    await fill(db, dayFrom(1), at(2, 1));
    final a = DayArchive(db, dir, now: () => DateTime(2026, 10, 16, 7));
    final r = await a.run();
    expect((r.written, r.lost), (1, 1));
    expect(files(), ['lost.txt']);
    expect(a.lostFile.readAsStringSync(), '2026-10-01-00000000.sandday\n');
    expect((await a.run()).written, 0);
  });
}
