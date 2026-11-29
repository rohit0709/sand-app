part of 'sand_ui.dart';

/// What a sync shows in the header's second line.
class SyncLine {
  const SyncLine(this.text, {this.fraction, this.running = false, this.failed = false});

  /// "Syncing · 6 of 14 h", "Synced just now", or why it failed.
  final String text;

  /// How far along; null while there is no figure yet.
  final double? fraction;

  /// Still going: shows the thin bar.
  final bool running;

  /// Turns the line ember.
  final bool failed;
}

/// A tab's header: the period it shows ("Monday 19 October") with a chevron,
/// a small line under it, and trailing buttons. Tapping the title drops
/// [dropDown] (a week strip, range chips) under the row; tapping again, a
/// pick inside it ([closeOf]), or scrolling the page away closes it.
class PeriodHeader extends StatefulWidget {
  const PeriodHeader({
    super.key,
    required this.title,
    this.line,
    this.lineColor,
    this.actions = const [],
    this.dropDown,
    this.latestLabel,
    this.onLatest,
    this.syncLine,
    this.onLineTap,
    this.onOpenChanged,
  });

  final String title;
  final String? line;
  final Color? lineColor;
  final List<Widget> actions;

  /// The picker shown under the header while it is open.
  final Widget? dropDown;

  /// Shown at the right of the title while a past period is shown.
  final String? latestLabel;
  final VoidCallback? onLatest;

  /// While a sync has something to say: replaces [line] and drives the thin
  /// bar under the header (motion.md §5.9).
  final SyncLine? syncLine;

  /// Tapping the second line, whichever text it shows (the Strap page, on
  /// Today). The title still opens [dropDown]. Without it the whole block
  /// opens [dropDown], as it always has.
  final VoidCallback? onLineTap;

  /// Told when [dropDown] opens or closes, for a page whose content under
  /// the header must make room (Today's verdict on its window).
  final ValueChanged<bool>? onOpenChanged;

  /// Closes the nearest header from inside its [dropDown].
  static void closeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_PeriodHeaderScope>()?.close();

  @override
  State<PeriodHeader> createState() => _PeriodHeaderState();
}

class _PeriodHeaderState extends State<PeriodHeader> {
  bool _open = false;
  bool _lineDown = false;

  void _press(bool down) {
    if (_lineDown != down && mounted) setState(() => _lineDown = down);
  }

  /// A tap target for the second line: dims the line while held.
  Widget _lineTarget({Widget? child}) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: widget.onLineTap,
        child: child,
      );

  void _set(bool open) {
    if (_open == open || !mounted) return;
    setState(() => _open = open);
    widget.onOpenChanged?.call(open);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final scroll = context.dependOnInheritedWidgetOfExactType<_PageScroll>()?.notifier?.value ?? 0;
    if (_open && scroll > 80) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _set(false));
    }
    final still = Motion.still(context);
    final dur = still ? Duration.zero : Motion.base;
    final turn = still ? Duration.zero : Motion.quick;
    final sync = widget.syncLine;
    final line = sync?.text ?? widget.line;
    final latest = widget.latestLabel != null && widget.onLatest != null;
    final show = _open && widget.dropDown != null;
    final lineTap = line != null && widget.onLineTap != null;
    final titleRow = Row(mainAxisSize: MainAxisSize.min, children: [
      Flexible(
        child: Text(widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SandType.headline.copyWith(color: c.text)),
      ),
      const SizedBox(width: Gap.s4),
      AnimatedRotation(
        turns: _open ? 0.5 : 0,
        duration: turn,
        curve: Motion.settle,
        child: SandIcon(SandIcons.expand, size: 16, color: c.textSecondary),
      ),
    ]);
    final lineText = line == null
        ? null
        : SandValueSwitch(
            value: line,
            child: Text(line,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SandType.footnote.copyWith(
                    color: sync?.failed ?? false ? c.strain : widget.lineColor ?? c.textSecondary)),
          );
    Widget titleBlock(Widget child) => Semantics(
          button: true,
          expanded: _open,
          label: '${widget.title}, show the week',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.dropDown == null ? null : () => _set(!_open),
            child: child,
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: lineTap
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(padding: const EdgeInsets.only(top: Gap.s4 + 2), child: titleBlock(titleRow)),
                            Semantics(
                              button: true,
                              label: line,
                              excludeSemantics: true,
                              child: _lineTarget(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: Gap.s4 + 2),
                                  child: AnimatedOpacity(
                                    duration: turn,
                                    opacity: _lineDown ? 0.55 : 1,
                                    child: lineText,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : titleBlock(Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [titleRow, ?lineText],
                        )),
                ),
              ),
              if (latest)
                SandPress(
                  onTap: widget.onLatest,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.s8, vertical: Gap.s8),
                    child: Text(widget.latestLabel!,
                        style: SandType.footnote.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500)),
                  ),
                ),
              for (final (i, a) in widget.actions.indexed) ...[
                if (i > 0 || latest) const SizedBox(width: Gap.s8),
                a,
              ],
            ],
          ),
        ),
        // Under Reduce Motion the week just appears: an AnimatedSize with no
        // duration re-dirties itself mid-layout.
        _grow(
          still,
          dur,
          show
              ? _PeriodHeaderScope(
                  close: () => _set(false),
                  child: Padding(
                    padding: const EdgeInsets.only(top: Gap.s16),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: dur,
                      curve: Motion.settle,
                      builder: (context, v, child) => Opacity(opacity: v, child: child),
                      child: widget.dropDown!,
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        // Room between the header and the tab's sentence (redesign spec §1).
        // The sync bar sits in it, so the page doesn't move when it comes.
        SizedBox(
          height: Gap.s24,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // A line is 18 pt tall. This room under it, across the part of
              // the row a line takes, makes the target 48 pt. Not while the
              // week is open: then this room is under the week.
              if (lineTap && !show)
                ExcludeSemantics(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 2 / 3,
                    heightFactor: 1,
                    child: _lineTarget(),
                  ),
                ),
              ValueListenableBuilder<bool>(
                valueListenable: SandPull.syncing,
                builder: (context, pulling, _) => pulling || (sync?.running ?? false)
                    ? IgnorePointer(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(top: Gap.s4),
                            child: SandSyncBar(fraction: sync?.fraction),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Widget _grow(bool still, Duration dur, Widget child) => still
    ? child
    : AnimatedSize(duration: dur, curve: Motion.settle, alignment: Alignment.topCenter, child: child);

class _PeriodHeaderScope extends InheritedWidget {
  const _PeriodHeaderScope({required this.close, required super.child});
  final VoidCallback close;

  @override
  bool updateShouldNotify(_PeriodHeaderScope old) => false;
}
