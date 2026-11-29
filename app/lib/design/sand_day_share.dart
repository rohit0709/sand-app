import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import 'components.dart' show SandOrb;
import 'sand_day.dart';
import 'sand_icons.dart';
import 'sand_motion_nav.dart';
import 'sand_tide.dart';
import 'sand_ui.dart';
import 'signal.dart';

/// Your day as one picture to post: the window at that moment, Reserve on
/// the sky, then every moment of the day in order (spec
/// `docs/design/your-day-tide.md`, "Sharing your day").
class DayShareCard extends StatelessWidget {
  const DayShareCard({
    super.key,
    required this.scene,
    required this.date,
    required this.rows,
    this.value,
    this.label,
    this.word,
    this.note,
  });

  /// Drawn [width] wide: the scene's sun and moon are placed for it.
  static const width = 360.0;

  /// The horizon in the card, and where the list starts.
  static const _horizon = 168.0;
  static const _window = 292.0;

  final TideScene scene;
  final String date;
  final List<Widget> rows;
  final String? value;
  final String? label;
  final String? word;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final s = scene;
    return MediaQuery(
      // The picture never follows the reader's text size.
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Container(
        width: width,
        color: c.canvas,
        child: Stack(
          children: [
            Positioned(
              top: -(Tide.above + Tide.horizon - _horizon),
              left: 0,
              right: 0,
              height: TideBeach.height,
              child: TideBeach(scene: s),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: _window,
                  child: TideInk(
                    scene: s,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Gap.margin,
                        Gap.s24,
                        Gap.margin,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            date,
                            style: SandType.footnote.copyWith(color: s.ink2),
                          ),
                          if (value != null) ...[
                            const SizedBox(height: Gap.s8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  value!,
                                  style: SandType.display.copyWith(
                                    color: s.ink,
                                    fontWeight: FontWeight.w300,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(width: Gap.s12),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: Gap.s4,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (label != null)
                                        Text(
                                          label!,
                                          style: SandType.footnote.copyWith(
                                            color: s.ink2,
                                          ),
                                        ),
                                      if (word != null)
                                        Text(
                                          word!,
                                          style: SandType.subhead.copyWith(
                                            color: s.reserve,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.margin),
                  child: DayAgenda(note: note, children: rows),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Gap.margin,
                    Gap.s24,
                    Gap.margin,
                    Gap.s24,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SandOrb(size: 14),
                      const SizedBox(width: Gap.s8),
                      Text(
                        'SAND',
                        style: SignalType.wordmark(
                          12,
                        ).copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The sheet: the picture as it will be shared, and Share.
Future<void> showDayShare(BuildContext context, DayShareCard card) =>
    showSandSheetRoute<void>(context, (_) => _DayShareSheet(card: card));

class _DayShareSheet extends StatefulWidget {
  const _DayShareSheet({required this.card});
  final DayShareCard card;

  @override
  State<_DayShareSheet> createState() => _DayShareSheetState();
}

class _DayShareSheetState extends State<_DayShareSheet> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final box =
          _key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (box == null) return;
      final image = await box.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (png == null || !mounted) return;
      final origin = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              png.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'sand-day.png',
            ),
          ],
          sharePositionOrigin: origin == null
              ? null
              : origin.localToGlobal(Offset.zero) & origin.size,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final m = MediaQuery.of(context);
    // The route already puts this in a SandSheet.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Share your day',
          style: SandType.headline.copyWith(color: c.text),
        ),
        const SizedBox(height: Gap.s16),
        // The whole picture, scaled to fit.
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: m.size.height * 0.62),
            child: FittedBox(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.lg),
                child: RepaintBoundary(key: _key, child: widget.card),
              ),
            ),
          ),
        ),
        const SizedBox(height: Gap.s16),
        SandButton(
          _busy ? 'Making the picture' : 'Share',
          color: c.text,
          icon: SandIcons.share,
          onTap: _busy ? null : _share,
        ),
      ],
    );
  }
}
