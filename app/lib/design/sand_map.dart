// The map for runs, walks and rides (docs/metrics/71-running.md).
//
// On iPhone it is Apple Maps: a MapKit view from the app itself
// (ios/Runner/SandMap.swift), so there is no key, no setup and no tile
// server. Elsewhere it falls back to OpenStreetMap tiles through flutter_map.

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'signal.dart';

/// A line on the map.
@immutable
class MapLine {
  const MapLine(this.points, {required this.color, this.width = 5, this.dashed = false});
  final List<LatLng> points;
  final Color color;
  final double width;
  final bool dashed;

  @override
  bool operator ==(Object other) =>
      other is MapLine &&
      other.color == color &&
      other.width == width &&
      other.dashed == dashed &&
      listEquals(other.points, points);

  @override
  int get hashCode => Object.hash(color, width, dashed, points.length);

  Map<String, Object> _wire() => {
        'points': [for (final p in points) [p.latitude, p.longitude]],
        'color': color.toARGB32(),
        'width': width,
        'dashed': dashed,
      };
}

/// A dot on the map, with a ring and an optional one- or two-character label.
@immutable
class MapMarker {
  const MapMarker(this.at, {required this.color, required this.ring, this.size = 14, this.label});
  final LatLng at;
  final Color color;
  final Color ring;
  final double size;
  final String? label;

  @override
  bool operator ==(Object other) =>
      other is MapMarker &&
      other.at == at &&
      other.color == color &&
      other.ring == ring &&
      other.size == size &&
      other.label == label;

  @override
  int get hashCode => Object.hash(at, color, ring, size, label);

  Map<String, Object> _wire() => {
        'lat': at.latitude,
        'lon': at.longitude,
        'color': color.toARGB32(),
        'ring': ring.toARGB32(),
        'size': size,
        'label': ?label,
      };
}

/// Moves a [SandMap]'s camera.
class SandMapController {
  _SandMapState? _state;

  /// Centre on [at], at a web-map [zoom] (16 = streets) or the current one.
  Future<void> move(LatLng at, {double? zoom}) async => _state?._move(at, zoom);

  /// Show all of [points].
  Future<void> fit(List<LatLng> points, {double padding = 32}) async => _state?._fit(points, padding);
}

class SandMap extends StatefulWidget {
  const SandMap({
    super.key,
    this.controller,
    this.initialCenter = const LatLng(20.59, 78.96),
    this.initialZoom = 4,
    this.initialFit,
    this.lines = const [],
    this.markers = const [],
    this.user,
    this.showsUser = false,
    this.follow = false,
    this.onFollowChanged,
    this.onTap,
    this.interactive = true,
  });

  final SandMapController? controller;
  final LatLng initialCenter;
  final double initialZoom;

  /// Opens showing all of these points instead of [initialCenter].
  final List<LatLng>? initialFit;
  final List<MapLine> lines;
  final List<MapMarker> markers;

  /// Where you are now. Apple Maps draws its own blue dot from the phone; the
  /// fallback map draws this one and follows it.
  final LatLng? user;
  final bool showsUser;

  /// Keep the map on you. Panning the map turns it off ([onFollowChanged]).
  final bool follow;
  final ValueChanged<bool>? onFollowChanged;
  final ValueChanged<LatLng>? onTap;

  /// False: a still picture of the map that ignores touches.
  final bool interactive;

  /// Apple Maps on iPhone; flutter_map with OpenStreetMap elsewhere.
  static bool get apple => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Off in widget tests, which have no network for tiles.
  @visibleForTesting
  static bool tiles = true;

  @override
  State<SandMap> createState() => _SandMapState();
}

class _SandMapState extends State<SandMap> {
  MethodChannel? _channel;
  final _fallback = MapController();
  bool _fallbackReady = false;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
  }

  @override
  void didUpdateWidget(SandMap old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      if (old.controller?._state == this) old.controller!._state = null;
      widget.controller?._state = this;
    }
    if (SandMap.apple) {
      final changes = <String, Object>{
        if (!listEquals(old.lines, widget.lines)) 'lines': [for (final l in widget.lines) l._wire()],
        if (!listEquals(old.markers, widget.markers)) 'markers': [for (final m in widget.markers) m._wire()],
        if (old.showsUser != widget.showsUser) 'showsUser': widget.showsUser,
        if (old.follow != widget.follow) 'follow': widget.follow,
        if (old.interactive != widget.interactive) 'interactive': widget.interactive,
      };
      if (changes.isNotEmpty) _channel?.invokeMethod('update', changes);
    } else if (widget.follow && widget.user != null && widget.user != old.user) {
      _move(widget.user!, null);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _channel?.invokeMethod('update', {'dark': context.signal.brightness == Brightness.dark});
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller!._state = null;
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _move(LatLng at, double? zoom) {
    if (SandMap.apple) {
      _channel?.invokeMethod('move', {'lat': at.latitude, 'lon': at.longitude, 'zoom': ?zoom});
    } else if (_fallbackReady) {
      _fallback.move(at, zoom ?? _fallback.camera.zoom);
    }
  }

  void _fit(List<LatLng> points, double padding) {
    if (points.isEmpty) return;
    if (SandMap.apple) {
      _channel?.invokeMethod('fit', {
        'points': [for (final p in points) [p.latitude, p.longitude]],
        'padding': padding,
      });
    } else if (_fallbackReady) {
      if (points.length == 1) {
        _fallback.move(points.first, 16);
      } else {
        _fallback.fitCamera(CameraFit.bounds(bounds: LatLngBounds.fromPoints(points), padding: EdgeInsets.all(padding)));
      }
    }
  }

  Future<Object?> _onNative(MethodCall call) async {
    final a = (call.arguments as Map?)?.cast<String, Object?>() ?? const {};
    switch (call.method) {
      case 'tap':
        widget.onTap?.call(LatLng(a['lat']! as double, a['lon']! as double));
      case 'follow':
        widget.onFollowChanged?.call(a['on'] == true);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final map = SandMap.apple ? _apple(context) : _osm(context);
    return widget.interactive ? map : IgnorePointer(child: map);
  }

  Widget _apple(BuildContext context) {
    final w = widget;
    final fit = w.initialFit;
    return UiKitView(
      viewType: 'sand/map',
      creationParamsCodec: const StandardMessageCodec(),
      creationParams: {
        'dark': context.signal.brightness == Brightness.dark,
        'interactive': w.interactive,
        'center': [w.initialCenter.latitude, w.initialCenter.longitude],
        'zoom': w.initialZoom,
        if (fit != null && fit.isNotEmpty)
          'fit': {
            'points': [for (final p in fit) [p.latitude, p.longitude]],
            'padding': 28.0,
          },
        'lines': [for (final l in w.lines) l._wire()],
        'markers': [for (final m in w.markers) m._wire()],
        'showsUser': w.showsUser,
        'follow': w.follow,
      },
      gestureRecognizers: w.interactive ? {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)} : const {},
      onPlatformViewCreated: (id) {
        _channel = MethodChannel('sand/map/$id')..setMethodCallHandler(_onNative);
      },
    );
  }

  Widget _osm(BuildContext context) {
    final c = context.signal;
    final w = widget;
    final fit = w.initialFit;
    return Stack(children: [
      FlutterMap(
        mapController: _fallback,
        options: MapOptions(
          initialCenter: w.user ?? w.initialCenter,
          initialZoom: w.user != null && w.follow ? 16 : w.initialZoom,
          initialCameraFit: fit == null || fit.length < 2
              ? null
              : CameraFit.bounds(bounds: LatLngBounds.fromPoints(fit), padding: const EdgeInsets.all(28)),
          interactionOptions: InteractionOptions(
            flags: w.interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none,
          ),
          onMapReady: () => _fallbackReady = true,
          onTap: w.onTap == null ? null : (_, at) => w.onTap!(at),
          onPositionChanged: (_, gesture) {
            if (gesture && w.follow) w.onFollowChanged?.call(false);
          },
        ),
        children: [
          if (SandMap.tiles)
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'dev.trainingos.trainingOs',
              maxNativeZoom: 19,
              tileBuilder: c.brightness == Brightness.dark ? darkModeTileBuilder : null,
            ),
          PolylineLayer(polylines: [
            for (final l in w.lines)
              if (l.points.length >= 2)
                Polyline(
                  points: l.points,
                  strokeWidth: l.width,
                  color: l.color,
                  strokeCap: StrokeCap.round,
                  strokeJoin: StrokeJoin.round,
                  pattern: l.dashed ? StrokePattern.dotted(spacingFactor: 2) : const StrokePattern.solid(),
                ),
          ]),
          MarkerLayer(markers: [
            for (final m in [
              ...w.markers,
              if (w.showsUser && w.user != null) MapMarker(w.user!, color: c.sleep, ring: Colors.white, size: 14),
            ])
              Marker(
                point: m.at,
                width: m.size + 6,
                height: m.size + 6,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: m.color, shape: BoxShape.circle, border: Border.all(color: m.ring, width: 3)),
                  child: m.label == null
                      ? null
                      : Text(m.label!, style: TextStyle(color: m.ring, fontSize: m.size * 0.55, fontWeight: FontWeight.w600)),
                ),
              ),
          ]),
        ],
      ),
      Positioned(
        left: 8,
        bottom: 4,
        child: Text('© OpenStreetMap contributors', style: TextStyle(color: c.textTertiary, fontSize: 10)),
      ),
    ]);
  }
}
