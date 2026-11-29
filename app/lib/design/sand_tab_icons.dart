// The tab bar's marks: the orb for Today, a symbol for the rest. A resting tab is
// dim silver; the selected one lights up, in its tab's colour.

import 'package:flutter/material.dart';

import 'components.dart';
import 'sand_icons.dart';
import 'signal.dart';

enum TabGlyph {
  today(null),
  sleep(SandIcons.sleep),
  activity(SandIcons.activity),
  nutrition(SandIcons.meal),
  data(SandIcons.bars);

  const TabGlyph(this.icon);
  final IconData? icon;
}

/// A tab's mark. Going [selected] brings in [color] over [duration].
class TabGlyphIcon extends StatelessWidget {
  const TabGlyphIcon(this.glyph, {super.key, required this.color, this.selected = false, this.duration = Motion.base});
  final TabGlyph glyph;
  final Color color;
  final bool selected;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: selected ? 1 : 0),
      duration: duration,
      curve: Motion.move,
      builder: (context, lit, _) {
        final icon = glyph.icon;
        if (icon == null) {
          return Opacity(opacity: 0.55 + 0.45 * lit, child: const SandOrb(size: 25));
        }
        return Stack(
          alignment: Alignment.center,
          children: [
            Opacity(opacity: 1 - lit, child: SandIcon(icon, size: 24, color: c.textTertiary)),
            Opacity(opacity: lit, child: SandIcon(icon, size: 24, color: color, tinted: color != c.text)),
          ],
        );
      },
    );
  }
}
