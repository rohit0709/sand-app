import 'package:flutter/material.dart';

import 'components.dart' show BackLink;
import 'sand_ui.dart';
import 'signal.dart';
import 'sand_icons.dart';

/// A live screen (a session under way, a map to draw on): the whole screen on
/// the canvas, no tab title. With [sky], that hue's sky behind the top.
class SandLivePage extends StatelessWidget {
  const SandLivePage({super.key, required this.child, this.sky, this.bottom = true});
  final Widget child;
  final Color? sky;

  /// Keep the content clear of the home indicator.
  final bool bottom;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Scaffold(
      backgroundColor: c.canvas,
      body: Stack(
        children: [
          if (sky != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.paddingOf(context).top + 400,
              child: IgnorePointer(child: CustomPaint(painter: SkyPainter(c.skyFor(sky!), c.canvas, c.brightness))),
            ),
          SafeArea(bottom: bottom, child: child),
        ],
      ),
    );
  }
}

/// The top of a live screen: back, what is running with one line under it,
/// and [trailing] (Finish).
class SandLiveBar extends StatelessWidget {
  const SandLiveBar({super.key, required this.title, this.line, this.trailing});
  final String title;

  /// Footnote-sized: elapsed time, heart rate.
  final Widget? line;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          const BackLink(''),
          const SizedBox(width: Gap.s8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SandType.subhead.copyWith(color: c.text, fontWeight: FontWeight.w500),
                ),
                if (line != null)
                  DefaultTextStyle(
                    style: SandType.footnote.copyWith(color: c.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: line!,
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A text field in a sheet: body text on the raised surface, no outline.
class SandField extends StatelessWidget {
  const SandField({
    super.key,
    required this.controller,
    this.hint,
    this.color,
    this.autofocus = false,
    this.onSubmitted,
    this.onChanged,
    this.capitalise = true,
    this.words = false,
    this.icon,
    this.keyboard,
  });
  final TextEditingController controller;
  final String? hint;

  /// The cursor; the page's hue.
  final Color? color;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool capitalise;

  /// Capitalise each word (a name) instead of the sentence.
  final bool words;

  /// Leading, in `textTertiary` (search).
  final IconData? icon;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return TextField(
      controller: controller,
      autofocus: autofocus,
      onSubmitted: onSubmitted,
      onChanged: onChanged,
      keyboardType: keyboard,
      textInputAction: onSubmitted == null ? null : TextInputAction.done,
      textCapitalization: !capitalise
          ? TextCapitalization.none
          : (words ? TextCapitalization.words : TextCapitalization.sentences),
      style: SandType.body.copyWith(color: c.text),
      cursorColor: color ?? c.sand,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: SandType.body.copyWith(color: c.textTertiary),
        prefixIcon: icon == null ? null : SandIcon(icon, size: 18, color: c.textTertiary),
        isDense: true,
        filled: true,
        fillColor: c.surfaceRaised,
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.s16, vertical: Gap.s12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }
}
