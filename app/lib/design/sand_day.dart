// The shared day parts (docs/design/redesign-2026-10.md §5): what to do next,
// the agenda of your day, what you did, the session in progress, and tonight.
// They take plain values, no database, so Today and Activity share them.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'sand_dashboard.dart';
import 'sand_icons.dart';
import 'sand_ui.dart';
import 'signal.dart';

part 'sand_day_next.dart';
part 'sand_day_agenda.dart';
part 'sand_day_done.dart';
part 'sand_day_live.dart';
part 'sand_day_tonight.dart';

String _hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// A surface with a continuous corner of [radius] and an optional rim light.
class _Surface extends StatelessWidget {
  const _Surface({required this.child, this.rim, this.radius = 24, this.padding = 20, this.onTap});
  final Widget child;
  final Color? rim;
  final double radius;
  final double padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final card = Container(
      decoration: ShapeDecoration(
        color: c.surface,
        shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(radius * 2)),
        shadows: c.cardShadows(rim: rim),
      ),
      padding: EdgeInsets.all(padding),
      child: child,
    );
    return onTap == null ? card : SandPress(onTap: onTap, scale: Motion.pressCard, child: card);
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline();
  @override
  Widget build(BuildContext context) => Container(height: 1, color: context.signal.hairline);
}

