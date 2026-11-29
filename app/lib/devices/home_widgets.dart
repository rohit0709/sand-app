import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:metrics/metrics.dart' show SleepStages, Stage, reserveAtWithNaps;

import '../data/nightly.dart' show SleepPicture;
import '../data/tank.dart';
import '../data/training.dart';
import '../design/components.dart' show hoursMinutesLong;

/// Home Screen and Lock Screen widgets (docs/design/widgets.md), drawn
/// natively by `ios/SandWidgets`. The app does all the computing and hands
/// them a snapshot; elsewhere these calls do nothing.
abstract final class HomeWidgets {
  static const _channel = MethodChannel('sand/widgets');
  static String? _last;

  /// Stores today's snapshot for the widgets. Skipped when nothing changed.
  static Future<void> publish(TankToday? tank, SleepPicture? sleep, List<DueSession> due, DateTime now) async {
    final json = jsonEncode(widgetSnapshot(tank, due, now, sleep: sleep));
    if (json == _last) return;
    _last = json;
    await _call('publish', json);
  }

  /// Links from a widget (sand://today, sand://sleep, `sand://start/<id>`),
  /// including the one that launched SAND.
  static Future<void> listen(void Function(Uri link) open) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open' && call.arguments is String) open(Uri.parse(call.arguments as String));
    });
    final first = await _call('takeLink');
    if (first is String) open(Uri.parse(first));
  }

  static Future<Object?> _call(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<Object?>(method, args);
    } on MissingPluginException {
      return null; // Not iOS, or a test.
    } on PlatformException {
      return null; // Widgets unavailable; the app is unaffected.
    }
  }
}

/// What the widgets read: Reserve projected every 15 minutes for the next
/// 20 hours with no further Load (as Today's live Reserve does between
/// syncs), tonight's bedtime, last night's sleep and today's Load (worded as
/// the Sleep tab and Today's Load tile word them), and today's planned
/// sessions. `reserveDay` is Today's day line since waking every 15 minutes,
/// and `sleep.stages` last night's stages at 5-minute steps, for the
/// widgets' small charts.
Map<String, Object?> widgetSnapshot(TankToday? t, List<DueSession> due, DateTime now, {SleepPicture? sleep}) {
  int s(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;
  final level = t?.morning.score;
  final reserve = <List<num>>[];
  if (t != null && level != null) {
    final start = DateTime(now.year, now.month, now.day, now.hour, now.minute - now.minute % 15);
    reserve.add([s(now), _at(t, level, now)]);
    for (var i = 1; i <= 80; i++) {
      final at = start.add(Duration(minutes: 15 * i));
      reserve.add([s(at), _at(t, level, at)]);
    }
  }
  final r = t?.reserve;
  final reserveDay = <List<num>>[];
  if (r != null && r.past.isNotEmpty) {
    DateTime? last;
    for (final p in r.past) {
      if (last != null && p.time.difference(last) < const Duration(minutes: 15) && p != r.past.last) continue;
      reserveDay.add([s(p.time), (p.value * 10).round() / 10]);
      last = p.time;
    }
  }
  Map<String, Object?>? night;
  if (sleep != null) {
    final n = sleep.last;
    final perf = sleep.need.lastNightPerformance;
    final need = sleep.need.tonightNeedSeconds == null ? null : sleep.need.baselineNeedSeconds;
    night = {
      'asleep': hoursMinutesLong(n.asleep / 60),
      'share': perf,
      'note': perf == null
          ? '${(n.efficiency * 100).round()} % efficient'
          : '${(perf * 100).round()} % of the ${hoursMinutesLong((need ?? n.asleep) / 60)} you needed',
      if (n.stages case final st?) ...{'stages': widgetStages(st), 'start': st.start},
    };
  }
  final room = t?.loadRoom;
  return {
    'made': s(now),
    'reserve': reserve,
    'reserveDay': reserveDay,
    'bedtime': r == null ? null : s(r.bedtime),
    'bedtimeValue': r == null ? null : (r.bedtimeValue * 10).round() / 10,
    'extraSleepMin': t == null ? 0 : (t.extraSleepHours * 60).round(),
    'sleep': night,
    'load': t == null
        ? null
        : {
            'soFar': (t.loadSoFar * 10).round() / 10,
            'room': room == null ? null : (room * 10).round() / 10,
          },
    'sessions': [
      for (final d in due)
        {
          'id': d.session.id,
          'name': d.session.name,
          'program': d.program.name,
          'at': scheduleOf(d.session).at,
          'done': d.doneToday != null,
        },
    ],
  };
}

/// Stages at 5-minute steps, one letter each (w, l, d, r): the stage most of
/// the step was in.
String widgetStages(SleepStages st) {
  final per = (300 / st.epochSec).round().clamp(1, 1 << 20);
  final out = StringBuffer();
  for (var i = 0; i < st.epochs.length; i += per) {
    final counts = List.filled(Stage.values.length, 0);
    for (final e in st.epochs.skip(i).take(per)) {
      counts[e.index]++;
    }
    var best = 0;
    for (var k = 1; k < counts.length; k++) {
      if (counts[k] > counts[best]) best = k;
    }
    out.write('wldr'[best]);
  }
  return out.toString();
}

double _at(TankToday t, double level, DateTime at) {
  final v = reserveAtWithNaps(
    morning: level,
    wake: t.wake.millisecondsSinceEpoch ~/ 1000,
    at: at.millisecondsSinceEpoch ~/ 1000,
    lastSleepHours: t.lastSleepHours,
    loadSoFar: t.loadSoFar,
    naps: t.naps,
  );
  return (v * 10).round() / 10;
}
