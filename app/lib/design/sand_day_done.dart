part of 'sand_day.dart';

// ---------------------------------------------------------------------------
// Done
// ---------------------------------------------------------------------------

class DoneRecord {
  const DoneRecord({required this.title, this.detail, this.onTap});
  final String title;
  final String? detail;
  final VoidCallback? onTap;
}

/// A finished session: when, what, four numbers, and a record if it set one.
class DoneCard extends StatelessWidget {
  const DoneCard({
    super.key,
    required this.when,
    this.program,
    required this.title,
    this.stats = const [],
    this.record,
    this.felt,
    this.onTap,
  });
  final String when;
  final String? program;
  final String title;

  /// (label, value, colour), up to four.
  final List<(String, String, Color?)> stats;
  final DoneRecord? record;
  final String? felt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final r = record;
    return _Surface(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SandIcon(SandIcons.done, size: 16, color: c.positive),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  when,
                  style: SandType.footnote.copyWith(color: c.positive, fontWeight: FontWeight.w500),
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
          if (stats.isNotEmpty) ...[
            const SizedBox(height: Gap.s16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (label, value, color) in stats.take(4))
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(value, style: SandType.headline.copyWith(color: color ?? c.text)),
                        ),
                        Text(
                          label,
                          style: SandType.footnote.copyWith(color: c.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          if (r != null) ...[
            const SizedBox(height: Gap.s16),
            SandPress(
              onTap: r.onTap,
              child: Container(
                padding: const EdgeInsets.all(Gap.s12),
                decoration: BoxDecoration(
                  color: c.positive.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: c.positive, borderRadius: BorderRadius.circular(12)),
                      child: SandIcon(SandIcons.best, size: 18, color: c.surface),
                    ),
                    const SizedBox(width: Gap.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.title,
                            style: SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500),
                          ),
                          if (r.detail != null)
                            Text(r.detail!, style: SandType.footnote.copyWith(color: c.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (felt != null) ...[
            const SizedBox(height: Gap.s12),
            Text(felt!, style: SandType.footnote.copyWith(color: c.textSecondary)),
          ],
        ],
      ),
    );
  }
}
