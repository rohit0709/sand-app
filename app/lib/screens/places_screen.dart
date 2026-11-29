import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show kPlaceKinds;
import 'package:store/store.dart';

import '../data/database.dart';
import '../data/places.dart';
import '../design/components.dart' show BackLink;
import '../design/sand_add.dart' show TagChips;
import '../design/sand_icons.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import 'training/common.dart' show showSandSheet;
import '../devices/phone_places.dart';
import '../design/sand_live.dart' show SandField;

/// Your places: the ones you named, and the ones you keep returning to that
/// have no name yet. Recognition uses them (docs/metrics/42).
class PlacesScreen extends StatefulWidget {
  const PlacesScreen({super.key});

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  PlacesPermission? _perm;
  List<VisitRow> _visits = const [];

  @override
  void initState() {
    super.initState();
    // The database comes from the tree, which is readable after the first build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final db = AppScope.dbOf(context);
    try {
      await syncVisits(db);
    } catch (_) {}
    final perm = await PhonePlaces.status();
    final visits = await db.allVisits();
    if (!mounted) return;
    setState(() {
      _perm = perm;
      _visits = visits;
    });
  }

  Future<void> _name(double lat, double lon, {PlaceRow? existing}) async {
    final saved = await showSandSheet<(String, String)>(context, (_) => _NameSheet(name: existing?.name, kind: existing?.kind));
    if (saved == null || !mounted) return;
    final db = AppScope.dbOf(context);
    if (existing == null) {
      await db.addPlace(name: saved.$1, kind: saved.$2, lat: lat, lon: lon);
    } else {
      await db.updatePlace(existing.id, name: saved.$1, kind: saved.$2);
    }
    Feel.commit();
  }

  Future<void> _here() async {
    final fix = await PhonePlaces.current();
    if (fix != null && mounted) await _name(fix.lat, fix.lon);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    final perm = _perm;
    final canName = perm == PlacesPermission.always || perm == PlacesPermission.whenInUse;
    return SandPage(
      title: 'Places',
      tone: Tone.today,
      quietSky: true,
      leading: const BackLink(),
      children: [
        Text(
          'Where you are is the strongest clue to what an activity was. Places stay on this phone.',
          style: SandType.subhead.copyWith(color: c.textSecondary),
        ),
        if (perm != null && perm != PlacesPermission.always && perm != PlacesPermission.unavailable) ...[
          const SizedBox(height: Gap.s24),
          SandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  perm == PlacesPermission.denied
                      ? 'Location is off for SAND in Settings.'
                      : perm == PlacesPermission.whenInUse
                          ? 'Allow "Always" so visits are noted in the background.'
                          : 'Turn on places so the visits you make are noted.',
                  style: SandType.body.copyWith(color: c.text),
                ),
                if (perm != PlacesPermission.denied) ...[
                  const SizedBox(height: Gap.s16),
                  SandButton(
                    perm == PlacesPermission.whenInUse ? 'Allow Always' : 'Turn on places',
                    color: c.sand,
                    height: 44,
                    onTap: () async {
                      final p = await PhonePlaces.request();
                      if (mounted) setState(() => _perm = p);
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
        StreamBuilder<List<PlaceRow>>(
          stream: db.watchPlaces(),
          builder: (context, snap) {
            final places = snap.data ?? const <PlaceRow>[];
            final unnamed = unnamedPlaces(_visits, places);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SandSectionTitle(
                  'Your places',
                  top: Gap.s32,
                  link: canName ? 'Name where I am' : null,
                  onLink: _here,
                  tone: Tone.today,
                ),
                if (places.isEmpty)
                  Text('None yet.', style: SandType.subhead.copyWith(color: c.textTertiary))
                else
                  SandGroup(children: [
                    for (final p in places)
                      SandPress(
                        onTap: () => _name(p.lat, p.lon, existing: p),
                        child: SandRow(
                          leading: SandIcon(SandIcons.place, size: 18, color: c.textSecondary),
                          title: p.name,
                          subtitle: kPlaceKindTitles[p.kind] ?? p.kind,
                          trailing: Semantics(
                            button: true,
                            label: 'Remove',
                            child: SandPress(
                              onTap: () => db.deletePlace(p.id),
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: SandIcon(SandIcons.close, size: 16, color: c.textTertiary),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ]),
                if (unnamed.isNotEmpty) ...[
                  const SandSectionTitle('Places you go often', top: Gap.s32),
                  SandGroup(children: [
                    for (final u in unnamed.take(8))
                      SandRow(
                        leading: SandIcon(SandIcons.addPlace, size: 18, color: c.textSecondary),
                        title: 'Unnamed place',
                        subtitle: '${u.visits} visits, ${u.hours} h in all',
                        onTap: () => _name(u.lat, u.lon),
                      ),
                  ]),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _NameSheet extends StatefulWidget {
  const _NameSheet({this.name, this.kind});
  final String? name;
  final String? kind;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _name = TextEditingController(text: widget.name);
  late String _kind = widget.kind ?? 'gym';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final n = _name.text.trim();
    if (n.isNotEmpty) Navigator.of(context).pop((n, _kind));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Name this place', style: SandType.title.copyWith(color: c.text)),
        const SizedBox(height: Gap.s16),
        PlaceNameField(controller: _name, hint: 'e.g. Cult Indiranagar', onSubmitted: _done),
        const SizedBox(height: Gap.s16),
        PlaceKindChips(kind: _kind, onChanged: (k) => setState(() => _kind = k)),
        const SizedBox(height: Gap.s24),
        SandButton('Save', color: c.sand, onTap: _done),
      ],
    );
  }
}

/// The name of a place, typed.
class PlaceNameField extends StatelessWidget {
  const PlaceNameField({super.key, required this.controller, required this.hint, required this.onSubmitted});
  final TextEditingController controller;
  final String hint;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) =>
      SandField(controller: controller, hint: hint, autofocus: true, words: true, onSubmitted: (_) => onSubmitted());
}

/// What kind of place it is: one choice of [kPlaceKinds].
class PlaceKindChips extends StatelessWidget {
  const PlaceKindChips({super.key, required this.kind, required this.onChanged});
  final String kind;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TagChips(
        tags: [for (final k in kPlaceKinds) kPlaceKindTitles[k]!],
        selected: {kPlaceKindTitles[kind] ?? kind},
        onToggle: (t) => onChanged(kPlaceKinds.firstWhere((k) => kPlaceKindTitles[k] == t)),
      );
}
