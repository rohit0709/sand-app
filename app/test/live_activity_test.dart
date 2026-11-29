import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/data/live_session.dart';
import 'package:training_os/devices/live_activity.dart';

void main() {
  test('the lock screen payload carries the set, rest end and bpm', () {
    final live = LiveSession()
      ..update(
        sessionId: 7,
        exercise: 'Back squat',
        kg: 100,
        restEnd: DateTime.fromMillisecondsSinceEpoch(1000000),
        prReps: {6, 4},
      )
      ..hrCurve.add(128.4);
    final m = jsonDecode(activityJson(live)!) as Map<String, dynamic>;
    final s = m['state'] as Map<String, dynamic>;
    expect(m['sessionId'], 7);
    expect(s['kg'], 100);
    expect(s['restEnd'], 1000);
    expect(s['bpm'], 128);
    expect(s['prReps'], [4, 6]);
    expect(s['unit'], 'kg');
  });

  test('nothing is sent before a load is known', () {
    expect(activityJson(LiveSession()), isNull);
  });

  test('a strength payload says kind strength', () {
    final live = LiveSession()..update(sessionId: 1, exercise: 'Press', kg: 40);
    final s = (jsonDecode(activityJson(live)!) as Map)['state'] as Map;
    expect(s['kind'], 'strength');
  });

  test('a BJJ payload carries kind and the round fields', () {
    final live = LiveSession()
      ..update(
        sessionId: 9,
        sport: 'bjj',
        bjjPhase: 'rest',
        phaseEnd: DateTime.fromMillisecondsSinceEpoch(2000000),
        phaseTotal: 60,
        roundIndex: 3,
        roundsPlanned: 6,
        roundsDone: 3,
        restStep: 'pick:me',
        usualGot: ['Armbar', 'Triangle'],
        goalText: '↓ 24 · beat 27',
        sitOutNext: true,
      );
    final m = jsonDecode(activityJson(live)!) as Map<String, dynamic>;
    final s = m['state'] as Map<String, dynamic>;
    expect(m['sessionId'], 9);
    expect(s['kind'], 'bjj');
    expect(s['bjjPhase'], 'rest');
    expect(s['phaseEnd'], 2000);
    expect(s['phaseTotal'], 60);
    expect(s['roundIndex'], 3);
    expect(s['roundsPlanned'], 6);
    expect(s['restStep'], 'pick:me');
    expect(s['usualGot'], ['Armbar', 'Triangle']);
    expect(s['goalText'], '↓ 24 · beat 27');
    expect(s['sitOutNext'], true);
  });

  test(
    'an action call reaches bjjAction; old pending taps are dropped',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const ch = MethodChannel('test/live_activity');
      final old =
          DateTime.now()
              .subtract(const Duration(minutes: 11))
              .millisecondsSinceEpoch /
          1000;
      final fresh = DateTime.now().millisecondsSinceEpoch / 1000;
      final got = <String>[];
      final live = LiveSession()
        ..update(
          sessionId: 4,
          sport: 'bjj',
          bjjAction: (a, v) => got.add('$a=$v'),
        );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ch, (call) async {
            if (call.method == 'takePending') {
              return [
                {'action': 'noSubs', 'value': '', 'at': old, 'session': 4},
                {'action': 'place', 'value': 'top', 'at': fresh, 'session': 5},
                {'action': 'effort', 'value': '7', 'at': fresh, 'session': 4},
              ];
            }
            return null;
          });
      final la = LiveActivity(live, channel: ch, enabled: true)..start();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(got, ['effort=7']);
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            ch.name,
            const StandardMethodCodec().encodeMethodCall(
              const MethodCall('action', {
                'action': 'sub',
                'value': 'me:Triangle',
              }),
            ),
            (_) {},
          );
      expect(got, ['effort=7', 'sub=me:Triangle']);
      expect(la, isNotNull);
    },
  );
}
