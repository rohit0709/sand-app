// The parts of You and the + sheet on made-up data, one page: every Strap card
// state and the sheet's parts, for both themes. Used by the parts' tests and
// for checking on the Simulator; no screen opens it.

import 'package:flutter/material.dart';

import 'sand_add.dart';
import 'sand_icons.dart';
import 'sand_motion_nav.dart' show SandSyncBar;
import 'sand_strap.dart';
import 'sand_tab_icons.dart' show TabGlyph;
import 'sand_ui.dart';
import 'signal.dart';

/// The ten states of you-page.md §4, in its order.
List<StrapCard> strapCardStates(SignalColors c) {
  void tap() {}
  Widget ring(double? f, Color color, {String? pct, IconData? icon, bool dashed = false, bool sweep = false}) => BatteryRing(
    fraction: f,
    color: color,
    size: 64,
    dashed: dashed,
    sweep: sweep,
    child: icon != null
        ? SandIcon(icon, size: 20, color: color)
        : pct == null
        ? null
        : Text(pct, style: SandType.headline.copyWith(color: c.text)),
  );
  return [
    StrapCard(
      ring: ring(null, c.textTertiary, dashed: true),
      title: 'Strap',
      line1: 'No strap yet',
      line2: 'SAND reads a WHOOP 4.0 or 5.0 directly.',
      rim: c.sand,
      action: 'Pair your strap',
      onAction: tap,
    ),
    StrapCard(
      ring: ring(null, c.sand, sweep: true),
      title: 'WHOOP 4.0',
      line1: 'Looking for your strap',
      line2: 'Keep it close and awake: tap it twice.',
      onTap: tap,
    ),
    StrapCard(
      ring: ring(0.64, c.sand, pct: '64 %'),
      title: 'WHOOP 4.0',
      line1: 'On your wrist · synced 08:29',
      line2: 'About 2 d 6 h left',
      onTap: tap,
    ),
    StrapCard(
      ring: ring(0.64, c.sand, pct: '64 %'),
      title: 'WHOOP 4.0',
      line1: 'Off your wrist · synced 08:29',
      line2: 'About 2 d 6 h left',
      onTap: tap,
    ),
    StrapCard(
      ring: ring(0.64, c.sand, icon: SandIcons.charging),
      title: 'WHOOP 4.0',
      line1: 'Charging · 64 %',
      line2: 'Full by about 09:40',
      onTap: tap,
    ),
    StrapCard(
      ring: ring(0.64, c.sand, pct: '64 %'),
      title: 'WHOOP 4.0',
      line1: 'Downloading · 6 of 14 h',
      below: const SandSyncBar(fraction: 6 / 14),
      onTap: tap,
    ),
    StrapCard(
      ring: ring(0.12, c.warning, pct: '12 %'),
      title: 'WHOOP 4.0',
      line1: '12 % · about 3 h left',
      line2: 'Charge it before bed.',
      onTap: tap,
    ),
    StrapCard(
      ring: ring(0.41, c.textTertiary, pct: '41 %'),
      title: 'WHOOP 4.0',
      line1: 'Last seen 14:10',
      line2: "It keeps recording while it's on your wrist. Bring your phone near it.",
      onTap: tap,
    ),
    StrapCard(
      ring: ring(0, c.textTertiary),
      title: 'WHOOP 4.0',
      line1: 'Last seen at 3 % · 08:24 Monday',
      line2: 'Probably flat. Put the battery pack on; it reconnects by itself.',
      rim: c.strain,
      onTap: tap,
    ),
    const StrapCard(
      title: 'Strap',
      line1: 'Connect from the phone app.',
    ),
  ];
}

class YouAddPartsGallery extends StatefulWidget {
  const YouAddPartsGallery({super.key});

  @override
  State<YouAddPartsGallery> createState() => _YouAddPartsGalleryState();
}

class _YouAddPartsGalleryState extends State<YouAddPartsGallery> {
  double _kg = 76.4;
  final _tags = {'Alcohol', 'Late coffee'};
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    void tap() {}
    Widget title(String s) => Padding(
      padding: const EdgeInsets.only(top: Gap.s32, bottom: Gap.s12),
      child: Text(s, style: SandType.headline.copyWith(color: c.text)),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.margin, Gap.s64, Gap.margin, Gap.s64),
      children: [
        Text('You and + parts', style: SandType.largeTitle.copyWith(color: c.text)),
        title('StrapCard'),
        for (final s in strapCardStates(c)) ...[s, const SizedBox(height: Gap.s12)],
        title('BatteryRing'),
        Row(
          children: [
            BatteryRing(fraction: 0.64, color: c.sand, child: SandIcon(SandIcons.you, size: 16, color: c.textSecondary)),
            const SizedBox(width: Gap.s16),
            BatteryRing(fraction: 0.12, color: c.warning, child: SandIcon(SandIcons.you, size: 16, color: c.textSecondary)),
            const SizedBox(width: Gap.s16),
            BatteryRing(color: c.textTertiary, dashed: true),
            const SizedBox(width: Gap.s16),
            BatteryRing(color: c.sand, sweep: true),
          ],
        ),
        title('SandGroup, not divided'),
        SandGroup(
          divided: false,
          children: [
            SandRow(title: 'Body', value: '34 · 178 cm · 76.4 kg', onTap: tap),
            SandRow(title: 'Eating goal', value: 'Maintain', onTap: tap),
            SandRow(title: 'Places', value: 'Gym, academy and 2 more', onTap: tap),
          ],
        ),
        title('AddButton'),
        Row(
          children: [
            AddButton(open: _open, onTap: () => setState(() => _open = !_open)),
            const SizedBox(width: Gap.s16),
            AddButton(open: !_open, onTap: () => setState(() => _open = !_open)),
            const SizedBox(width: Gap.s16),
            AddButton(compact: true, onTap: tap),
          ],
        ),
        title('SandTabBar with AddButton'),
        // The bar at full width, as it sits on a phone.
        SizedBox(
          height: 80,
          child: OverflowBox(
            maxWidth: MediaQuery.sizeOf(context).width,
            child: SandTabBar(
              items: const [
                ('Today', TabGlyph.today, Tone.today),
                ('Sleep', TabGlyph.sleep, Tone.sleep),
                ('Activity', TabGlyph.activity, Tone.activity),
                ('Nutrition', TabGlyph.nutrition, Tone.nutrition),
                ('Data', TabGlyph.data, Tone.data),
              ],
              index: 3,
              onSelect: (_) {},
              trailing: AddButton(onTap: tap),
            ),
          ),
        ),
        title('SuggestionCard'),
        SuggestionCard(
          icon: SandIcons.start,
          tint: c.strain,
          title: 'Upper A · 18:00',
          detail: '6 exercises · about 22 pts',
          action: 'Start',
          onAction: tap,
        ),
        const SizedBox(height: Gap.s12),
        SuggestionCard(
          icon: SandIcons.start,
          tint: c.strain,
          title: 'Back to Upper A · 24 min',
          action: 'Open',
          onAction: tap,
          rim: true,
        ),
        title('AddTile'),
        Row(
          children: [
            Expanded(child: AddTile(icon: SandIcons.start, hue: c.strain, title: 'Session', line: 'Upper A planned', onTap: tap)),
            const SizedBox(width: Gap.s12),
            Expanded(child: AddTile(icon: SandIcons.bodyWeight, hue: c.recovery, title: 'Weight', line: '76.4 kg · Tue', onTap: tap)),
          ],
        ),
        const SizedBox(height: Gap.s12),
        Row(
          children: [
            Expanded(child: AddTile(icon: SandIcons.edit, hue: c.sand, title: 'Note', line: 'Alcohol, late coffee', onTap: tap)),
            const SizedBox(width: Gap.s12),
            Expanded(child: AddTile(icon: SandIcons.earlier, hue: c.strain, title: 'Done earlier', line: 'Strap off?', onTap: tap)),
          ],
        ),
        title('WeightRuler'),
        Text('${_kg.toStringAsFixed(1)} kg', style: SandType.title.copyWith(color: c.text), textAlign: TextAlign.center),
        const SizedBox(height: Gap.s8),
        WeightRuler(kg: _kg, onChanged: (v) => setState(() => _kg = v)),
        title('TagChips'),
        TagChips(
          tags: const ['Sick', 'Injured', 'Alcohol', 'Late coffee', 'Late big meal', 'Travel', 'Stressed'],
          selected: _tags,
          onToggle: (t) => setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t)),
        ),
      ],
    );
  }
}
