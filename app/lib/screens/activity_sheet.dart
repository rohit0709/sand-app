import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import '../data/database.dart';
import '../data/places.dart';
import '../data/tank.dart';
import '../design/charts.dart' show hhmm;
import '../design/sand_icons.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../devices/phone_places.dart';
import 'places_screen.dart' show PlaceKindChips, PlaceNameField;
import 'training/start_flow.dart';
import 'training/common.dart' show showSandSheet;

/// The icon for what an activity was.
IconData activityIcon(ActivityLabel? l, ActivityKind kind) => switch (l) {
      ActivityLabel.walk => SandIcons.walk,
      ActivityLabel.run => SandIcons.run,
      ActivityLabel.ride => SandIcons.ride,
      ActivityLabel.lift => SandIcons.lift,
      ActivityLabel.bjj => SandIcons.bjj,
      ActivityLabel.football => SandIcons.football,
      ActivityLabel.swim => SandIcons.swim,
      ActivityLabel.play => SandIcons.play,
      ActivityLabel.chores => SandIcons.chores,
      ActivityLabel.commute => SandIcons.commute,
      ActivityLabel.raisedAtRest => SandIcons.heartRaised,
      ActivityLabel.other => SandIcons.activity,
      null => kind == ActivityKind.intermittent ? SandIcons.lift : SandIcons.activity,
    };

/// "What was this?": one tap to say what an activity was. Recognition
/// learns from every answer (docs/metrics/42-activity-recognition.md).
Future<void> showActivitySheet(BuildContext context, LoadBout bout, {VoidCallback? onDetails}) {
  final db = AppScope.dbOf(context);
  return showSandSheet<void>(
    context,
    (_) => AppScope(db: db, child: _ActivitySheet(bout: bout, onDetails: onDetails)),
  );
}

class _ActivitySheet extends StatefulWidget {
  const _ActivitySheet({required this.bout, this.onDetails});
  final LoadBout bout;
  final VoidCallback? onDetails;

  @override
  State<_ActivitySheet> createState() => _ActivitySheetState();
}

class _ActivitySheetState extends State<_ActivitySheet> {
  late bool? _training = widget.bout.confirmedTraining;
  bool _more = false;

  LoadBout get b => widget.bout;

  Future<void> _pick(ActivityLabel l) async {
    Feel.choose();
    // A training choice made here applies only if it was made for this label.
    final training = b.confirmed == l ? _training : null;
    await labelBout(AppScope.dbOf(context), b, l, training: training);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _setTraining(bool v) async {
    setState(() => _training = v);
    final l = b.activity;
    if (l != null) await labelBout(AppScope.dbOf(context), b, l, training: v);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final r = b.recognition;
    final current = b.confirmed;
    final likely = r == null
        ? const <(ActivityLabel, double)>[]
        : [for (final p in r.probabilities.take(3)) if (p.$2 >= 0.08) p];
    final shown = {for (final p in likely) p.$1};
    final rest = [for (final l in ActivityLabel.values) if (!shown.contains(l)) l];
    final training = _training ?? b.isTraining;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(current == null ? 'What was this?' : current.title, style: SandType.title.copyWith(color: c.text)),
          const SizedBox(height: Gap.s4),
          Text(
            '${hhmm(b.start)} to ${hhmm(b.end)}, ${b.a.minutes} min, average ${b.a.meanHr.round()} bpm, peak ${b.a.peakHr} bpm, '
            'cost ${b.points.toStringAsFixed(1)} Reserve'
            '${b.hrr == null ? '' : ', heart rate fell ${b.hrr!.round()} bpm in the first minute after'}'
            '${b.hrCeiling == null ? '' : ', highest held ${b.hrCeiling} bpm'}',
            style: SandType.footnote.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: Gap.s24),
          if (likely.isNotEmpty) ...[
            Text(current == null ? 'Most likely' : 'Change it', style: SandType.footnote.copyWith(color: c.textSecondary)),
            const SizedBox(height: Gap.s8),
            for (final (l, p) in likely)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.s8),
                child: _Choice(
                  label: l,
                  icon: activityIcon(l, b.kind),
                  note: current == null ? '${(p * 100).round()} %' : null,
                  selected: current == l,
                  onTap: () => _pick(l),
                ),
              ),
          ],
          if (!_more)
            Align(
              alignment: Alignment.centerLeft,
              child: SandButton(
                'Something else',
                color: c.sand,
                kind: SandButtonKind.text,
                height: 40,
                expand: false,
                onTap: () => setState(() => _more = true),
              ),
            )
          else ...[
            const SizedBox(height: Gap.s4),
            Wrap(
              spacing: Gap.s8,
              runSpacing: Gap.s8,
              children: [
                for (final l in rest)
                  _Chip(label: l.title, icon: activityIcon(l, b.kind), selected: current == l, onTap: () => _pick(l)),
              ],
            ),
          ],
          if (b.activity != null) ...[
            const SizedBox(height: Gap.s16),
            _Raised(
              child: SandRow(
                title: 'Counts as training',
                subtitle: training ? 'In training load and active minutes' : 'Adds to Load only',
                trailing: Switch.adaptive(value: training, activeTrackColor: c.sand, onChanged: _setTraining),
              ),
            ),
          ],
          const SizedBox(height: Gap.s16),
          SandButton(
            'Log sets, rounds or laps for this',
            icon: SandIcons.program,
            color: c.text,
            kind: SandButtonKind.tinted,
            height: 44,
            onTap: () {
              final nav = Navigator.of(context);
              nav.pop();
              showStartSheet(nav.context, bout: b);
            },
          ),
          const SizedBox(height: Gap.s16),
          _PlaceRow(bout: b),
          if (r != null && r.evidence.isNotEmpty && current == null) ...[
            const SizedBox(height: Gap.s16),
            Text('Why this guess', style: SandType.footnote.copyWith(color: c.textSecondary)),
            const SizedBox(height: Gap.s4),
            for (final e in r.evidence)
              Text('${e[0].toUpperCase()}${e.substring(1)}', style: SandType.footnote.copyWith(color: c.text)),
            if (r.learnedFrom == 0)
              Text('Learns from your answers', style: SandType.footnote.copyWith(color: c.textTertiary)),
          ],
          if (widget.onDetails != null) ...[
            const SizedBox(height: Gap.s8),
            SandRow(
              title: 'Heart rate and Load for the day',
              titleColor: c.textSecondary,
              onTap: () {
                Navigator.of(context).pop();
                widget.onDetails!();
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// A raised surface inside the sheet, the shape of a [SandGroup].
class _Raised extends StatelessWidget {
  const _Raised({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(
          color: context.signal.surfaceRaised,
          shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(48)),
        ),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: Gap.s16), child: child),
      );
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.icon, required this.selected, required this.onTap, this.note});
  final ActivityLabel label;
  final IconData icon;
  final bool selected;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final tone = label.training ? c.strain : c.textSecondary;
    return SandPress(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.still(context) ? Duration.zero : Motion.quick,
        padding: const EdgeInsets.symmetric(horizontal: Gap.s16, vertical: Gap.s12),
        decoration: ShapeDecoration(
          color: selected ? tone.withValues(alpha: 0.12) : c.surfaceRaised,
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(48),
            side: BorderSide(color: selected ? tone : Colors.transparent),
          ),
        ),
        child: Row(
          children: [
            SandIconDot(icon, color: tone),
            const SizedBox(width: Gap.s12),
            Expanded(child: Text(label.title, style: SandType.headline.copyWith(color: c.text))),
            if (note != null) Text(note!, style: SandType.subhead.copyWith(color: c.textTertiary)),
            if (selected) SandIcon(SandIcons.check, size: 16, color: tone),
          ],
        ),
      ),
    );
  }
}

/// One of the other activities: icon and name, the shape of [TagChips].
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandPress(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: Gap.s16),
        decoration: ShapeDecoration(
          color: selected ? c.sand.withValues(alpha: 0.14) : c.surfaceRaised,
          shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(44)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SandIcon(icon, size: 15, color: c.textSecondary),
            const SizedBox(width: 6),
            Text(label, style: SandType.subhead.copyWith(color: c.text)),
          ],
        ),
      ),
    );
  }
}

/// Where it happened, with naming for a place you keep coming back to, or
/// the switch to turn places on.
class _PlaceRow extends StatefulWidget {
  const _PlaceRow({required this.bout});
  final LoadBout bout;

  @override
  State<_PlaceRow> createState() => _PlaceRowState();
}

class _PlaceRowState extends State<_PlaceRow> {
  PlacesPermission? _perm;
  VisitRow? _visit;
  bool _naming = false;
  final _name = TextEditingController();
  String _kind = 'gym';

  @override
  void initState() {
    super.initState();
    // The database comes from the tree, which is readable after the first build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = AppScope.dbOf(context);
    final perm = await PhonePlaces.status();
    final a = widget.bout.a;
    final visits = await db.visitsBetween(a.start, a.end);
    final mid = (a.start + a.end) ~/ 2;
    VisitRow? hit;
    for (final v in visits) {
      if ((v.arriveUtc == null || v.arriveUtc! <= mid) && (v.departUtc == null || mid < v.departUtc!)) hit = v;
    }
    if (!mounted) return;
    setState(() {
      _perm = perm;
      _visit = hit;
    });
  }

  Future<void> _turnOn() async {
    final p = await PhonePlaces.request();
    if (mounted) setState(() => _perm = p);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final db = AppScope.dbOf(context);
    double? lat = _visit?.lat, lon = _visit?.lon;
    if (lat == null || lon == null) {
      final fix = await PhonePlaces.current();
      lat = fix?.lat;
      lon = fix?.lon;
    }
    if (lat == null || lon == null) return;
    await db.addPlace(name: name, kind: _kind, lat: lat, lon: lon);
    Feel.commit();
    if (mounted) setState(() => _naming = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final f = widget.bout.features;
    final perm = _perm;
    if (perm == null || perm == PlacesPermission.unavailable) return const SizedBox.shrink();

    Widget link(String label, VoidCallback? onTap) => SandButton(
          label,
          color: onTap == null ? c.textTertiary : c.sand,
          kind: SandButtonKind.text,
          height: 40,
          expand: false,
          onTap: onTap,
        );
    Widget row(IconData icon, String title, String? note, {Widget? trailing}) => SandRow(
          leading: SandIcon(icon, size: 18, color: c.textSecondary),
          title: title,
          subtitle: note,
          trailing: trailing,
        );

    if (perm != PlacesPermission.always) {
      return row(
        SandIcons.place,
        'Places are off',
        'Your gym, academy or pool is the strongest clue to what an activity was.',
        trailing: link(perm == PlacesPermission.denied ? 'In Settings' : 'Turn on', perm == PlacesPermission.denied ? null : _turnOn),
      );
    }
    if (f?.placeName != null) {
      return row(SandIcons.place, f!.placeName!, kPlaceKindTitles[f.placeKind]);
    }
    if (!_naming) {
      return row(
        SandIcons.addPlace,
        _visit == null ? 'No place recorded' : 'A place without a name',
        _visit == null ? 'Name where you are now, if you are still there' : 'Name it once; it is recognised from then on',
        trailing: link('Name it', () => setState(() => _naming = true)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PlaceNameField(controller: _name, hint: 'Name, e.g. Cult Indiranagar', onSubmitted: _save),
        const SizedBox(height: Gap.s12),
        PlaceKindChips(kind: _kind, onChanged: (k) => setState(() => _kind = k)),
        const SizedBox(height: Gap.s12),
        Align(
          alignment: Alignment.centerRight,
          child: SandButton('Save place', color: c.sand, height: 44, expand: false, onTap: _save),
        ),
      ],
    );
  }
}
