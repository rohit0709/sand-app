import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import '../../data/database.dart';
import '../../design/components.dart';
import '../../design/sand_icons.dart';
import '../../design/sand_live.dart';
import '../../design/sand_map.dart';
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import 'common.dart';
import '../../design/sand_motion_nav.dart' show SandRoute, SandToast;

// Planned routes: draw one on the map, import one from GPX, keep a list
// (docs/metrics/71-running.md).

/// A saved route's points.
List<LatLng> routePoints(RouteRow r) {
  try {
    return [for (final p in jsonDecode(r.points) as List) LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble())];
  } catch (_) {
    return const [];
  }
}

List<LatLon> toLatLon(List<LatLng> pts) => [for (final p in pts) (lat: p.latitude, lon: p.longitude)];

/// "4.25 km", or metres under 1 km.
String routeKm(double meters) =>
    meters < 1000 ? '${meters.round()} m' : '${(meters / 1000).toStringAsFixed(meters < 10000 ? 2 : 1)} km';

/// A route being drawn: tapped points joined by straight lines.
class RouteDraft {
  RouteDraft([List<LatLng> points = const []]) : points = List.of(points);
  final List<LatLng> points;

  double get meters => routeLength(toLatLon(points));
  bool get canSave => points.length >= 2;

  void add(LatLng p) => points.add(p);
  void undo() {
    if (points.isNotEmpty) points.removeLast();
  }

  void clear() => points.clear();

  /// Back to the start along a straight line.
  void closeLoop() {
    if (points.length >= 2 && points.last != points.first) points.add(points.first);
  }

  /// The same way back.
  void outAndBack() {
    if (points.length >= 2) points.addAll(points.reversed.skip(1).toList());
  }
}

/// Start and end dots and the line, in the activity hue.
({List<MapLine> lines, List<MapMarker> markers}) routeOverlay(BuildContext context, List<LatLng> pts, {bool faint = false}) {
  final c = context.signal;
  return (
    lines: [if (pts.length >= 2) MapLine(pts, color: faint ? c.strain.withValues(alpha: 0.45) : c.strain, width: faint ? 7 : 5)],
    markers: [
      if (pts.isNotEmpty) MapMarker(pts.first, color: c.recovery, ring: c.canvas, size: 12),
      if (pts.length >= 2 && pts.last != pts.first) MapMarker(pts.last, color: c.text, ring: c.canvas, size: 12),
    ],
  );
}

/// Draw a route by tapping the map. Returns the saved route's id.
class RoutePlanScreen extends StatefulWidget {
  const RoutePlanScreen({super.key, this.editing, this.center, this.sport = ''});
  final RouteRow? editing;

  /// Where to open the map (your position) when drawing a new route.
  final LatLng? center;
  final String sport;

  @override
  State<RoutePlanScreen> createState() => _RoutePlanScreenState();
}

class _RoutePlanScreenState extends State<RoutePlanScreen> {
  late final RouteDraft _draft = RouteDraft(widget.editing == null ? const [] : routePoints(widget.editing!));

  void _do(VoidCallback f) {
    Feel.choose();
    setState(f);
  }

  Future<void> _save() async {
    final db = AppScope.dbOf(context);
    final pts = [for (final p in _draft.points) [p.latitude, p.longitude]];
    final e = widget.editing;
    if (e != null) {
      await db.updateRoutePoints(e.id, pts, _draft.meters);
      if (mounted) Navigator.of(context).pop(e.id);
      return;
    }
    final name = await askRouteName(context, 'Route, ${routeKm(_draft.meters)}');
    if (name == null || !mounted) return;
    final id = await db.addRoute(name: name, points: pts, meters: _draft.meters, sport: widget.sport);
    if (mounted) Navigator.of(context).pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final o = routeOverlay(context, _draft.points);
    final n = _draft.points.length;
    Widget tool(String label, IconData icon, VoidCallback? onTap) => Expanded(child: _Tool(label, icon, onTap));
    return SandLivePage(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.margin, Gap.s4, Gap.margin, Gap.s4),
            child: Row(children: [
              const BackLink('Back'),
              const Spacer(),
              Text(widget.editing?.name ?? 'Plan a route', style: SandType.headline.copyWith(color: c.text)),
              const Spacer(),
              const SizedBox(width: 60),
            ]),
          ),
          Expanded(
            child: Stack(children: [
              SandMap(
                key: const ValueKey('route-map'),
                initialCenter: widget.center ?? const LatLng(20.59, 78.96),
                initialZoom: widget.center == null ? 4 : 15,
                initialFit: widget.editing == null ? null : _draft.points,
                showsUser: true,
                user: widget.center,
                lines: o.lines,
                markers: o.markers,
                onTap: (p) => _do(() => _draft.add(p)),
              ),
              if (n < 2)
                Positioned(
                  top: Gap.s12,
                  left: Gap.margin,
                  right: Gap.margin,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: Gap.s16, vertical: Gap.s8),
                      decoration: ShapeDecoration(
                        color: c.surface.withValues(alpha: 0.94),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(n == 0 ? 'Tap the map where the route starts' : 'Tap the next turn',
                          style: SandType.subhead.copyWith(color: c.text)),
                    ),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.margin, Gap.s16, Gap.margin, Gap.s16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Text(routeKm(_draft.meters), key: const ValueKey('route-distance'), style: SandType.title.copyWith(color: c.text)),
                const Spacer(),
                Text(n == 1 ? '1 point' : '$n points', style: SandType.footnote.copyWith(color: c.textSecondary)),
              ]),
              const SizedBox(height: Gap.s12),
              Row(children: [
                tool('Undo', SandIcons.undo, n == 0 ? null : () => _do(_draft.undo)),
                const SizedBox(width: Gap.s8),
                tool('Loop', SandIcons.swapOrLoop, n < 2 ? null : () => _do(_draft.closeLoop)),
                const SizedBox(width: Gap.s8),
                tool('Return', SandIcons.outAndBack, n < 2 ? null : () => _do(_draft.outAndBack)),
                const SizedBox(width: Gap.s8),
                tool('Clear', SandIcons.clear, n == 0 ? null : () => _do(_draft.clear)),
              ]),
              const SizedBox(height: Gap.s16),
              Opacity(
                opacity: _draft.canSave ? 1 : 0.4,
                child: SandButton('Save route', color: c.strain, onTap: _draft.canSave ? _save : null),
              ),
            ]),
          ),
        ]),
    );
  }
}

/// A toolbar button: icon over a short label, on a 14 % tint.
class _Tool extends StatelessWidget {
  const _Tool(this.label, this.icon, this.onTap);
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: SandPress(
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: Gap.s4),
          decoration: ShapeDecoration(
            color: c.strain.withValues(alpha: 0.14),
            shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(28)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            SandIcon(icon, size: 20, color: c.strain),
            const SizedBox(height: Gap.s4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1, style: SandType.footnote.copyWith(color: c.strain, fontWeight: FontWeight.w500)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Asks for a route's name; null if dismissed.
Future<String?> askRouteName(BuildContext context, String initial) {
  final c = context.signal;
  final ctl = TextEditingController(text: initial)..selection = TextSelection(baseOffset: 0, extentOffset: initial.length);
  return showSandSheet<String>(
    context,
    (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Name the route', style: SandType.title.copyWith(color: c.text)),
        const SizedBox(height: Gap.s16),
        SandField(
          key: const ValueKey('route-name'),
          controller: ctl,
          autofocus: true,
          capitalise: false,
          color: c.strain,
          onSubmitted: (v) => Navigator.of(sheet).pop(v.trim().isEmpty ? initial : v.trim()),
        ),
        const SizedBox(height: Gap.s16),
        SandButton('Save', color: c.strain,
            onTap: () => Navigator.of(sheet).pop(ctl.text.trim().isEmpty ? initial : ctl.text.trim())),
      ],
    ),
  );
}

/// Reads a GPX file as a new route; its id, or null if cancelled or empty.
Future<int?> importGpxRoute(BuildContext context, {String sport = ''}) async {
  final db = AppScope.dbOf(context);
  final picked = await FilePicker.pickFiles(dialogTitle: 'Choose a GPX file', type: FileType.any);
  if (picked.isEmpty || !context.mounted) return null;
  final file = picked.first;
  final text = utf8.decode(await file.xFile.readAsBytes(), allowMalformed: true);
  if (!context.mounted) return null;
  return saveGpxRoute(db, text, fileName: file.name, sport: sport, onEmpty: () {
    SandToast.show(context, 'No track or route points in that file');
  });
}

/// Saves GPX [text] as a route, simplified to the turns (within 5 m).
Future<int?> saveGpxRoute(AppDatabase db, String text, {String? fileName, String sport = '', VoidCallback? onEmpty}) async {
  final g = parseGpx(text);
  if (g.points.length < 2) {
    onEmpty?.call();
    return null;
  }
  final pts = simplifyRoute(g.points);
  final base = fileName?.replaceAll(RegExp(r'\.gpx$', caseSensitive: false), '');
  return db.addRoute(
    name: g.name ?? (base == null || base.isEmpty ? 'Imported route' : base),
    points: [for (final p in pts) [p.lat, p.lon]],
    meters: routeLength(g.points),
    sport: sport,
    source: 'gpx',
  );
}

/// Saved routes. With [pick], tapping one returns it to start a run with.
class RoutesScreen extends StatelessWidget {
  const RoutesScreen({super.key, this.pick = false, this.center, this.sport = ''});
  final bool pick;
  final LatLng? center;
  final String sport;

  Future<void> _open(BuildContext context, RouteRow r) async {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    final nav = Navigator.of(context);
    final pts = routePoints(r);
    final o = routeOverlay(context, pts);
    final action = await showSandSheet<String>(
      context,
      (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(r.name, style: SandType.title.copyWith(color: c.text)),
          const SizedBox(height: Gap.s4),
          Text('${routeKm(r.meters)}, ${r.source == 'gpx' ? 'imported from GPX' : 'drawn'}',
              style: SandType.subhead.copyWith(color: c.textSecondary)),
          const SizedBox(height: Gap.s16),
          if (pts.length >= 2)
            ClipRSuperellipse(
              borderRadius: BorderRadius.circular(24),
              child: SizedBox(
                height: 200,
                child: SandMap(interactive: false, initialFit: pts, lines: o.lines, markers: o.markers),
              ),
            ),
          const SizedBox(height: Gap.s16),
          if (pick) ...[
            SandButton('Use this route', icon: SandIcons.start, color: c.strain, onTap: () => Navigator.of(sheet).pop('use')),
            const SizedBox(height: Gap.s8),
          ],
          SandGroup(children: [
            SandRow(title: 'Rename', leading: SandIconDot(SandIcons.edit, color: c.strain, muted: true),
                onTap: () => Navigator.of(sheet).pop('rename')),
            SandRow(title: 'Edit on the map', leading: SandIconDot(SandIcons.map, color: c.strain, muted: true),
                onTap: () => Navigator.of(sheet).pop('edit')),
            SandRow(title: 'Delete', titleColor: c.warning, leading: SandIconDot(SandIcons.delete, color: c.warning, muted: true),
                onTap: () => Navigator.of(sheet).pop('delete')),
          ]),
        ],
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case 'use':
        nav.pop(r);
      case 'rename':
        final name = await askRouteName(context, r.name);
        if (name != null) await db.renameRoute(r.id, name);
      case 'edit':
        await nav.push(SandRoute<int>(builder: (_) => RoutePlanScreen(editing: r)));
      case 'delete':
        await db.deleteRoute(r.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    final nav = Navigator.of(context);
    Future<void> opened(int? id) async {
      if (id == null || !pick) return;
      final r = await db.routeById(id);
      if (r != null) nav.pop(r);
    }

    return StreamBuilder<List<RouteRow>>(
      stream: db.watchRoutes(),
      builder: (context, snap) {
        final routes = snap.data ?? const <RouteRow>[];
        return SandPage(
          title: 'Routes',
          tone: Tone.activity,
          leading: const BackLink('Back'),
          quietSky: true,
          subtitle: Text(pick ? 'Pick one to follow, or make a new one.' : 'Routes to follow on a run, walk or ride.',
              style: SandType.subhead.copyWith(color: c.textSecondary)),
          children: [
            const SizedBox(height: Gap.s16),
                SandGroup(children: [
                  SandRow(
                    title: 'Plan a route',
                    subtitle: 'Tap the map at each turn',
                    leading: SandIconDot(SandIcons.route, color: c.strain),
                    onTap: () async => opened(await nav.push(
                        SandRoute<int>(builder: (_) => RoutePlanScreen(center: center, sport: sport)))),
                  ),
                  SandRow(
                    title: 'Import GPX',
                    subtitle: 'From Strava, Komoot or any app',
                    leading: SandIconDot(SandIcons.importFile, color: c.strain),
                    onTap: () async => opened(await importGpxRoute(context, sport: sport)),
                  ),
                ]),
                if (routes.isNotEmpty) ...[
                  const SandSectionTitle('Saved', top: Gap.s32),
                  SandGroup(children: [
                    for (final r in routes)
                      SandRow(
                        key: ValueKey('route-${r.id}'),
                        title: r.name,
                        subtitle: r.source == 'gpx' ? 'Imported' : 'Drawn',
                        value: routeKm(r.meters),
                        leading: SandIconDot(sportIcon(r.sport.isEmpty ? 'run' : r.sport), color: c.strain, muted: true),
                        onTap: () => _open(context, r),
                      ),
                  ]),
                ],
          ],
        );
      },
    );
  }
}
