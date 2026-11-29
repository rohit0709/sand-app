part of 'sand_day.dart';

// ---------------------------------------------------------------------------
// Next
// ---------------------------------------------------------------------------

/// A planned session that has passed without being done.
class MissedSession {
  const MissedSession({required this.title, required this.planned, this.onLater, this.onSkip});
  final String title;

  /// "planned 07:30, not done" is built from this ("07:30").
  final String planned;
  final VoidCallback? onLater;
  final VoidCallback? onSkip;
}

/// The next thing to do: when, the session, what it usually costs against the
/// room left today, and Start. A missed session sits under it.
class NextCard extends StatelessWidget {
  const NextCard({
    super.key,
    required this.when,
    this.program,
    required this.title,
    this.usualCost,
    this.room,
    required this.onStart,
    this.onLongPressStart,
    this.missed,
  });
  final String when;
  final String? program;
  final String title;
  final double? usualCost;
  final double? room;
  final VoidCallback onStart;
  final VoidCallback? onLongPressStart;
  final MissedSession? missed;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final sub = SandType.footnote.copyWith(color: c.textSecondary);
    final cost = usualCost;
    final m = missed;
    return _Surface(
      // White rim in dark; in light the card's shadow already lifts it.
      rim: c.brightness == Brightness.dark ? c.sand : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(when, style: sub)),
              if (program != null)
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(program!, style: sub, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Gap.s4),
          Text(title, style: SandType.title.copyWith(color: c.text)),
          if (cost != null) ...[
            // Without today's room the bar would measure the cost against
            // nothing: the words alone.
            if (room != null) ...[
              const SizedBox(height: Gap.s16),
              _CostBar(cost: cost, room: room),
            ],
            const SizedBox(height: Gap.s8),
            Text(_costLine(cost, room), style: sub),
          ],
          const SizedBox(height: Gap.s16),
          SandPress(
            onLongPress: onLongPressStart,
            child: SandButton('Start', color: c.sand, icon: SandIcons.start, height: 48, onTap: onStart),
          ),
          if (m != null) ...[
            const SizedBox(height: Gap.s16),
            const _Hairline(),
            const SizedBox(height: Gap.s16),
            Text(
              m.title,
              style: SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500),
            ),
            Text('planned ${m.planned}, not done', style: SandType.footnote.copyWith(color: c.textTertiary)),
            if (m.onLater != null || m.onSkip != null) ...[
              const SizedBox(height: Gap.s12),
              Row(
                children: [
                  if (m.onLater != null)
                    Expanded(
                      child: SandButton(
                        'Later',
                        color: c.sand,
                        kind: SandButtonKind.tinted,
                        height: 44,
                        onTap: m.onLater,
                      ),
                    ),
                  if (m.onLater != null && m.onSkip != null) const SizedBox(width: Gap.s8),
                  if (m.onSkip != null)
                    Expanded(
                      child: SandButton(
                        'Skip',
                        color: c.sand,
                        kind: SandButtonKind.tinted,
                        height: 44,
                        onTap: m.onSkip,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  static String _costLine(double cost, double? room) {
    final n = cost.round();
    final pts = n == 1 ? 'pt' : 'pts';
    if (room == null) return 'Usually about $n $pts.';
    final r = room.round();
    if (r <= 0) return 'Usually about $n $pts. Today\'s room is used up.';
    return room >= cost
        ? 'Usually about $n $pts, inside today\'s room of about $r.'
        : 'Usually about $n $pts. About $r of today\'s room is left.';
  }
}

class _CostBar extends StatelessWidget {
  const _CostBar({required this.cost, this.room});
  final double cost;
  final double? room;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final r = room;
    final top = math.max(cost, r ?? 0) * 1.1;
    return SizedBox(
      key: const ValueKey('cost-bar'),
      height: 8,
      child: LayoutBuilder(
        builder: (context, box) {
          double x(double v) => top <= 0 ? 0 : (v / top).clamp(0.0, 1.0) * box.maxWidth;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(color: c.hairline, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              if (r != null && r > cost)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: x(r),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.strain.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: x(cost),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: c.strain, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              if (r != null && r < cost)
                Positioned(
                  key: const ValueKey('room-tick'),
                  left: x(r) - 1,
                  top: -2,
                  bottom: -2,
                  width: 2,
                  child: ColoredBox(color: c.text),
                ),
            ],
          );
        },
      ),
    );
  }
}
