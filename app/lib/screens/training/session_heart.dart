import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show kHrMaxSeed, kZoneFloors;
import 'package:store/store.dart' show AppDatabase;

import '../../data/database.dart';
import '../../data/nightly.dart';
import '../../design/sand_charts.dart';
import '../../design/sand_icons.dart';
import '../../design/sand_ui.dart';
import '../../design/signal.dart';

/// What the strap saw during a logged session (backlog 11): heart rate through
/// it with each logged set or round marked, and minutes in each zone.
class SessionHeart extends StatelessWidget {
  const SessionHeart({super.key, required this.start, required this.end, this.ticks = const [], this.what = 'session'});
  final int start;
  final int end;

  /// Moments to mark (when each set or round was logged).
  final List<int> ticks;
  final String what;

  Future<_Heart?> _load(AppDatabase db) async {
    final samples = await db.strapSamplesBetween(start, end + 1);
    final byMin = <int, List<int>>{};
    for (final r in samples) {
      if (r.hr != null && r.hr! > 0) byMin.putIfAbsent(r.tsEpoch ~/ 60, () => []).add(r.hr!);
    }
    if (byMin.length < 3) return null;
    final night = await db.watchRecentNights(limit: 1).first;
    final rest = night.isEmpty ? 60.0 : (StoredNight(night.first).rhr ?? 60.0);
    final keys = byMin.keys.toList()..sort();
    final minutes = [for (final k in keys) (k * 60, byMin[k]!.reduce((a, b) => a + b) / byMin[k]!.length)];
    final zones = List<int>.filled(5, 0);
    for (final (_, hr) in minutes) {
      final x = (hr - rest) / math.max(1, kHrMaxSeed - rest);
      var z = 0;
      for (var i = kZoneFloors.length - 1; i >= 0; i--) {
        if (x >= kZoneFloors[i]) {
          z = i;
          break;
        }
      }
      zones[z]++;
    }
    return _Heart(minutes, zones, rest);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return FutureBuilder<_Heart?>(
      future: _load(AppScope.dbOf(context)),
      builder: (context, snap) {
        final h = snap.data;
        if (h == null) return const SizedBox.shrink();
        final hard = h.zones[3] + h.zones[4];
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ChartLabel('Heart rate through the $what', callout: ticks.isEmpty ? null : 'dots: each set logged'),
          AreaLine(
            points: [for (final m in h.minutes) (m.$1, m.$2)],
            color: c.heart,
            unit: 'bpm',
            mark: AreaMark.highest,
            ticks: ticks,
          ),
          ChartLabel('Time in zones', callout: '$hard min vigorous or harder'),
          ZoneMinutes(minutes: h.zones, rest: h.rest, max: kHrMaxSeed.toDouble()),
        ]);
      },
    );
  }
}

class _Heart {
  _Heart(this.minutes, this.zones, this.rest);
  final List<(int, double)> minutes;
  final List<int> zones;
  final double rest;
}

/// Edit and Delete at the foot of a finished session.
Widget sessionActions(BuildContext context, {required VoidCallback onEdit, required VoidCallback onDelete}) {
  final c = context.signal;
  return SandGroup(children: [
    SandRow(title: 'Edit', leading: SandIconDot(SandIcons.edit, color: c.sand, muted: true), onTap: onEdit),
    SandRow(
      title: 'Delete',
      titleColor: c.warning,
      leading: SandIconDot(SandIcons.delete, color: c.warning, muted: true),
      onTap: onDelete,
    ),
  ]);
}
