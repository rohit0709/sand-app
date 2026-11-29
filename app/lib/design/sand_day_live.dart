part of 'sand_day.dart';

// ---------------------------------------------------------------------------
// Live session
// ---------------------------------------------------------------------------

class LiveSet {
  const LiveSet({
    required this.exercise,
    required this.setLabel,
    required this.target,
    this.isRecord = false,
    required this.setsDone,
    required this.setsTotal,
  });
  final String exercise;

  /// "set 3 of 4".
  final String setLabel;

  /// "100 kg × 5".
  final String target;
  final bool isRecord;
  final int setsDone;
  final int setsTotal;
}

/// The session in progress: heart rate now, the set you are on and the rest
/// left, and a way into the full session.
class LiveSessionCard extends StatelessWidget {
  const LiveSessionCard({
    super.key,
    required this.elapsed,
    this.program,
    required this.title,
    this.hr,
    this.hrWord,
    this.hrCurve = const [],
    this.set,
    this.restLeft,
    this.onSetDone,
    required this.onOpen,
    this.loadLine,
  });
  final String elapsed;
  final String? program;
  final String title;
  final int? hr;
  final String? hrWord;

  /// One value per 15 s, newest last.
  final List<double> hrCurve;
  final LiveSet? set;
  final Duration? restLeft;
  final VoidCallback? onSetDone;
  final VoidCallback onOpen;
  final String? loadLine;

  static String clock(Duration d) {
    final s = math.max(0, d.inSeconds);
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final s = set;
    return _Surface(
      rim: c.strain,
      radius: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  elapsed,
                  style: SandType.footnote.copyWith(color: c.strain, fontWeight: FontWeight.w500),
                ),
              ),
              if (program != null)
                Flexible(
                  child: Text(
                    program!,
                    style: SandType.footnote.copyWith(color: c.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          const SizedBox(height: Gap.s4),
          Text(title, style: SandType.title.copyWith(color: c.text)),
          if (hr != null) ...[
            const SizedBox(height: Gap.s12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  flex: 0,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('$hr', style: SandType.display.copyWith(color: c.heart)),
                  ),
                ),
                const SizedBox(width: Gap.s8),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      hrWord == null ? 'bpm now' : 'bpm now, $hrWord',
                      style: SandType.footnote.copyWith(color: c.textSecondary),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (hrCurve.length > 1) ...[
            const SizedBox(height: Gap.s8),
            SizedBox(
              height: 56,
              child: CustomPaint(painter: _CurvePainter(hrCurve, c.heart), size: Size.infinite),
            ),
          ],
          if (s != null) ...[
            const SizedBox(height: Gap.s16),
            _SetPanel(set: s, restLeft: restLeft, onSetDone: onSetDone),
          ],
          const SizedBox(height: Gap.s12),
          Row(
            children: [
              Expanded(
                child: Text(loadLine ?? '', style: SandType.footnote.copyWith(color: c.textSecondary)),
              ),
              Flexible(
                flex: 0,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SandButton(
                    'Open session',
                    color: c.strain,
                    kind: SandButtonKind.text,
                    height: 36,
                    expand: false,
                    onTap: onOpen,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SetPanel extends StatelessWidget {
  const _SetPanel({required this.set, this.restLeft, this.onSetDone});
  final LiveSet set;
  final Duration? restLeft;
  final VoidCallback? onSetDone;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Container(
      padding: const EdgeInsets.all(Gap.s16),
      decoration: BoxDecoration(color: c.canvas, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  set.exercise,
                  style: SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500),
                ),
              ),
              Text(set.setLabel, style: SandType.footnote.copyWith(color: c.textSecondary)),
            ],
          ),
          const SizedBox(height: Gap.s4),
          Text(set.target, style: SandType.title.copyWith(color: c.text)),
          if (set.isRecord)
            Text(
              'a record if you get it',
              style: SandType.footnote.copyWith(color: c.positive, fontWeight: FontWeight.w500),
            ),
          const SizedBox(height: Gap.s12),
          Row(
            children: [
              for (var i = 0; i < set.setsTotal; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: i < set.setsDone ? c.strain : c.hairlineStrong,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Gap.s16),
          Builder(
            builder: (context) {
              final rest = restLeft == null
                  ? null
                  : Container(
                      padding: const EdgeInsets.symmetric(horizontal: Gap.s12, vertical: Gap.s8),
                      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(LiveSessionCard.clock(restLeft!), style: SandType.headline.copyWith(color: c.text)),
                          Text('rest left', style: SandType.footnote.copyWith(color: c.textSecondary)),
                        ],
                      ),
                    );
              final done = SandButton('Set done', color: c.strain, height: 48, onTap: onSetDone);
              // Large text: the two no longer fit side by side.
              if (MediaQuery.textScalerOf(context).scale(1) > 1.2) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (rest != null) ...[rest, const SizedBox(height: Gap.s8)],
                    done,
                  ],
                );
              }
              return Row(
                children: [
                  if (rest != null) ...[rest, const SizedBox(width: Gap.s12)],
                  Expanded(child: done),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Heart rate over the session: a line with a soft fill, newest at the right.
class _CurvePainter extends CustomPainter {
  _CurvePainter(this.values, this.color);
  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce(math.min), hi = values.reduce(math.max);
    final span = math.max(1.0, hi - lo);
    Offset p(int i) =>
        Offset(i / (values.length - 1) * size.width, size.height - 4 - (values[i] - lo) / span * (size.height - 8));
    final line = Path()..moveTo(p(0).dx, p(0).dy);
    for (var i = 1; i < values.length; i++) {
      line.lineTo(p(i).dx, p(i).dy);
    }
    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(p(values.length - 1), 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CurvePainter o) => o.values != values || o.color != color;
}
