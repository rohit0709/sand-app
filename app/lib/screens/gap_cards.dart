import 'package:flutter/material.dart';

import '../data/database.dart' show AppScope;
import '../data/gaps.dart';
import '../design/sand_gaps.dart';
import 'gap_words.dart' show gapSpans;
import '../design/sand_ui.dart';
import '../design/signal.dart';

/// What the Strap page's "Last seen" lead says (§3.7), shared with the Strap
/// card on Today. [gap] decides "probably flat" (and so the advice).
({String when, String state, String advice, bool urgent}) lastSeenWords(StrapContact c, GapState gap, DateTime now) {
  final bits = <String>[
    if (c.pct != null) 'At ${c.pct!.round()} %',
    if (c.worn != null) c.worn! ? 'on your wrist' : 'off your wrist',
    if (c.charging != null) c.charging! ? 'charging' : 'not charging',
  ];
  final flat = gap is ProbablyFlat;
  return (
    when: gapTime(c.at, now: now),
    state: bits.isEmpty ? '' : _sentence(bits),
    advice: flat
        ? 'Probably flat. Put the battery pack on; it reconnects by itself.'
        : 'Bring your phone near it. If SAND was closed, it reconnects now that it is open.',
    urgent: flat || now.difference(c.at) >= kNotSeenAfter,
  );
}

String _sentence(List<String> bits) {
  final s = bits.join(', ');
  return '${s[0].toUpperCase()}${s.substring(1)}.';
}

/// The plain card on Today when the strap is probably flat or not seen
/// (§3.2): the Strap page's lead in two lines, with "Open Strap".
class StrapCard extends StatelessWidget {
  const StrapCard({super.key, required this.contact, required this.gap, required this.now, required this.onOpen});
  final StrapContact contact;
  final GapState gap;
  final DateTime now;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final w = lastSeenWords(contact, gap, now);
    return SandCard(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Last seen ${w.when}', style: SandType.headline.copyWith(color: c.text)),
          const SizedBox(height: Gap.s4),
          Text(w.advice, style: SandType.subhead.copyWith(color: w.urgent ? c.strain : c.textSecondary)),
          const SizedBox(height: Gap.s12),
          Align(
            alignment: Alignment.centerLeft,
            child: SandButton('Open Strap', color: c.sand, kind: SandButtonKind.tinted, expand: false, onTap: onOpen),
          ),
        ],
      ),
    );
  }
}

/// Said under Tonight until SAND has learned the need (§3.2).
const usingDefaultNeed = 'Using 8 h until SAND learns your need';

/// Loads the gaps between [from] and [to] and hands the ones a chart draws to
/// [builder] (empty until loaded). [min]: 30 min on a daytime strip, 10 min on
/// a night.
class GapSpans extends StatefulWidget {
  const GapSpans({super.key, required this.from, required this.to, required this.builder, this.min = const Duration(minutes: 30)});
  final DateTime from;
  final DateTime to;
  final Duration min;
  final Widget Function(List<GapSpan> gaps) builder;

  @override
  State<GapSpans> createState() => _GapSpansState();
}

class _GapSpansState extends State<GapSpans> {
  List<StrapGap> _gaps = const [];
  String? _for;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final key = '${widget.from}|${widget.to}';
    if (_for == key) return;
    _for = key;
    AppScope.dbOf(context).gapsBetween(widget.from, widget.to).then((g) {
      if (mounted && _for == key) setState(() => _gaps = g);
    });
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(gapSpans(_gaps, from: widget.from, to: widget.to, min: widget.min));
}
