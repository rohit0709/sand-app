import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:training_os/devices/link_journal.dart';

// audit-gaps-2026-11 P-a: a stretch without data has to explain itself from
// the phone, months later.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a start after SAND was not running says from when to when', () {
    final l = LinkJournal.startLines(DateTime(2026, 10, 31, 20, 8),
        lastAlive: DateTime(2026, 10, 26, 19, 56), launch: 'opened');
    expect(l, ['not running 2026-10-26 19:56 → 2026-10-31 20:08 (5 d 0 h)', 'start (opened)']);
  });

  test('the start says when a 7-day build stops opening', () {
    expect(LinkJournal.startLines(DateTime(2026, 11, 3, 9), launch: 'bluetooth', buildExpires: DateTime(2026, 11, 7, 19, 38)),
        ['start (bluetooth), build expires 2026-11-07 19:38']);
  });

  test('a short break between alive marks is not a gap', () {
    final l = LinkJournal.startLines(DateTime(2026, 11, 3, 9, 10), lastAlive: DateTime(2026, 11, 3, 9));
    expect(l, ['start']);
    expect(LinkJournal.startLines(DateTime(2026, 11, 3, 9, 10)), ['start'], reason: 'first run ever');
  });

  test('spans and downloads read plainly, with no health values', () {
    expect(LinkJournal.span(const Duration(hours: 4, minutes: 29)), '4 h 29 min');
    expect(LinkJournal.span(const Duration(minutes: 12)), '12 min');
    final a = DateTime(2026, 11, 2, 10, 47).millisecondsSinceEpoch ~/ 1000;
    expect(LinkJournal.downloadLine(a, a + 3599, 3600), 'download 2026-11-02 10:47:00 – 2026-11-02 11:46:59, 3600 s');
  });

  test('start writes once a run, and the file rolls over past its size', () async {
    final dir = await Directory.systemTemp.createTemp('journal');
    addTearDown(() => dir.delete(recursive: true));
    final j = LinkJournal(folder: () async => dir.path);
    await j.start(now: DateTime(2026, 11, 3, 9));
    await j.start(now: DateTime(2026, 11, 3, 9, 1));
    await j.write('connected, WHOOP 4.0', at: DateTime(2026, 11, 3, 9, 1));
    j.dispose();
    final lines = File('${dir.path}/link-journal.txt').readAsLinesSync();
    expect(lines, ['2026-11-03 09:00 start', '2026-11-03 09:01 connected, WHOOP 4.0']);

    File('${dir.path}/link-journal.txt').writeAsStringSync('x' * (LinkJournal.maxBytes + 1));
    final k = LinkJournal(folder: () async => dir.path);
    await k.write('start');
    expect(File('${dir.path}/link-journal-previous.txt').existsSync(), isTrue);
    expect(File('${dir.path}/link-journal.txt').readAsLinesSync().single, endsWith(' start'));
  });
}
