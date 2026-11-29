import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/data/gaps.dart';
import 'package:training_os/screens/gap_words.dart';

void main() {
  final now = DateTime(2026, 10, 31, 14, 30);
  HeaderInput input({bool connected = false, double? pct = 64, bool charging = false, DateTime? sync, StrapContact? contact, GapState gap = const NoGap(), bool syncing = false, Duration? off}) =>
      HeaderInput(connected: connected, pct: pct, charging: charging, lastSyncAt: sync, contact: contact, gap: gap, now: now, syncing: syncing, offWristFor: off);

  test('header line follows the spec rows', () {
    expect(todayHeaderLine(input(connected: true, charging: true)), ('Strap charging · 64 %', false));
    expect(todayHeaderLine(input(connected: true, off: const Duration(minutes: 12))), ('Strap off your wrist · 64 %', false));
    expect(todayHeaderLine(input(connected: true, pct: 12)), ('Strap at 12 %, put the battery pack on', true));
    expect(todayHeaderLine(input(connected: true, sync: now.subtract(const Duration(minutes: 3)))), ('Synced 3 min ago · strap 64 %', false));
    expect(todayHeaderLine(input(contact: StrapContact(at: DateTime(2026, 10, 31, 14, 10), pct: 64))), ('Strap last seen 14:10 · 64 %', false));
    expect(todayHeaderLine(input(gap: ProbablyFlat(StrapContact(at: DateTime(2026, 10, 26, 8, 24), pct: 3)))), ('Strap probably flat since 08:24 Monday', true));
    expect(todayHeaderLine(input(gap: NotSeen(DateTime(2026, 10, 30, 14, 10)))), ('Strap not seen since 14:10 yesterday', true));
  });

  test('sentences', () {
    expect(gapSentence(const DaysMissing(5, GapCause.flat), noNight: true),
        'Your strap is back after 5 days. Wear it tonight and Reserve returns in the morning.');
    expect(gapSentence(const OffWristLastNight(), noNight: true), 'Your strap was off your wrist last night, so there is no night to read.');
    expect(gapSentence(const NoGap(), noNight: true), isNull);
  });

  test('back card says what was lost, hedged unless confirmed', () {
    final g = StrapGap(start: DateTime(2026, 10, 26, 8, 24), end: DateTime(2026, 10, 31, 14, 10), cause: GapCause.flat);
    expect(backCardBody([g], gap: const DaysMissing(5, GapCause.flat), now: now),
        'It was probably flat from 08:24 Monday to 14:10 today, so those 5 days have no data. Your normals leave them out.');
    final off = StrapGap(start: DateTime(2026, 10, 30, 22, 40), end: DateTime(2026, 10, 31, 6, 15), cause: GapCause.offWrist);
    expect(backCardBody([off], gap: const OffWristLastNight(), now: now), 'It was off your wrist from 22:40 to 06:15, so last night has no data.');
  });
}
