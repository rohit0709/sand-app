part of 'sand_day.dart';

// ---------------------------------------------------------------------------
// Agenda
// ---------------------------------------------------------------------------

enum AgendaChip { refill, cost, record, plan }

/// One line of your day: time, a tile for the kind of thing, what it is, and
/// a chip with what it did or will cost. Things to come are drawn lighter.
class AgendaRow extends StatelessWidget {
  const AgendaRow({
    super.key,
    required this.time,
    required this.icon,
    required this.tint,
    required this.title,
    this.detail,
    this.chip,
    this.chipKind = AgendaChip.refill,
    this.toCome = false,
    this.onTap,
  });
  final String time;
  final IconData icon;
  final Color tint;
  final String title;
  final String? detail;
  final String? chip;
  final AgendaChip chipKind;
  final bool toCome;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final (chipFg, chipBg) = switch (chipKind) {
      AgendaChip.refill => (c.sand, c.surfaceRaised),
      AgendaChip.cost => (c.load, c.surfaceRaised),
      AgendaChip.record => (c.positive, c.positive.withValues(alpha: 0.12)),
      AgendaChip.plan => (c.textTertiary, Colors.transparent),
    };
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.s8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 40,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(time, style: SandType.footnote.copyWith(color: toCome ? c.textTertiary : c.textSecondary)),
              ),
            ),
            const SizedBox(width: Gap.s8),
            _IconTile(icon: icon, tint: tint, dashed: toCome),
            const SizedBox(width: Gap.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: toCome
                        ? SandType.subhead.copyWith(color: c.textSecondary)
                        : SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500),
                  ),
                  if (detail != null) Text(detail!, style: SandType.footnote.copyWith(color: c.textTertiary)),
                ],
              ),
            ),
            if (chip != null) ...[
              const SizedBox(width: Gap.s8),
              Flexible(
                flex: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
                  decoration: BoxDecoration(color: chipBg, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    chip!,
                    style: SandType.footnote.copyWith(color: chipFg, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return onTap == null ? row : SandPress(onTap: onTap, child: row);
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.tint, required this.dashed});
  final IconData icon;
  final Color tint;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final color = dashed ? tint.withValues(alpha: 0.7) : tint;
    return CustomPaint(
      painter: dashed ? _DashedTilePainter(color) : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: dashed ? null : tint.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: SandIcon(icon, size: 17, color: color),
      ),
    );
  }
}

class _DashedTilePainter extends CustomPainter {
  _DashedTilePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)).deflate(0.75);
    final path = Path()..addRRect(rect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 6) {
        canvas.drawPath(m.extractPath(d, math.min(d + 3, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedTilePainter o) => o.color != color;
}

/// Where the day is now: the time, a capsule, a line to the edge.
class NowRow extends StatelessWidget {
  const NowRow({super.key, required this.time, this.label = 'Now'});
  final String time;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                time,
                style: SandType.footnote.copyWith(color: c.sand, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          const SizedBox(width: Gap.s8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 10),
            decoration: BoxDecoration(color: c.sand, borderRadius: BorderRadius.circular(10)),
            child: Text(
              label,
              style: SandType.footnote.copyWith(color: c.surface, fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: Gap.s8),
          Expanded(child: Container(height: 1, color: c.hairlineStrong)),
        ],
      ),
    );
  }
}

/// A row that asks something ("Did you walk at 12:40?") with its answers
/// under the text.
class AgendaQuestion extends StatelessWidget {
  const AgendaQuestion({
    super.key,
    required this.time,
    required this.icon,
    required this.tint,
    required this.title,
    this.detail,
    this.chip,
    this.chipKind = AgendaChip.refill,
    required this.onYes,
    required this.onOther,
  });
  final String time;
  final IconData icon;
  final Color tint;
  final String title;
  final String? detail;
  final String? chip;
  final AgendaChip chipKind;
  final VoidCallback onYes;
  final VoidCallback onOther;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    Widget button(String label, VoidCallback onTap) => Expanded(
      child: SandPress(
        onTap: onTap,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: Gap.s8),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(12)),
          // A narrow phone shrinks the words rather than touching the edge.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500),
            ),
          ),
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // The card bleeds 12 pt past the agenda's padding on each side.
        Positioned(
          left: -12,
          right: -12,
          top: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(color: c.canvas, borderRadius: BorderRadius.circular(16)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AgendaRow(
                time: time,
                icon: icon,
                tint: tint,
                title: title,
                detail: detail,
                chip: chip,
                chipKind: chipKind,
              ),
              Padding(
                // Under the text: past the time column, the tile and their gaps.
                padding: const EdgeInsets.only(left: 40 + Gap.s8 + 32 + Gap.s12),
                child: Row(
                  children: [
                    button('Yes', onYes),
                    const SizedBox(width: Gap.s8),
                    button('Something else', onOther),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Show 3 more": a quiet row at the end of the agenda.
class AgendaMore extends StatelessWidget {
  const AgendaMore({super.key, required this.text, this.onTap});
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandPress(
      onTap: onTap,
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            const SizedBox(width: 40 + Gap.s8),
            Expanded(
              child: Text(
                text,
                style: SandType.subhead.copyWith(color: c.sand),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SandIcon(SandIcons.expand, size: 16, color: c.sand),
          ],
        ),
      ),
    );
  }
}

/// "Your day" and its rows on one card.
class DayAgenda extends StatelessWidget {
  const DayAgenda({super.key, required this.children, this.note, this.noteColor, this.onShare});
  final List<Widget> children;

  /// A share mark after the note: the whole day as a picture.
  final VoidCallback? onShare;

  /// The right-hand note over the card ("2 of 4 done").
  final String? note;
  final Color? noteColor;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.s4, vertical: Gap.s8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text('Your day', style: SandType.headline.copyWith(color: c.text)),
              ),
              if (note != null)
                Flexible(
                  fit: onShare == null ? FlexFit.loose : FlexFit.tight,
                  child: Text(
                    note!,
                    style: SandType.footnote.copyWith(color: noteColor ?? c.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // With the share mark, the note sits against it.
                    textAlign: onShare == null ? null : TextAlign.right,
                  ),
                ),
              if (onShare != null)
                Semantics(
                  button: true,
                  label: 'Share your day',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onShare,
                    child: Padding(
                      padding: const EdgeInsets.only(left: Gap.s12),
                      child: Transform.translate(
                        offset: const Offset(0, 3),
                        child: SandIcon(SandIcons.share, size: 18, color: c.textSecondary),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        _Surface(
          padding: 0,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.s8, horizontal: Gap.s16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Moments row
// ---------------------------------------------------------------------------

/// One moment of the day in [DayMoments]: when, what, and what it did.
class DayStop {
  const DayStop({
    required this.at,
    required this.time,
    required this.title,
    this.effect,
    this.effectColor,
    this.toCome = false,
    this.ask = false,
    this.onTap,
  });
  final DateTime at;
  final String time;
  final String title;
  final String? effect;
  final Color? effectColor;

  /// Still to come: dashed, not filled.
  final bool toCome;

  /// Needs naming: the title in the Load hue.
  final bool ask;
  final VoidCallback? onTap;
}

/// Your day as one row of moments, scrolled to the one [selected] (the
/// moment the window shows). Sits inside [DayAgenda].
class DayMoments extends StatefulWidget {
  const DayMoments({super.key, required this.moments, required this.selected});
  final List<DayStop> moments;
  final int selected;

  @override
  State<DayMoments> createState() => _DayMomentsState();
}

class _DayMomentsState extends State<DayMoments> {
  final _row = ScrollController();
  final _keys = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(jump: true));
  }

  @override
  void didUpdateWidget(DayMoments old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void dispose() {
    _row.dispose();
    super.dispose();
  }

  void _reveal({bool jump = false}) {
    final ctx = _keys[widget.selected]?.currentContext;
    if (!mounted || ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.5,
      duration: jump || Motion.still(context) ? Duration.zero : Motion.base,
      curve: Motion.settle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SingleChildScrollView(
      controller: _row,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: Gap.s8),
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, m) in widget.moments.indexed) ...[
            if (i > 0) const SizedBox(width: Gap.s8),
            KeyedSubtree(
              key: _keys.putIfAbsent(i, GlobalKey.new),
              child: _MomentChip(moment: m, selected: i == widget.selected, c: c),
            ),
          ],
        ],
      ),
    );
  }
}

class _MomentChip extends StatelessWidget {
  const _MomentChip({required this.moment, required this.selected, required this.c});
  final DayStop moment;
  final bool selected;
  final SignalColors c;

  @override
  Widget build(BuildContext context) {
    final m = moment;
    final edge = selected ? c.reserveHigh : (m.toCome ? c.hairlineStrong : Colors.transparent);
    return Semantics(
      button: m.onTap != null,
      selected: selected,
      label: '${m.time}, ${m.title}${m.effect == null ? '' : ', ${m.effect}'}',
      excludeSemantics: true,
      child: SandPress(
        onTap: m.onTap,
        child: AnimatedContainer(
          duration: Motion.still(context) ? Duration.zero : Motion.quick,
          constraints: const BoxConstraints(minWidth: 104),
          padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
          decoration: ShapeDecoration(
            color: selected ? c.surface : (m.toCome ? Colors.transparent : c.surfaceRaised),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: edge, width: 1.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(m.time, style: SandType.footnote.copyWith(color: c.textTertiary, fontSize: 11.5)),
              const SizedBox(height: 2),
              Text(
                m.title,
                maxLines: 1,
                style: SandType.subhead.copyWith(color: m.ask ? c.load : (m.toCome ? c.textSecondary : c.text), fontWeight: FontWeight.w500),
              ),
              if (m.effect != null) ...[
                const SizedBox(height: 2),
                Text(m.effect!, style: SandType.footnote.copyWith(color: m.effectColor ?? c.textSecondary, fontWeight: FontWeight.w600)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
