import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/data/gaps.dart';
import 'package:training_os/screens/you_words.dart';

void main() {
  final now = DateTime(2026, 10, 31, 14, 30);
  StrapCardInput input({
    bool paired = true,
    bool connected = true,
    bool searching = false,
    double? pct = 64,
    bool charging = false,
    bool? worn = true,
    bool syncing = false,
    double? left = 54,
    DateTime? sync,
    StrapContact? contact,
    String model = 'WHOOP 4.0',
  }) =>
      StrapCardInput(
          model: model,
          paired: paired,
          connected: connected,
          searching: searching,
          pct: pct,
          charging: charging,
          worn: worn,
          syncing: syncing,
          hoursLeft: left,
          lastSyncAt: sync ?? DateTime(2026, 10, 31, 8, 29),
          contact: contact);

  test('not paired', () {
    final w = strapCardWords(input(paired: false), now: now);
    expect(w.line1, 'No strap yet');
    expect(w.line2, 'SAND reads a WHOOP 4.0 or 5.0 directly.');
    expect(w.action, 'Pair your strap');
    expect(w.rim, StrapRim.sand);
    expect(w.dashed, true);
  });

  test('connected, worn and off wrist; a WHOOP 5 says so', () {
    final w = strapCardWords(input(model: 'WHOOP 5.0'), now: now);
    expect(w.title, 'WHOOP 5.0');
    expect(w.line1, 'On your wrist · synced 08:29');
    expect(w.line2, 'About 2 d 6 h left');
    expect(strapCardWords(input(worn: false), now: now).line1, 'Off your wrist · synced 08:29');
  });

  test('charging, downloading', () {
    final c = strapCardWords(input(charging: true, worn: false), now: now);
    expect((c.line1, c.line2, c.bolt), ('Charging · 64 %', null, true));
    final d = strapCardWords(input(syncing: true), now: now);
    expect((d.line1, d.progress), ('Downloading', true));
  });

  test('battery low', () {
    final w = strapCardWords(input(pct: 12, left: 3), now: now);
    expect(w.line1, '12 % · about 3 h left');
    expect(w.line2, 'Charge it before bed.');
    expect(w.tone, StrapTone.warning);
    expect(w.rim, StrapRim.none);
  });

  test('not seen', () {
    final w = strapCardWords(
        input(connected: false, contact: StrapContact(at: DateTime(2026, 10, 31, 6, 10), pct: 64), left: 120), now: now);
    expect(w.line1, 'Last seen 06:10');
    expect(w.line2, 'It keeps recording while it\'s on your wrist. Bring your phone near it.');
    expect(w.tone, StrapTone.grey);
  });

  test('probably flat', () {
    final w = strapCardWords(
        input(connected: false, contact: StrapContact(at: DateTime(2026, 10, 26, 8, 24), pct: 3), left: 2), now: now);
    expect(w.line1, 'Last seen at 3 % · 08:24 Monday');
    expect(w.line2, 'Probably flat. Put the battery pack on; it reconnects by itself.');
    expect(w.rim, StrapRim.ember);
  });

  test('searching', () {
    final w = strapCardWords(input(connected: false, searching: true, contact: StrapContact(at: DateTime(2026, 10, 31, 14, 20))), now: now);
    expect(w.line1, 'Looking for your strap');
    expect(w.sweep, true);
  });

  test('time left', () {
    expect(timeLeft(54), '2 d 6 h');
    expect(timeLeft(5), '5 h');
    expect(timeLeft(0.4), 'less than 1 h');
  });
}
