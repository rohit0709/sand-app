// What the + sheet is built from (docs/design/add-sheet.md §3, §5): the +
// itself, the four tiles, the one suggestion, the weight ruler and the tags.

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart' show SpringSimulation;

import 'sand_parts.dart' show CompactRow;
import 'sand_ui.dart';
import 'signal.dart';
import 'sand_icons.dart';

/// The glass circle beside the tab bar, 56 pt, 48 when [compact]: a sand +
/// that turns 45° to × while the sheet is [open], on the page spring.
class AddButton extends StatefulWidget {
  const AddButton({super.key, this.open = false, this.compact = false, required this.onTap, this.onLongPress});
  final bool open;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  State<AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<AddButton> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, value: widget.open ? 1 : 0);

  @override
  void didUpdateWidget(AddButton old) {
    super.didUpdateWidget(old);
    if (old.open == widget.open) return;
    final to = widget.open ? 1.0 : 0.0;
    if (Motion.still(context)) {
      _turn.animateTo(to, duration: const Duration(milliseconds: 200), curve: Curves.linear);
    } else {
      _turn.animateWith(SpringSimulation(Motion.page, _turn.value, to, 0, snapToEnd: true));
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final still = Motion.still(context);
    final size = widget.compact ? 48.0 : 56.0;
    final glyph = SandIcon(SandIcons.add, size: 24, color: c.sand);
    return Semantics(
      button: true,
      label: widget.open ? 'Close' : 'Add',
      excludeSemantics: true,
      child: SandPress(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedContainer(
          duration: still ? Duration.zero : Motion.base,
          curve: Motion.move,
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: sandGlassShadow(c)),
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: DecoratedBox(
                decoration: sandGlass(c),
                child: Center(
                  child: AnimatedBuilder(
                    animation: _turn,
                    builder: (context, _) => still
                        // Under Reduce Motion the × fades in over the +.
                        ? Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(opacity: 1 - _turn.value, child: glyph),
                              Opacity(opacity: _turn.value, child: Transform.rotate(angle: 0.7854, child: glyph)),
                            ],
                          )
                        : Transform.rotate(angle: 0.7854 * _turn.value, child: glyph),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One of the sheet's four fixed tiles: the item's icon in its [hue], its name
/// and one live line.
class AddTile extends StatelessWidget {
  const AddTile({super.key, required this.icon, required this.hue, required this.title, required this.line, required this.onTap});
  final IconData icon;
  final Color hue;
  final String title;
  final String line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Semantics(
      button: true,
      label: '$title, $line',
      excludeSemantics: true,
      child: SandCard(
        onTap: onTap,
        padding: Gap.s12,
        tint: c.surfaceRaised,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SandIcon(icon, size: 18, color: hue),
              const SizedBox(height: Gap.s4),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: SandType.headline.copyWith(color: c.text)),
              Text(line, maxLines: 1, overflow: TextOverflow.ellipsis, style: SandType.footnote.copyWith(color: c.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The one thing most likely now: a [CompactRow] with its action at the end.
/// The whole card does the action. [rim] for a session already open.
class SuggestionCard extends StatelessWidget {
  const SuggestionCard({
    super.key,
    required this.icon,
    required this.tint,
    required this.title,
    this.detail,
    required this.action,
    required this.onAction,
    this.rim = false,
  });
  final IconData icon;
  final Color tint;
  final String title;
  final String? detail;
  final String action;
  final VoidCallback onAction;
  final bool rim;

  @override
  Widget build(BuildContext context) => CompactRow(
    icon: icon,
    tint: tint,
    title: title,
    detail: detail,
    rim: rim,
    onTap: onAction,
    trailing: Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.s12, vertical: 6),
      decoration: ShapeDecoration(
        color: tint.withValues(alpha: 0.14),
        shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(32)),
      ),
      child: Text(action, style: SandType.subhead.copyWith(color: tint, fontWeight: FontWeight.w500)),
    ),
  );
}

/// A ruler you pull sideways to set a weight: ticks every 0.1 kg, longer and
/// labelled every 1 kg, the centre line in sage. A selection haptic per
/// 0.1 kg, a light one per whole kg; on release it settles on the nearest
/// tick, taking the finger's speed. VoiceOver adjusts it by 0.1 kg.
class WeightRuler extends StatefulWidget {
  const WeightRuler({super.key, required this.kg, required this.onChanged, this.min = 20, this.max = 250});
  final double kg;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;

  /// Points between two ticks.
  static const tickGap = 10.0;

  @override
  State<WeightRuler> createState() => _WeightRulerState();
}

class _WeightRulerState extends State<WeightRuler> with SingleTickerProviderStateMixin {
  // Whole tenths, so 0.1 steps stay exact.
  static int _tenths(double kg) => (kg * 10).round();

  late final _at = AnimationController.unbounded(vsync: this, value: widget.kg)..addListener(_tick);
  late int _shown = _tenths(widget.kg);

  double get _low => widget.min;
  double get _high => widget.max;

  bool _following = false; // moving to a value set from outside: no haptics

  void _tick() {
    final t = _tenths(_at.value.clamp(_low, _high));
    if (t == _shown || _following) return;
    _shown = t;
    t % 10 == 0 ? Feel.commit() : Feel.choose();
    widget.onChanged(t / 10);
  }

  @override
  void didUpdateWidget(WeightRuler old) {
    super.didUpdateWidget(old);
    final t = _tenths(widget.kg);
    if (t == _shown) return;
    // The − and + beside the number.
    _shown = t;
    _following = true;
    if (Motion.still(context)) {
      _at.value = widget.kg;
      _following = false;
    } else {
      _at.animateTo(widget.kg, duration: Motion.base, curve: Motion.settle).whenCompleteOrCancel(() => _following = false);
    }
  }

  void _drag(DragUpdateDetails d) {
    _at.value = (_at.value - d.primaryDelta! / (WeightRuler.tickGap * 10)).clamp(_low, _high);
  }

  void _release(DragEndDetails d) {
    final speed = -d.primaryVelocity! / (WeightRuler.tickGap * 10); // kg a second
    final thrown = (_at.value + speed * 0.12).clamp(_low, _high);
    final to = (thrown * 10).round() / 10;
    if (Motion.still(context)) {
      _at.value = to;
    } else {
      _at.animateWith(SpringSimulation(Motion.drag, _at.value, to, speed, snapToEnd: true));
    }
  }

  void _step(int by) {
    final kg = ((_shown + by) / 10).clamp(_low, _high);
    _at.value = kg;
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    String say(int t) => '${(t / 10).toStringAsFixed(1)} kg';
    return Semantics(
      slider: true,
      label: 'Weight',
      value: say(_shown),
      increasedValue: say(_shown + 1),
      decreasedValue: say(_shown - 1),
      onIncrease: () => _step(1),
      onDecrease: () => _step(-1),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragDown: (_) => _at.stop(),
        onHorizontalDragUpdate: _drag,
        onHorizontalDragEnd: _release,
        child: ShaderMask(
          // The ruler runs out of sight at both ends.
          shaderCallback: (r) => const LinearGradient(
            colors: [Color(0x00000000), Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
            stops: [0, 0.2, 0.8, 1],
          ).createShader(r),
          blendMode: BlendMode.dstIn,
          child: SizedBox(
            height: 72,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _at,
              builder: (context, _) => CustomPaint(
                painter: _RulerPainter(
                  at: _at.value,
                  min: _low,
                  max: _high,
                  tick: c.textTertiary,
                  whole: c.textSecondary,
                  centre: c.recovery,
                  label: SandType.footnote.copyWith(color: c.textSecondary),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter({required this.at, required this.min, required this.max, required this.tick, required this.whole, required this.centre, required this.label});
  final double at, min, max;
  final Color tick, whole, centre;
  final TextStyle label;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.width / 2;
    final reach = (mid / WeightRuler.tickGap).ceil();
    final here = (at * 10).round();
    final p = Paint()..strokeCap = StrokeCap.round;
    for (var t = here - reach; t <= here + reach; t++) {
      if (t < min * 10 || t > max * 10) continue;
      final x = mid + (t / 10 - at) * WeightRuler.tickGap * 10;
      final isWhole = t % 10 == 0;
      final tall = isWhole ? 28.0 : (t % 5 == 0 ? 20.0 : 12.0);
      p
        ..color = isWhole ? whole : tick
        ..strokeWidth = isWhole ? 1.5 : 1;
      canvas.drawLine(Offset(x, 0), Offset(x, tall), p);
      if (isWhole) {
        final tp = TextPainter(text: TextSpan(text: '${t ~/ 10}', style: label), textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, 36));
        tp.dispose();
      }
    }
    canvas.drawLine(
      Offset(mid, 0),
      Offset(mid, 32),
      p
        ..color = centre
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_RulerPainter o) => o.at != at || o.tick != tick || o.centre != centre || o.label != label;
}

/// Chips that toggle and save at once. A selected one fills sand at 14 % with
/// a tick.
class TagChips extends StatelessWidget {
  const TagChips({super.key, required this.tags, required this.selected, required this.onToggle});
  final List<String> tags;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final d = Motion.still(context) ? Duration.zero : Motion.quick;
    return Wrap(
      spacing: Gap.s8,
      runSpacing: Gap.s8,
      children: [
        for (final t in tags)
          () {
            final on = selected.contains(t);
            return Semantics(
              button: true,
              selected: on,
              label: t,
              excludeSemantics: true,
              child: SandPress(
                onTap: () => onToggle(t),
                feel: Feel.commit,
                child: AnimatedContainer(
                  duration: d,
                  curve: Motion.move,
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: Gap.s16),
                  decoration: ShapeDecoration(
                    color: on ? c.sand.withValues(alpha: 0.14) : c.surfaceRaised,
                    shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(44)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedSize(
                        duration: d,
                        curve: Motion.settle,
                        child: on
                            ? Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: SandIcon(SandIcons.check, size: 16, color: c.sand),
                              )
                            : const SizedBox.shrink(),
                      ),
                      Text(t, style: SandType.subhead.copyWith(color: on ? c.text : c.textSecondary)),
                    ],
                  ),
                ),
              ),
            );
          }(),
      ],
    );
  }
}
