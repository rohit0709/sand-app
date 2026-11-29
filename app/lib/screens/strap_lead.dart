import 'package:flutter/material.dart';

import '../data/clock.dart';
import '../design/sand_icons.dart';
import '../design/sand_strap.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import 'you_words.dart';

/// The strap's lead card, the same on You and at the top of the Strap page so
/// the two never disagree (you-page.md §4). On You the card opens the page
/// ([onTap]); on the page itself it has no chevron and no button.
Widget strapLeadCard(BuildContext context, StrapCardInput input, {VoidCallback? onTap}) {
  final c = context.signal;
  final w = strapCardWords(input, now: appNow());
  final color = switch (w.tone) {
    StrapTone.sand => c.sand,
    StrapTone.warning => c.warning,
    StrapTone.grey => c.textTertiary,
  };
  final folded = onTap == null && w.title == 'Strap';
  return StrapCard(
    ring: BatteryRing(
      size: 64,
      fraction: w.fraction,
      color: color,
      dashed: w.dashed,
      sweep: w.sweep,
      child: w.bolt
          ? SandIcon(SandIcons.charging, size: 22, color: color)
          : (!w.dashed && !w.sweep && w.fraction != null && w.tone != StrapTone.grey
              ? Text('${(w.fraction! * 100).round()}',
                  style: SandType.headline.copyWith(color: c.text, fontFeatures: const [FontFeature.tabularFigures()]))
              : null),
    ),
    // On the page, under its own "Strap" title, the card leads with the state.
    title: folded ? w.line1 : w.title,
    line1: folded ? (w.line2 ?? '') : w.line1,
    line2: folded ? null : w.line2,
    below: w.progress
        ? ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(minHeight: 3, color: c.sand, backgroundColor: c.hairlineStrong),
          )
        : null,
    rim: switch (w.rim) {
      StrapRim.none => null,
      StrapRim.sand => c.sand,
      StrapRim.ember => c.strain,
    },
    action: onTap == null ? null : w.action,
    onAction: onTap,
    onTap: onTap,
  );
}
