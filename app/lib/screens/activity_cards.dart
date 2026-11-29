part of 'activity_tab.dart';

/// A logged session: when, what, and a picture that depends on the sport.
class _SessionCard extends StatefulWidget {
  const _SessionCard({super.key, required this.session, this.plain = false});
  final TrainingSessionRow session;

  /// Skip the extra reads and show only the basic card (the long list).
  final bool plain;

  @override
  State<_SessionCard> createState() => _SessionCardState();
}

class _Detail {
  _Detail(this.summary, this.hr);
  final SessionSummary summary;

  /// Strap heart rate by second during the session.
  final Map<int, int> hr;
}

class _SessionCardState extends State<_SessionCard> {
  Future<_Detail>? _detail;

  Future<_Detail> _read(AppDatabase db) async {
    final s = widget.session;
    final summary = await sessionSummary(db, s.id);
    final hr = <int, int>{};
    if (s.endUtc != null) {
      for (final r in await db.strapSamplesBetween(s.startUtc, s.endUtc!)) {
        if (r.hr != null && r.hr! > 0) hr[r.tsEpoch] = r.hr!;
      }
    }
    return _Detail(summary, hr);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.plain) return _build(context, null);
    final db = AppScope.dbOf(context);
    _detail ??= _read(db);
    return FutureBuilder<_Detail>(future: _detail, builder: (context, snap) => _build(context, snap.data));
  }

  Widget _build(BuildContext context, _Detail? d) {
    final c = context.signal;
    final s = widget.session;
    final start = DateTime.fromMillisecondsSinceEpoch(s.startUtc * 1000);
    final mins = s.endUtc == null ? null : ((s.endUtc! - s.startUtc) / 60).round();
    Map extra = const {};
    try {
      extra = jsonDecode(s.extra) as Map;
    } catch (_) {}
    final cost = d?.summary.load;
    final Widget? picture = d == null ? null : _picture(context, s, extra, d);
    final head = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_when(start), style: SandType.footnote.copyWith(color: c.textSecondary)),
              const SizedBox(height: 2),
              Row(
                children: [
                  SandIcon(sportIcon(s.sport), size: 16, color: c.strain),
                  const SizedBox(width: Gap.s8),
                  Flexible(
                    child: Text(s.title, style: SandType.headline.copyWith(color: c.text), overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (cost != null)
          Text('−${cost.toStringAsFixed(1)}', style: SandType.subhead.copyWith(color: c.textSecondary))
        else if (d != null && s.endUtc != null)
          Text('not measured', style: SandType.footnote.copyWith(color: c.textTertiary)),
      ],
    );
    if (picture != null) {
      return SandCard(
        onTap: () => openPage(context, sessionPage(s)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [head, const SizedBox(height: Gap.s12), picture],
        ),
      );
    }
    // Run and anything else: three numbers, and the route for GPS sports.
    List<TrackPoint> pts = const [];
    try {
      pts = [for (final p in (extra['track'] as List?) ?? const []) TrackPoint.fromList(p as List)];
    } catch (_) {}
    final track = pts.length > 1 ? cleanTrack(pts) : null;
    final km = track == null || track.dist.isEmpty ? null : track.dist.last / 1000;
    final pace = km == null || km < 0.2 ? null : track!.movingSeconds / km;
    final stats = <(String, String)>[
      if (km != null) (km.toStringAsFixed(km >= 10 ? 1 : 2), 'km'),
      if (pace != null) ('${pace ~/ 60}:${(pace % 60).round().toString().padLeft(2, '0')}', '/km'),
      if (mins != null) ('$mins', 'min') else ('Live', 'now'),
      if (s.rpe != null && km == null) (s.rpe!.round().toString(), 'effort'),
    ];
    final bpm = d?.summary.meanHr;
    return SandCard(
      onTap: () => openPage(context, sessionPage(s)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          const SizedBox(height: Gap.s12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        for (final (v, u) in stats)
                          Padding(
                            padding: const EdgeInsets.only(right: Gap.s16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(v, style: SandType.body.copyWith(color: c.text)),
                                Text(u, style: SandType.footnote.copyWith(color: c.textTertiary)),
                              ],
                            ),
                          ),
                      ],
                    ),
                    if (pace != null && bpm != null) ...[
                      const SizedBox(height: Gap.s8),
                      Text(
                        '${pace ~/ 60}:${(pace % 60).round().toString().padLeft(2, '0')} /km at ${bpm.round()} bpm',
                        style: SandType.footnote.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              if (track != null && track.points.length > 2)
                Container(
                  width: 88,
                  height: 72,
                  decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(14)),
                  child: CustomPaint(
                    painter: RoutePainter([for (final p in track.points) Offset(p.lon, -p.lat)], c.strain, c.text),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// The sport's own picture, or null to use the plain numbers.
  Widget? _picture(BuildContext context, TrainingSessionRow s, Map extra, _Detail d) {
    final c = context.signal;
    final foot = SandType.footnote.copyWith(color: c.textSecondary);
    switch (s.sport) {
      case 'bjj':
        final rounds = [
          for (final r in (extra['rounds'] as List?) ?? const [])
            if (r is Map && r['start'] is int && r['end'] is int) r,
        ];
        if (rounds.isEmpty) return null;
        final means = <double?>[
          for (final r in rounds)
            () {
              final v = [for (var t = r['start'] as int; t < (r['end'] as int); t++) if (d.hr[t] != null) d.hr[t]!];
              return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
            }(),
        ];
        final known = means.whereType<double>().toList();
        final lo = known.isEmpty ? 0.0 : known.reduce(math.min), hi = known.isEmpty ? 1.0 : known.reduce(math.max);
        final drill = ((rounds.first['start'] as int) - s.startUtc).clamp(0, 1 << 30);
        final peak = d.hr.isEmpty ? null : d.hr.values.reduce(math.max);
        final bars = <Widget>[
          if (drill > 0)
            Expanded(flex: 3, child: _Bar(height: 22, color: c.heart.withValues(alpha: 0.22))),
        ];
        for (final (i, m) in means.indexed) {
          if (bars.isNotEmpty) bars.add(const SizedBox(width: Gap.s4));
          if (i > 0) {
            bars
              ..add(Expanded(flex: 1, child: _Bar(height: 6, color: c.hairlineStrong)))
              ..add(const SizedBox(width: Gap.s4));
          }
          final n = m == null || hi == lo ? 0.5 : (m - lo) / (hi - lo);
          bars.add(Expanded(flex: 2, child: _Bar(height: 18 + 34 * n, color: c.heart.withValues(alpha: 0.6 + 0.4 * n))));
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 56, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: bars)),
            const SizedBox(height: Gap.s8),
            Text(
              '${drill ~/ 60} min drilling, then ${rounds.length} ${rounds.length == 1 ? 'round' : 'rounds'}${peak == null ? '' : ' · peak $peak bpm'}',
              style: foot,
            ),
          ],
        );
      case 'swim':
        final laps = _laps(extra);
        if (laps.isEmpty) return null;
        final speeds = [for (final (m, sec) in laps) sec > 0 ? m / sec : 0.0];
        final lo = speeds.reduce(math.min), hi = speeds.reduce(math.max);
        final even = hi > 0 && (hi - lo) / hi < 0.05;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 56,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, v) in speeds.indexed) ...[
                    if (i > 0) const SizedBox(width: Gap.s4),
                    Expanded(
                      child: _Bar(height: hi == lo ? 40 : 14 + 38 * (v - lo) / (hi - lo), color: c.strain.withValues(alpha: 0.85)),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: Gap.s8),
            Text('${laps.length} × ${laps.first.$1.round()} m${even ? ', even' : ''}', style: foot),
          ],
        );
      case 'lift':
        final best = <String, LoggedSet>{};
        for (final x in d.summary.done) {
          final id = x.exerciseId;
          if (id == null) continue;
          final cur = best[id];
          if (cur == null || (x.estimate ?? 0) > (cur.estimate ?? 0)) best[id] = x;
        }
        if (best.isEmpty) return null;
        final top = best.entries.toList()..sort((a, b) => (b.value.estimate ?? 0).compareTo(a.value.estimate ?? 0));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final e in top.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.s4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${d.summary.titleOf(e.value)} ${_kg(e.value.kg)} kg × ${e.value.reps}',
                        style: SandType.subhead.copyWith(color: c.text),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isPr(e.value, d.summary.earlier[e.key] ?? const []))
                      Text('PR', style: SandType.subhead.copyWith(color: c.positive, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
          ],
        );
    }
    return null;
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height, required this.color});
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: Container(
      height: height,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
    ),
  );
}

/// A detected activity that needs no answer: walks, play, a known sport.
class _BoutCard extends StatelessWidget {
  const _BoutCard({required this.bout, required this.tank});
  final LoadBout bout;
  final TankToday tank;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final b = bout;
    return SandCard(
      onTap: () => openPage(context, ActivityScreen(bout: b, tank: tank)),
      child: Row(
        children: [
          SandIconDot(activityIcon(b.activity, b.kind), color: c.strain, muted: !b.isTraining),
          const SizedBox(width: Gap.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.label, style: SandType.body.copyWith(color: c.text)),
                Text(
                  '${_when(b.start)}, ${b.end.difference(b.start).inMinutes} min',
                  style: SandType.footnote.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(b.points.toStringAsFixed(1), style: SandType.body.copyWith(color: c.text)),
              Text('Load', style: SandType.footnote.copyWith(color: c.textTertiary)),
            ],
          ),
        ],
      ),
    );
  }
}

/// A detected activity from an earlier day, read back from the stored day.
class _PastActivityCard extends StatelessWidget {
  const _PastActivityCard({required this.activity});
  final Map<String, Object?> activity;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final a = activity;
    final l = ActivityLabel.byName(a['label'] as String?);
    final start = DateTime.fromMillisecondsSinceEpoch((a['start'] as int) * 1000);
    final mins = (((a['end'] as int) - (a['start'] as int)) / 60).round();
    return SandCard(
      child: Row(
        children: [
          SandIconDot(activityIcon(l, ActivityKind.continuous), color: c.strain, muted: a['training'] != true),
          const SizedBox(width: Gap.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l?.title ?? 'Activity', style: SandType.body.copyWith(color: c.text)),
                Text('${_when(start)}, $mins min', style: SandType.footnote.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(((a['points'] as num?) ?? 0).toStringAsFixed(1), style: SandType.body.copyWith(color: c.text)),
              Text('Load', style: SandType.footnote.copyWith(color: c.textTertiary)),
            ],
          ),
        ],
      ),
    );
  }
}

String _when(DateTime t) {
  final now = appNow();
  final d = DateTime(now.year, now.month, now.day).difference(DateTime(t.year, t.month, t.day)).inDays;
  const w = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  return '${d == 0
      ? 'Today'
      : d == 1
      ? 'Yesterday'
      : w[t.weekday - 1]}, ${hhmm(t)}';
}

/// The route, fitted into its box with the start marked.
class RoutePainter extends CustomPainter {
  RoutePainter(this.pts, this.color, this.start);
  final List<Offset> pts;
  final Color color;

  /// The start dot.
  final Color start;

  @override
  void paint(Canvas canvas, Size size) {
    var minX = pts.first.dx, maxX = minX, minY = pts.first.dy, maxY = minY;
    for (final p in pts) {
      minX = math.min(minX, p.dx);
      maxX = math.max(maxX, p.dx);
      minY = math.min(minY, p.dy);
      maxY = math.max(maxY, p.dy);
    }
    // Longitude degrees shrink with latitude; correct so the shape is true.
    final k = math.cos(-((minY + maxY) / 2) * math.pi / 180);
    final w = (maxX - minX) * k, h = maxY - minY;
    final s = math.min((size.width - 24) / math.max(w, 1e-9), (size.height - 24) / math.max(h, 1e-9));
    final ox = (size.width - w * s) / 2, oy = (size.height - h * s) / 2;
    Offset at(Offset p) => Offset(ox + (p.dx - minX) * k * s, oy + (p.dy - minY) * s);
    final path = Path()..moveTo(at(pts.first).dx, at(pts.first).dy);
    for (final p in pts.skip(1)) {
      path.lineTo(at(p).dx, at(p).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(at(pts.first), 3, Paint()..color = start);
  }

  @override
  bool shouldRepaint(RoutePainter o) => false;
}

/// Every recent activity, logged and detected, newest first.
class _AllActivities extends StatelessWidget {
  const _AllActivities({required this.items});
  final List<Widget> items;

  @override
  Widget build(BuildContext context) => SignalPage(leading: const BackLink(), title: 'Activities', children: items);
}
