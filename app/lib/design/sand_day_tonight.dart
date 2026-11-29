part of 'sand_day.dart';

// ---------------------------------------------------------------------------
// Tonight
// ---------------------------------------------------------------------------

/// Tonight's plan: bed time, the night on one line, what makes up the need,
/// and where tomorrow's Reserve should start. One widget for Sleep and Today.
/// [TonightCard.late] is the same card when the bedtime is past or within the
/// hour: no clock time, the need only (data-gaps-and-notifications.md §3.2).
class TonightCard extends StatelessWidget {
  const TonightCard({
    super.key,
    required DateTime this.inBed,
    required DateTime this.windDown,
    required DateTime this.asleep,
    required DateTime this.wake,
    required this.need,
    this.parts = const [],
    this.tomorrow,
    this.showHeader = true,
    this.onTap,
  });

  const TonightCard.late({super.key, required this.need, this.onTap})
      : inBed = null,
        windDown = null,
        asleep = null,
        wake = null,
        parts = const [],
        tomorrow = null,
        showHeader = true;

  final DateTime? inBed;
  final DateTime? windDown;
  final DateTime? asleep;
  final DateTime? wake;

  /// "7 h 50 m of sleep".
  final String need;

  /// (label, "+ 20 m").
  final List<(String, String)> parts;

  /// "58–72".
  final String? tomorrow;
  final bool showHeader;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    if (inBed == null) {
      return _Surface(
        rim: c.sleep,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.rich(
              TextSpan(text: 'Sleep ', children: [TextSpan(text: 'as soon as you can', style: TextStyle(color: c.sleep))]),
              style: SandType.title.copyWith(color: c.text),
            ),
            const SizedBox(height: Gap.s4),
            Text(need, style: SandType.subhead.copyWith(color: c.textSecondary)),
          ],
        ),
      );
    }
    return _Surface(
      rim: c.sleep,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  flex: 2,
                  child: Text.rich(
                    TextSpan(text: 'In bed by ', children: [TextSpan(text: _hhmm(inBed!), style: TextStyle(color: c.sleep))]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SandType.title.copyWith(color: c.text),
                  ),
                ),
                const SizedBox(width: Gap.s8),
                Expanded(
                  child: Text(
                    need,
                    textAlign: TextAlign.right,
                    style: SandType.footnote.copyWith(color: c.textSecondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Gap.s16),
          ],
          TonightLine(windDown: windDown!, inBed: inBed!, asleep: asleep!, wake: wake!),
          if (parts.isNotEmpty) ...[
            const SizedBox(height: Gap.s12),
            const _Hairline(),
            const SizedBox(height: Gap.s8),
            for (final (label, value) in parts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(label, style: SandType.subhead.copyWith(color: c.textSecondary)),
                    ),
                    Text(value, style: SandType.subhead.copyWith(color: c.text)),
                  ],
                ),
              ),
          ],
          if (tomorrow != null) ...[
            const SizedBox(height: Gap.s8),
            const _Hairline(),
            const SizedBox(height: Gap.s12),
            Row(
              children: [
                Expanded(
                  child: Text('Tomorrow, if you do', style: SandType.subhead.copyWith(color: c.textSecondary)),
                ),
                Text(tomorrow!, style: SandType.headline.copyWith(color: c.reserveHigh)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
