part of 'sand_ui.dart';

enum SandButtonKind { primary, tinted, text }

/// Buttons: primary is filled in the tab hue (one per screen), tinted is a
/// 14 % fill, text is the hue alone.
class SandButton extends StatelessWidget {
  const SandButton(
    this.label, {
    super.key,
    required this.color,
    this.icon,
    this.onTap,
    this.kind = SandButtonKind.primary,
    this.height = 52,
    this.expand = true,
    this.feel,
    this.foreground,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final VoidCallback? onTap;
  final SandButtonKind kind;
  final double height;
  final bool expand;

  /// `Feel.commit` when the press saves or starts something.
  final VoidCallback? feel;

  /// A primary button's label colour where the page canvas is not under it
  /// (on the window, whose ink can be light on a light page).
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final fg = switch (kind) {
      SandButtonKind.primary => foreground ?? c.canvas,
      _ => color,
    };
    final bg = switch (kind) {
      SandButtonKind.primary => color,
      SandButtonKind.tinted => color.withValues(alpha: 0.14),
      SandButtonKind.text => Colors.transparent,
    };
    final small = height < 44;
    return SandPress(
      onTap: onTap,
      feel: feel,
      child: Container(
        height: height,
        width: expand ? double.infinity : null,
        padding: EdgeInsets.symmetric(horizontal: small ? Gap.s16 : Gap.s24),
        decoration: ShapeDecoration(
          color: bg,
          shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(small ? height : 28)),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[SandIcon(icon, size: small ? 15 : 18, color: fg), const SizedBox(width: Gap.s8)],
            // In a narrow card a long label shortens instead of overflowing.
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (small ? SandType.subhead : SandType.headline).copyWith(color: fg, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round 44 pt control for the header.
class SandHeaderButton extends StatelessWidget {
  const SandHeaderButton(this.icon, {super.key, this.onTap, this.filled, this.onLongPress});
  final IconData icon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Filled in this colour (the +); otherwise a plain icon.
  final Color? filled;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandPress(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: 44,
        height: 44,
        decoration: filled == null ? null : BoxDecoration(color: filled, shape: BoxShape.circle),
        child: SandIcon(icon, size: 22, color: filled == null ? c.textSecondary : c.canvas),
      ),
    );
  }
}

/// Pressed feedback: down to [scale] at 75 % opacity in `tap`, back on `base`.
/// A haptic only when given a [feel], since opening something is not a choice.
class SandPress extends StatefulWidget {
  const SandPress({super.key, required this.child, this.onTap, this.onLongPress, this.feel, this.scale = Motion.press});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// `Feel.choose` or `Feel.commit`, when the tap decides something.
  final VoidCallback? feel;

  /// `Motion.press`, or `Motion.pressCard` for a whole card.
  final double scale;

  @override
  State<SandPress> createState() => _SandPressState();
}

class _SandPressState extends State<SandPress> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null && widget.onLongPress == null) return widget.child;
    final d = _down ? Motion.tap : Motion.base;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              widget.feel?.call();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              Feel.start();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        duration: d,
        curve: Motion.settle,
        scale: _down && !Motion.still(context) ? widget.scale : 1,
        child: AnimatedOpacity(duration: d, curve: Motion.settle, opacity: _down ? 0.75 : 1, child: widget.child),
      ),
    );
  }
}

/// The app's glass, on the tab bar and everything that floats beside it.
BoxDecoration sandGlass(SignalColors c, {double? radius}) {
  final dark = c.brightness == Brightness.dark;
  return BoxDecoration(
    color: dark ? c.surfaceRaised.withValues(alpha: 0.72) : Colors.white.withValues(alpha: 0.72),
    shape: radius == null ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: radius == null ? null : BorderRadius.circular(radius),
    border: Border.all(color: (dark ? Colors.white : Colors.black).withValues(alpha: dark ? 0.12 : 0.06), width: 0.5),
  );
}

/// The one elevation (system.md), under whatever floats on the glass.
List<BoxShadow> sandGlassShadow(SignalColors c) => [
  BoxShadow(
    color: Colors.black.withValues(alpha: c.brightness == Brightness.dark ? 0.45 : 0.12),
    blurRadius: 24,
    offset: const Offset(0, 8),
  ),
];

/// The floating glass tab bar (iOS 26 style): a capsule over the content.
class SandTabBar extends StatelessWidget {
  const SandTabBar({super.key, required this.items, required this.index, required this.onSelect, this.compact = false, this.trailing});
  final List<(String, TabGlyph, Tone)> items;
  final int index;
  final ValueChanged<int> onSelect;

  /// While scrolling down the bar slims to icons only, so more of the
  /// screen shows; it returns when scrolling up or at the top.
  final bool compact;

  /// Drawn beside the capsule (the `AddButton`), which narrows to make room.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final d = Motion.still(context) ? Duration.zero : Motion.base;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // The page fades out under the bar, so nothing reads beside it.
        Positioned(
          left: 0,
          right: 0,
          top: -Gap.s24,
          bottom: 0,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.canvas.withValues(alpha: 0), c.canvas],
                  stops: const [0, 0.55],
                ),
              ),
            ),
          ),
        ),
        AnimatedPadding(
          duration: d,
          curve: Motion.move,
          padding: EdgeInsets.fromLTRB(compact ? 56 : Gap.margin, 0, compact ? 56 : Gap.margin, math.max(bottom - 6, Gap.s16)),
          child: Row(
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(32), boxShadow: sandGlassShadow(c)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: AnimatedContainer(
                        duration: d,
                        curve: Motion.move,
                        height: compact ? 48 : 64,
                        decoration: sandGlass(c, radius: 32),
                        child: Stack(
                          children: [
                            // The selection: one lens that glides between the tabs.
                            Positioned.fill(
                              child: AnimatedAlign(
                                duration: d,
                                curve: Motion.move,
                                alignment: Alignment(items.length < 2 ? 0 : 2 * index / (items.length - 1) - 1, 0),
                                child: FractionallySizedBox(
                                  widthFactor: 1 / items.length,
                                  heightFactor: 1,
                                  child: Padding(
                                    padding: const EdgeInsets.all(Gap.s4),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: c.text.withValues(alpha: c.brightness == Brightness.dark ? 0.10 : 0.06),
                                        borderRadius: BorderRadius.circular(28),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                for (final (i, (label, icon, tone)) in items.indexed)
                                  Expanded(
                                    child: Semantics(
                                      selected: i == index,
                                      button: true,
                                      label: label,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => onSelect(i),
                                        child: () {
                                          final ink = i == index ? (tone == Tone.data ? c.text : c.tone(tone)) : c.textSecondary;
                                          return Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              AnimatedScale(
                                                duration: d,
                                                curve: Motion.move,
                                                scale: compact ? 0.92 : 1,
                                                child: SandDip(
                                                  active: i == index,
                                                  child: TabGlyphIcon(
                                                    icon,
                                                    color: tone == Tone.data ? c.text : c.tone(tone),
                                                    selected: i == index,
                                                    duration: d,
                                                  ),
                                                ),
                                              ),
                                              // The label folds away while compact.
                                              AnimatedContainer(
                                                duration: d,
                                                curve: Motion.move,
                                                height: compact ? 0 : 16,
                                                alignment: Alignment.bottomCenter,
                                                child: AnimatedOpacity(
                                                  duration: d,
                                                  curve: Motion.move,
                                                  opacity: compact ? 0 : 1,
                                                  child: Text(
                                                    label,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.clip,
                                                    style: SandType.tabLabel.copyWith(color: ink),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        }(),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: Gap.s8), trailing!],
            ],
          ),
        ),
      ],
    );
  }
}
