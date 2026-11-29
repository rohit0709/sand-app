part of 'activity_tab.dart';

/// Monday to Sunday: done ticks, planned rings, each with its usual cost.
class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.week, required this.past});
  final _WeekData week;
  final bool past;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final w = week;
    final ti = w.plan.todayIndex;
    final biggest = w.costs.values.fold<double>(0, math.max);
    final usual = w.usual;
    final band = usual == null ? null : usual / 7 * 0.8;
    final rows = <Widget>[];
    for (var i = 0; i < 7; i++) {
      final date = DateTime(w.monday.year, w.monday.month, w.monday.day + i);
      final due = w.sessions[i];
      final label = SizedBox(
        width: 36,
        child: Text(
          '${_dayNames[i].substring(0, 3)}\n${date.day}',
          style: SandType.footnote.copyWith(color: !past && i == ti ? c.text : c.textTertiary, height: 1.25),
        ),
      );
      final Widget body;
      if (due.isEmpty) {
        body = Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text('Rest', style: SandType.subhead.copyWith(color: c.textTertiary)),
        );
      } else {
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final d in due) _row(context, d, i, ti, biggest, band, date)],
        );
      }
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : Gap.s4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [label, const SizedBox(width: Gap.s12), Expanded(child: body)]),
        ),
      );
    }
    return SandCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows));
  }

  /// "Move to…": the next seven days from today, the session's own day left out.
  Future<void> _move(BuildContext context, DueSession d, DateTime date) async {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    final now = appNow();
    final today = DateTime(now.year, now.month, now.day);
    // A session already moved keeps its change on the day it was first due.
    final from = d.movedFrom == null ? date : parseDay(d.movedFrom!);
    final days = [
      for (var k = 0; k < 7; k++) DateTime(today.year, today.month, today.day + k),
    ].where((x) => x != date).toList();
    final picked = await showSandSheet<DateTime>(
      context,
      (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Move ${d.session.name} to…', style: SandType.title.copyWith(color: c.text)),
          const SizedBox(height: Gap.s16),
          Wrap(spacing: Gap.s8, runSpacing: Gap.s8, children: [
            for (final x in days)
              Choice(
                x == today ? 'Today' : '${_dayNames[x.weekday - 1].substring(0, 3)} ${x.day}',
                selected: false,
                onTap: () => Navigator.of(sheet).pop(x),
              ),
          ]),
        ],
      ),
    );
    if (picked == null) return;
    await changePlan(db, d, from, PlanAction.move, to: picked);
  }

  Widget _row(BuildContext context, DueSession d, int day, int ti, double biggest, double? band, DateTime date) {
    final c = context.signal;
    final done = d.doneToday;
    final missed = done == null && (past || day < ti);
    final cost = week.costs[d.session.id];
    final easy = cost != null && band != null && cost < band;
    final Widget mark = done != null
        ? SandIcon(SandIcons.done, size: 22, color: c.positive)
        : CustomPaint(
            size: const Size(22, 22),
            painter: _RingPainter(missed || easy ? c.hairlineStrong : c.strain),
          );
    return SandPress(
      onTap: done != null ? () => openPage(context, sessionPage(done)) : (past ? null : () => startPlanned(context, d)),
      // Long press: move a session still to do to another day.
      onLongPress: done != null || past ? null : () => _move(context, d, date),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          children: [
            mark,
            const SizedBox(width: Gap.s12),
            Expanded(
              child: Text(
                d.movedFrom == null ? d.session.name : '${d.session.name} · moved',
                style: SandType.subhead.copyWith(color: missed ? c.textTertiary : c.text),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (done == null && cost != null && biggest > 0) ...[
              const SizedBox(width: Gap.s12),
              SizedBox(
                width: 48,
                height: 6,
                child: Stack(
                  children: [
                    Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: c.hairline, borderRadius: BorderRadius.circular(3)))),
                    FractionallySizedBox(
                      widthFactor: (cost / biggest).clamp(0.08, 1.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: missed ? c.hairlineStrong : c.strain, borderRadius: BorderRadius.circular(3)),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75;
    final path = Path()..addOval(Rect.fromLTWH(1, 1, size.width - 2, size.height - 2));
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 6) {
        canvas.drawPath(m.extractPath(d, math.min(d + 3.5, m.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.color != color;
}
