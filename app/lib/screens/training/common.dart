import 'package:flutter/material.dart';
import '../../design/sand_motion_nav.dart' show showSandSheetRoute;

import '../../design/sand_icons.dart';
import '../../design/signal.dart';
import '../../design/sand_live.dart' show SandField;
import '../../design/sand_ui.dart';

/// Sport icons, shared by training screens.
IconData sportIcon(String sport) => switch (sport) {
      'lift' => SandIcons.lift,
      'bjj' => SandIcons.bjj,
      'run' => SandIcons.run,
      'walk' => SandIcons.walk,
      'ride' => SandIcons.ride,
      'swim' => SandIcons.swim,
      'football' => SandIcons.football,
      'mobility' => SandIcons.mobility,
      _ => SandIcons.activity,
    };

/// A quiet card row: icon, title, note, chevron.
class LinkRow extends StatelessWidget {
  const LinkRow({super.key, required this.icon, required this.title, this.note, this.onTap, this.trailing, this.color});
  final IconData icon;
  final String title;
  final String? note;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.s8),
      child: SandCard(
        onTap: onTap,
        padding: Gap.s12,
        child: Row(
          children: [
            SandIconDot(icon, color: color ?? c.strain),
            const SizedBox(width: Gap.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SandType.body.copyWith(color: c.text)),
                  if (note != null)
                    Text(note!, maxLines: 2, overflow: TextOverflow.ellipsis, style: SandType.footnote.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
            trailing ?? (onTap == null ? const SizedBox.shrink() : SandIcon(SandIcons.forward, size: 18, color: c.textTertiary)),
          ],
        ),
      ),
    );
  }
}

/// A − value + stepper for numbers in forms and set rows.
class NumStepper extends StatelessWidget {
  const NumStepper({super.key, required this.value, required this.onChanged, this.step = 1, this.min = 0, this.format, this.width = 64});
  final double? value;
  final ValueChanged<double> onChanged;
  final double step;
  final double min;
  final String Function(double)? format;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final v = value ?? 0;
    String f(double x) => format?.call(x) ?? (x % 1 == 0 ? x.toStringAsFixed(0) : x.toStringAsFixed(1));
    Widget btn(IconData i, double d) => SandPress(
          onTap: () => onChanged((v + d).clamp(min, 100000).toDouble()),
          feel: Feel.choose,
          child: Padding(padding: const EdgeInsets.all(Gap.s8), child: SandIcon(i, size: 14, color: c.textSecondary)),
        );
    return Container(
      decoration: ShapeDecoration(
        color: c.surfaceRaised,
        shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(SandIcons.remove, -step),
          SizedBox(
            width: width - 28,
            child: Text(value == null ? '–' : f(v),
                textAlign: TextAlign.center,
                style: SandType.body.copyWith(color: c.text, fontFeatures: const [FontFeature.tabularFigures()])),
          ),
          btn(SandIcons.add, step),
        ],
      ),
    );
  }
}

/// The screen's one primary button: a full-width `SandButton` in sand.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, required this.onPressed, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) =>
      SandButton(label, color: context.signal.sand, icon: icon, feel: Feel.commit, onTap: onPressed);
}

/// A small chip that can be selected.
class Choice extends StatelessWidget {
  const Choice(this.label, {super.key, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandPress(
      onTap: onTap,
      feel: Feel.choose,
      child: AnimatedContainer(
        duration: Motion.still(context) ? Duration.zero : Motion.quick,
        padding: const EdgeInsets.symmetric(horizontal: Gap.s12, vertical: Gap.s8),
        decoration: BoxDecoration(
          color: selected ? c.sand.withValues(alpha: 0.14) : c.surfaceRaised,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? c.sand : Colors.transparent, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              SandIcon(icon, size: 13, color: selected ? c.sand : c.textSecondary),
              const SizedBox(width: Gap.s4),
            ],
            Text(label, style: SandType.footnote.copyWith(color: selected ? c.text : c.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// A labelled text field in the app's style.
class Field extends StatelessWidget {
  const Field({super.key, required this.controller, required this.hint, this.label, this.onChanged, this.keyboard});
  final TextEditingController controller;
  final String hint;
  final String? label;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: SandType.footnote.copyWith(color: c.textSecondary)),
          const SizedBox(height: Gap.s4),
        ],
        SandField(controller: controller, hint: hint, onChanged: onChanged, keyboard: keyboard),
      ],
    );
  }
}

/// Opens a bottom sheet in the app's style: it follows the finger and sits
/// above the tab bar (motion.md §5.4).
Future<T?> showSandSheet<T>(BuildContext context, Widget Function(BuildContext) builder, {bool padded = true}) =>
    showSandSheetRoute<T>(context, builder, padded: padded);
