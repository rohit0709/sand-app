part of 'sand_ui.dart';

/// The answer: a sentence (lead words bright, the rest secondary), the one
/// big number, and one line of context.
class SandHero extends StatelessWidget {
  const SandHero({
    super.key,
    required this.lead,
    this.rest,
    this.value,
    this.valueColor,
    this.label,
    this.context,
    this.onTap,
    this.trailing,
  });

  final String lead;
  final String? rest;
  final String? value;
  final Color? valueColor;

  /// Beside the number ("asleep", "Reserve now").
  final String? label;

  /// One line under it.
  final String? context;
  final VoidCallback? onTap;

  /// Under the context line, e.g. a status line about the strap.
  final Widget? trailing;

  @override
  Widget build(BuildContext ctx) {
    final c = ctx.signal;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: Gap.s32),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: lead, style: TextStyle(color: c.text)),
            if (rest != null) TextSpan(text: ' $rest', style: TextStyle(color: c.textSecondary)),
          ]),
          style: SandType.title,
        ),
        if (value != null) ...[
          const SizedBox(height: Gap.s16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SandCountText(value!, id: 'hero ${label ?? ''}', style: SandType.display.copyWith(color: valueColor ?? c.text)),
                ),
              ),
              if (label != null) ...[
                const SizedBox(width: Gap.s12),
                Text(label!, style: SandType.subhead.copyWith(color: c.textSecondary)),
              ],
            ],
          ),
        ],
        if (context != null) ...[
          const SizedBox(height: Gap.s8),
          Text(context!, style: SandType.subhead.copyWith(color: c.textSecondary)),
        ],
        ?trailing,
      ],
    );
    return onTap == null ? body : SandPress(onTap: onTap, scale: Motion.pressCard, child: body);
  }
}

/// A section title, with an optional link on the right in the tab hue.
class SandSectionTitle extends StatelessWidget {
  const SandSectionTitle(this.title, {super.key, this.link, this.onLink, this.tone, this.top = Gap.s48});
  final String title;
  final String? link;
  final VoidCallback? onLink;
  final Tone? tone;
  final double top;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: Gap.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(title, style: SandType.headline.copyWith(color: c.text))),
          if (link != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onLink,
              child: Text(link!, style: SandType.subhead.copyWith(color: tone == null ? c.textSecondary : c.tone(tone!))),
            ),
        ],
      ),
    );
  }
}

/// A grouped surface holding rows, separated by inset hairlines; or, when not
/// [divided], by 16 pt of space alone.
class SandGroup extends StatelessWidget {
  const SandGroup({super.key, required this.children, this.rim, this.divided = true});
  final List<Widget> children;

  /// A rim of light along the top edge: the screen's one actionable object.
  final Color? rim;

  /// Hairlines between the rows. Settings pages turn them off.
  final bool divided;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: c.surface,
        shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(48)),
        shadows: c.cardShadows(rim: rim),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: Gap.s16, vertical: divided ? Gap.s4 : Gap.s8),
        child: _RowSpacing(
          tight: !divided,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, w) in children.indexed) ...[
                if (i > 0 && divided) Container(height: 0.5, color: c.hairline),
                w,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// In an undivided group a row's own padding is the 16 pt between rows.
class _RowSpacing extends InheritedWidget {
  const _RowSpacing({required this.tight, required super.child});
  final bool tight;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_RowSpacing>()?.tight ?? false;

  @override
  bool updateShouldNotify(_RowSpacing old) => tight != old.tight;
}

/// A surface card for one object: the action card (rim-lit) or a feed card.
class SandCard extends StatelessWidget {
  const SandCard({super.key, required this.child, this.rim, this.onTap, this.padding = Gap.s16, this.tint});
  final Widget child;
  final Color? rim;
  final VoidCallback? onTap;
  final double padding;

  /// A tinted fill instead of the surface (banners).
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final card = Container(
      decoration: ShapeDecoration(
        color: tint ?? c.surface,
        shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(48)),
        shadows: c.cardShadows(rim: rim),
      ),
      padding: EdgeInsets.all(padding),
      child: child,
    );
    return onTap == null ? card : SandPress(onTap: onTap, scale: Motion.pressCard, child: card);
  }
}

/// One row in a group: optional leading icon, title and a second line, a
/// value with a note under it, and a chevron when it opens something.
class SandRow extends StatelessWidget {
  const SandRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.value,
    this.valueNote,
    this.valueColor,
    this.noteColor,
    this.trailing,
    this.onTap,
    this.titleColor,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final String? value;
  final String? valueNote;
  final Color? valueColor;
  final Color? noteColor;

  /// Replaces the value column (a button, a strip).
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final tight = _RowSpacing.of(context);
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: tight ? 40 : 56),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: tight ? Gap.s8 : Gap.s12),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: Gap.s12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: SandType.body.copyWith(color: titleColor ?? c.text)),
                  if (subtitle != null)
                    Text(subtitle!, style: SandType.footnote.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
            ?trailing,
            if (value != null)
              // At most half the row, so a long note wraps instead of
              // pushing the row off the screen; the title keeps the rest. A
              // settings row's short title leaves its value more.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * (tight ? 0.62 : 0.42)),
                child: Padding(
                  padding: const EdgeInsets.only(left: Gap.s12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(value!, textAlign: TextAlign.end, style: SandType.body.copyWith(color: valueColor ?? c.text)),
                      if (valueNote != null)
                        Text(valueNote!,
                            textAlign: TextAlign.end,
                            style: SandType.footnote.copyWith(color: noteColor ?? c.textTertiary)),
                    ],
                  ),
                ),
              ),
            if (onTap != null) ...[
              const SizedBox(width: Gap.s8),
              SandIcon(SandIcons.forward, size: 18, color: c.textTertiary),
            ],
          ],
        ),
      ),
    );
    return onTap == null ? row : SandPress(onTap: onTap, child: row);
  }
}

/// A 32 pt circle holding an icon, tinted with its colour.
class SandIconDot extends StatelessWidget {
  const SandIconDot(this.icon, {super.key, required this.color, this.muted = false});
  final IconData icon;
  final Color color;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: muted ? c.surfaceRaised : color.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: SandIcon(icon, size: 17, color: muted ? c.textSecondary : color),
    );
  }
}

/// A small tile: label, number, one picture, one note. Three sit in a row.
class SandTile extends StatelessWidget {
  const SandTile({super.key, required this.label, required this.value, this.unit, this.picture, this.note, this.onTap});
  final String label;
  final String value;
  final String? unit;
  final Widget? picture;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandCard(
      padding: Gap.s12,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: SandType.footnote.copyWith(color: c.textSecondary)),
          const SizedBox(height: Gap.s4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: value),
                if (unit != null) TextSpan(text: ' $unit', style: SandType.footnote.copyWith(color: c.textSecondary)),
              ]),
              style: SandType.title.copyWith(color: c.text),
            ),
          ),
          const SizedBox(height: Gap.s12),
          SizedBox(height: 16, width: double.infinity, child: picture),
          if (note != null) ...[
            const SizedBox(height: Gap.s4),
            Text(note!, maxLines: 1, overflow: TextOverflow.ellipsis, style: SandType.footnote.copyWith(color: c.textTertiary)),
          ],
        ],
      ),
    );
  }
}
