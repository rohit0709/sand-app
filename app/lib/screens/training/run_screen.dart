import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:metrics/metrics.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';

import '../../data/clock.dart';
import '../../data/database.dart';
import '../../data/training.dart';
import '../../design/analytics.dart';
import '../../design/charts.dart' show hhmm;
import '../../design/components.dart';
import '../../design/sand_bjj.dart' show EffortRow;
import '../../design/sand_icons.dart';
import '../../design/sand_live.dart';
import '../../design/sand_map.dart';
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import '../../design/statistics.dart';
import '../../devices/phone_motion.dart';
import '../../devices/speech.dart';
import '../strap_entry.dart';
import 'common.dart';
import 'routes.dart';
import '../../design/sand_motion_nav.dart' show SandRoute, SandToast;

/// The saved choice for spoken cues.
const kAudioCuesPref = 'run.audioCues';

/// "5 minutes 12 seconds", for the voice.
String spokenDuration(double seconds) {
  final s = seconds.round();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, x = s % 60;
  String unit(int n, String w) => '$n $w${n == 1 ? '' : 's'}';
  return [if (h > 0) unit(h, 'hour'), if (m > 0) unit(m, 'minute'), if (x > 0 || s == 0) unit(x, 'second')].join(' ');
}

/// What the voice says at kilometre [km]: distance, time, the last
/// kilometre's pace (or speed on a ride), and heart rate if the strap has it.
String kmCue({required int km, required double movingSeconds, required double splitSeconds, required bool ride, int? hr}) {
  final parts = [
    '$km kilometre${km == 1 ? '' : 's'}.',
    'Time ${spokenDuration(movingSeconds)}.',
    ride
        ? 'Speed ${(3600 / splitSeconds).toStringAsFixed(1)} kilometres an hour.'
        : 'Pace ${spokenDuration(splitSeconds)} per kilometre.',
    if (hr != null) 'Heart rate $hr.',
  ];
  return parts.join(' ');
}

/// A lap you marked: where it ended, as distance and moving time.
class Lap {
  const Lap(this.meters, this.seconds);
  final double meters;
  final double seconds;
  List<double> toList() => [meters, seconds];
}

/// A live run, walk or ride from phone GPS (docs/metrics/71-running.md).
class RunScreen extends StatefulWidget {
  const RunScreen({super.key, required this.sport, this.planned, this.route});
  final String sport;
  final PlannedSessionRow? planned;

  /// A saved route to follow.
  final RouteRow? route;

  @override
  State<RunScreen> createState() => _RunScreenState();
}

enum _Phase { ready, running, paused }

class _RunScreenState extends State<RunScreen> with WidgetsBindingObserver {
  final _pts = <TrackPoint>[];
  StreamSubscription<Position>? _sub;
  Timer? _tick;
  _Phase _phase = _Phase.ready;
  DateTime? _start;
  Track _track = cleanTrack(const []);
  int _kmAnnounced = 0;
  double _kmMarkSeconds = 0;
  final _laps = <Lap>[];
  String? _error;
  bool _settings = false;
  LatLng? _here;
  double? _accuracy;
  bool _follow = true;
  bool _audio = true;
  final _map = SandMapController();

  RouteRow? _route;
  List<LatLng> _routePts = const [];
  RouteFollower? _follower;
  RouteFix? _fix;

  /// Where the map opens before the first fix: India at country scale, or
  /// the route.
  static const _india = LatLng(20.59, 78.96);

  bool get _ride => widget.sport == 'ride';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setRoute(widget.route);
    _loadPrefs();
    _locate();
  }

  Future<void> _loadPrefs() async {
    try {
      final p = await SharedPreferences.getInstance();
      final on = p.getBool(kAudioCuesPref);
      if (on != null && mounted) setState(() => _audio = on);
    } catch (_) {}
  }

  Future<void> _toggleAudio() async {
    Feel.commit();
    setState(() => _audio = !_audio);
    if (!_audio) Speech.stop();
    try {
      (await SharedPreferences.getInstance()).setBool(kAudioCuesPref, _audio);
    } catch (_) {}
  }

  void _setRoute(RouteRow? r) {
    _route = r;
    _routePts = r == null ? const [] : routePoints(r);
    _follower = _routePts.length < 2 ? null : RouteFollower(toLatLon(_routePts));
    _fix = null;
  }

  Future<void> _chooseRoute() async {
    final r = await Navigator.of(context).push<RouteRow>(
      SandRoute(builder: (_) => RoutesScreen(pick: true, center: _here, sport: widget.sport)),
    );
    if (r == null || !mounted) return;
    setState(() => _setRoute(r));
    _map.fit([..._routePts, ?_here], padding: 48);
  }

  /// Back from Settings: try again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _error != null) _locate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _tick?.cancel();
    Speech.stop();
    super.dispose();
  }

  Future<bool> _permission() async {
    try {
      return await _ask();
    } catch (_) {
      if (mounted) setState(() => _error = 'Location is not available here.');
      return false;
    }
  }

  Future<bool> _ask() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      setState(() {
        _error = 'Location services are off for the phone.';
        _settings = true;
      });
      return false;
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
      setState(() {
        _error = 'Location is off for SAND, so the route cannot be mapped.';
        _settings = true;
      });
      return false;
    }
    if (_error != null) setState(() => (_error = null, _settings = false));
    return true;
  }

  /// Shows the map at once (last known position), then follows live fixes;
  /// they are only recorded once the run starts.
  Future<void> _locate() async {
    if (!await _permission()) return;
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null && mounted && _here == null) {
        setState(() => _here = LatLng(last.latitude, last.longitude));
        if (_routePts.isEmpty) _map.move(_here!, zoom: 15);
      }
    } catch (_) {}
    _listen();
  }

  void _listen() {
    _sub ??= Geolocator.getPositionStream(
      locationSettings: AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        activityType: _ride ? ActivityType.otherNavigation : ActivityType.fitness,
        distanceFilter: 0,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      ),
    ).listen(_onFix, onError: (Object e) {
      if (mounted) setState(() => _error = 'GPS stopped: $e');
    });
  }

  Future<void> _go() async {
    if (!await _permission()) return;
    Feel.start();
    setState(() {
      _phase = _Phase.running;
      _start ??= DateTime.now();
      _follow = true;
    });
    _listen();
    _tick ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    if (_audio) Speech.say(_route == null ? '${kSports[widget.sport]} started.' : 'Started. Following ${_route!.name}.');
  }

  void _onFix(Position p) {
    _accuracy = p.accuracy;
    final first = _here == null;
    _here = LatLng(p.latitude, p.longitude);
    if (first && _routePts.isEmpty) _map.move(_here!, zoom: 16);
    if (_phase != _Phase.running) {
      if (mounted) setState(() {});
      return;
    }
    _pts.add(TrackPoint(
      t: p.timestamp.millisecondsSinceEpoch,
      lat: p.latitude,
      lon: p.longitude,
      alt: p.altitude,
      accuracy: p.accuracy,
    ));
    _track = cleanTrack(_pts);
    _kilometre();
    _onRoute(p);
    if (mounted) setState(() {});
  }

  /// Auto-lap every kilometre: a buzz on the wrist and the phone, and the
  /// spoken cue if on.
  void _kilometre() {
    final km = _track.distance ~/ 1000;
    if (km <= _kmAnnounced) return;
    _kmAnnounced = km;
    final split = _track.movingSeconds - _kmMarkSeconds;
    _kmMarkSeconds = _track.movingSeconds;
    Feel.alert();
    strapBuzz(times: 1);
    if (_audio) {
      Speech.say(kmCue(km: km, movingSeconds: _track.movingSeconds, splitSeconds: split, ride: _ride, hr: strapHeartRate()));
    }
  }

  /// Progress on the route, and a warning on leaving it.
  void _onRoute(Position p) {
    final f = _follower;
    if (f == null || p.accuracy > kMaxAccuracy) return;
    _fix = f.update(p.latitude, p.longitude);
    switch (_fix!.event) {
      case RouteEvent.wentOff:
        Feel.alert();
        strapBuzz(times: 3);
        if (_audio) Speech.say('Off route.');
      case RouteEvent.backOn:
        Feel.commit();
        if (_audio) Speech.say('Back on route.');
      case RouteEvent.none:
    }
  }

  void _pause() {
    Feel.choose();
    setState(() => _phase = _phase == _Phase.paused ? _Phase.running : _Phase.paused);
  }

  void _lap() {
    final t = _track;
    final lastM = _laps.isEmpty ? 0.0 : _laps.last.meters, lastS = _laps.isEmpty ? 0.0 : _laps.last.seconds;
    if (t.movingSeconds - lastS < 1) return;
    Feel.start();
    strapBuzz(times: 1);
    setState(() => _laps.add(Lap(t.distance, t.movingSeconds)));
    if (_audio) {
      Speech.say('Lap ${_laps.length}. ${spokenDuration(t.movingSeconds - lastS)}, ${routeKm(t.distance - lastM)}.');
    }
  }

  /// A pill over the map: waiting for GPS, its accuracy, or what is wrong.
  Widget _status(SignalColors c) {
    final text = _error ??
        (_accuracy == null
            ? 'Waiting for GPS. Outdoors with a clear sky is quickest.'
            : _accuracy! > kMaxAccuracy
                ? 'GPS weak (±${_accuracy!.round()} m). It improves outdoors.'
                : 'GPS ready, ±${_accuracy!.round()} m');
    return _Pill(
      icon: _error != null ? SandIcons.noLocation : SandIcons.locate,
      iconColor: _error != null ? c.warning : (_accuracy != null && _accuracy! <= kMaxAccuracy ? c.recovery : c.textSecondary),
      text: text,
      action: _settings ? 'Settings' : null,
      onAction: Geolocator.openAppSettings,
    );
  }

  /// Pace over the last ~30 s of moving.
  double? get _currentPace {
    final t = _track;
    if (t.points.length < 3) return null;
    var i = t.points.length - 1;
    while (i > 0 && t.moving.last - t.moving[i] < 30) {
      i--;
    }
    final d = t.distance - t.dist[i];
    final s = t.moving.last - t.moving[i];
    return d < 20 ? null : s / (d / 1000);
  }

  Future<void> _finish() async {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    if (_track.distance < 50) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _phase = _Phase.paused);
    double rpe = 5;
    final save = await showSandSheet<bool>(
      context,
      (sheet) => StatefulBuilder(
        builder: (ctx, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('How hard was it?', style: SandType.title.copyWith(color: c.text)),
            const SizedBox(height: Gap.s8),
            const SizedBox(height: Gap.s8),
            EffortRow(from: 0, value: rpe.round(), onPick: (v) => set(() => rpe = v.toDouble())),
            const SizedBox(height: Gap.s16),
            SandButton('Save', color: c.strain, feel: Feel.commit, onTap: () => Navigator.of(sheet).pop(true)),
          ],
        ),
      ),
    );
    if (save != true) return;
    await _sub?.cancel();
    _sub = null;
    final start = _start ?? DateTime.now();
    final h = start.hour;
    final when = h < 12 ? 'Morning' : h < 17 ? 'Afternoon' : 'Evening';
    final id = await db.startTrainingSession(TrainingSessionsCompanion.insert(
      plannedId: Value(widget.planned?.id),
      sport: widget.sport,
      title: widget.planned?.name ?? '$when ${kSports[widget.sport]!.toLowerCase()}',
      startUtc: start.millisecondsSinceEpoch ~/ 1000,
      endUtc: Value(appNow().millisecondsSinceEpoch ~/ 1000),
      rpe: Value(rpe),
      extra: Value(jsonEncode({
        'track': [for (final p in _pts) p.toList()],
        if (_laps.isNotEmpty) 'laps': [for (final l in _laps) l.toList()],
        if (_route != null) 'routeId': _route!.id,
      })),
    ));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(SandRoute(fullscreenDialog: true, builder: (_) => RunSummaryScreen(sessionId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final t = _track;
    final track = [for (final p in t.points) LatLng(p.lat, p.lon)];
    final planned = routeOverlay(context, _routePts, faint: true);
    final fix = _fix;
    final off = fix?.offRoute == true;

    Widget stat(String label, String value, {Key? key}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: SandType.footnote.copyWith(color: c.textSecondary)),
              Text(value, key: key, style: SandType.title.copyWith(color: c.text, fontSize: 28, height: 34 / 28)),
            ],
          ),
        );

    final lastLap = _laps.isEmpty ? null : _laps.last;
    final lapNow = lastLap == null ? null : (t.movingSeconds - lastLap.seconds, t.distance - lastLap.meters);

    return SandLivePage(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.margin, Gap.s4, Gap.s8, Gap.s4),
              child: Row(children: [
                const BackLink('Back'),
                const Spacer(),
                Text(kSports[widget.sport]!, style: SandType.headline.copyWith(color: c.text)),
                const Spacer(),
                SandHeaderButton(
                  _audio ? SandIcons.soundOn : SandIcons.soundOff,
                  key: const ValueKey('audio-cues'),
                  onTap: _toggleAudio,
                ),
              ]),
            ),
            Expanded(
              child: Stack(
                children: [
                  SandMap(
                    controller: _map,
                    initialCenter: _here ?? _india,
                    initialZoom: _here == null ? 4 : 16,
                    initialFit: _routePts.isEmpty ? null : _routePts,
                    showsUser: true,
                    user: _here,
                    follow: _follow && (_phase != _Phase.ready || _routePts.isEmpty),
                    onFollowChanged: (on) => setState(() => _follow = on),
                    lines: [
                      ...planned.lines,
                      if (track.length >= 2) MapLine(track, color: c.strain, width: 5),
                    ],
                    markers: planned.markers,
                  ),
                  Positioned(
                    top: Gap.s12,
                    left: Gap.margin,
                    right: Gap.margin,
                    child: Center(
                      child: off
                          ? _Pill(
                              icon: SandIcons.warning,
                              iconColor: c.warning,
                              text: 'Off route, ${fix!.offBy.round()} m away',
                              strong: true,
                            )
                          : _status(c),
                    ),
                  ),
                  if (!_follow || (_phase == _Phase.ready && _routePts.isNotEmpty))
                    Positioned(
                      right: Gap.s16,
                      bottom: Gap.s24,
                      child: _RoundButton(
                        icon: SandIcons.locate,
                        onTap: () {
                          setState(() => _follow = true);
                          if (_here != null) _map.move(_here!, zoom: 16);
                        },
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.margin, Gap.s16, Gap.margin, Gap.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_phase == _Phase.ready) ...[
                    SandGroup(children: [
                      SandRow(
                        key: const ValueKey('choose-route'),
                        title: _route?.name ?? 'Follow a route',
                        subtitle: _route == null ? 'Plan one, import GPX, or run free' : routeKm(_route!.meters),
                        leading: SandIconDot(SandIcons.route, color: c.strain, muted: _route == null),
                        trailing: _route == null
                            ? null
                            : SandPress(
                                onTap: () => setState(() => _setRoute(null)),
                                child: Padding(
                                  padding: const EdgeInsets.all(Gap.s8),
                                  child: SandIcon(SandIcons.close, size: 18, color: c.textTertiary),
                                ),
                              ),
                        onTap: _chooseRoute,
                      ),
                    ]),
                    const SizedBox(height: Gap.s16),
                  ],
                  Row(children: [
                    stat('Time', formatDuration(t.movingSeconds)),
                    stat('Distance', '${(t.distance / 1000).toStringAsFixed(2)} km'),
                  ]),
                  const SizedBox(height: Gap.s12),
                  Row(children: [
                    stat(_ride ? 'Speed now' : 'Pace now', _ride ? _speed(_currentPace) : formatPace(_currentPace)),
                    if (fix != null)
                      stat('Left', routeKm(fix.remaining), key: const ValueKey('route-left'))
                    else
                      stat(_ride ? 'Average' : 'Average pace', _ride ? _speed(t.pace) : formatPace(t.pace)),
                  ]),
                  if (lapNow != null || _phase == _Phase.paused) ...[
                    const SizedBox(height: Gap.s8),
                    Text(
                      [
                        if (_phase == _Phase.paused) 'Paused',
                        if (lapNow != null) 'Lap ${_laps.length + 1}: ${formatDuration(lapNow.$1)}, ${routeKm(lapNow.$2)}',
                      ].join('  ·  '),
                      style: SandType.footnote.copyWith(color: _phase == _Phase.paused ? c.strain : c.textSecondary),
                    ),
                  ],
                  const SizedBox(height: Gap.s16),
                  if (_phase == _Phase.ready)
                    SandButton('Start', icon: SandIcons.start, color: c.strain, onTap: _go)
                  else
                    // Running: lap and pause. Paused: resume or finish.
                    Row(children: [
                      Expanded(
                        child: _phase == _Phase.running
                            ? SandButton('Lap', key: const ValueKey('lap'), icon: SandIcons.lap, color: c.strain,
                                kind: SandButtonKind.tinted, onTap: _lap)
                            : SandButton('Finish', icon: SandIcons.finish, color: c.text, kind: SandButtonKind.tinted, onTap: _finish),
                      ),
                      const SizedBox(width: Gap.s8),
                      Expanded(
                        child: SandButton(_phase == _Phase.paused ? 'Resume' : 'Pause',
                            icon: _phase == _Phase.paused ? SandIcons.start : SandIcons.pause, color: c.strain, onTap: _pause),
                      ),
                    ]),
                ],
              ),
            ),
          ],
        ),
    );
  }
}

/// A capsule over the map.
class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.iconColor, required this.text, this.action, this.onAction, this.strong = false});
  final IconData icon;
  final Color iconColor;
  final String text;
  final String? action;
  final Future<void> Function()? onAction;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.s16, vertical: Gap.s8),
      decoration: ShapeDecoration(
        color: strong ? c.warning : c.surface.withValues(alpha: 0.94),
        shape: const StadiumBorder(),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SandIcon(icon, size: 15, color: strong ? c.canvas : iconColor),
        const SizedBox(width: Gap.s8),
        Flexible(child: Text(text, style: SandType.subhead.copyWith(color: strong ? c.canvas : c.text))),
        if (action != null) ...[
          const SizedBox(width: Gap.s8),
          SandPress(
            onTap: onAction,
            child: Text(action!, style: SandType.subhead.copyWith(color: c.strain, fontWeight: FontWeight.w500)),
          ),
        ],
      ]),
    );
  }
}

/// A 44 pt round control floating on the map.
class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandPress(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: sandGlass(c).copyWith(boxShadow: sandGlassShadow(c)),
        child: SandIcon(icon, size: 20, color: c.strain),
      ),
    );
  }
}

/// Mean strap heart rate over kilometre [km] of the track.
String _splitHr(Track t, int km, Map<int, int> hr) {
  final from = (km - 1) * 1000.0, to = km * 1000.0;
  var sum = 0, n = 0;
  for (var i = 0; i < t.points.length; i++) {
    if (t.dist[i] < from || t.dist[i] > to) continue;
    final h = hr[t.points[i].t ~/ 1000];
    if (h != null) {
      sum += h;
      n++;
    }
  }
  return n == 0 ? '–' : '${(sum / n).round()}';
}

String _speed(double? secPerKm) => secPerKm == null ? '–' : '${(3600 / secPerKm).toStringAsFixed(1)} km/h';

/// A finished run, walk or ride: the route coloured by pace, splits, best
/// efforts, climb, heart rate and cadence; GPX out.
class RunSummaryScreen extends StatelessWidget {
  const RunSummaryScreen({super.key, required this.sessionId});
  final int sessionId;

  Future<_RunData?> _load(AppDatabase db) async {
    final s = await db.trainingSessionById(sessionId);
    if (s == null) return null;
    final pts = _pointsOf(s);
    final track = cleanTrack(pts);
    // Earlier best efforts, for PR flags.
    final earlier = <double, double>{};
    for (final o in await db.allTrainingSessions()) {
      if (o.id == s.id || o.sport != s.sport || o.startUtc >= s.startUtc) continue;
      final b = bestEfforts(cleanTrack(_pointsOf(o)));
      b.forEach((k, v) => earlier[k] = earlier.containsKey(k) ? (v < earlier[k]! ? v : earlier[k]!) : v);
    }
    // Strap heart rate for the window, once synced.
    final hrBySec = <int, int>{};
    if (s.endUtc != null) {
      for (final r in await db.strapSamplesBetween(s.startUtc, s.endUtc! + 1)) {
        if (r.hr != null && r.hr! > 0) hrBySec[r.tsEpoch] = r.hr!;
      }
    }
    final steps = s.endUtc == null
        ? null
        : await PhoneMotion.steps(DateTime.fromMillisecondsSinceEpoch(s.startUtc * 1000), DateTime.fromMillisecondsSinceEpoch(s.endUtc! * 1000));
    final extra = _extraOf(s);
    final routeId = extra['routeId'];
    final route = routeId is int ? await db.routeById(routeId) : null;
    final laps = [
      for (final l in (extra['laps'] as List?) ?? const [])
        Lap(((l as List)[0] as num).toDouble(), (l[1] as num).toDouble()),
    ];
    return _RunData(s, pts, track, earlier, hrBySec, steps?.steps, laps, route);
  }

  static Map<String, Object?> _extraOf(TrainingSessionRow s) {
    try {
      return (jsonDecode(s.extra) as Map).cast<String, Object?>();
    } catch (_) {
      return const {};
    }
  }

  static List<TrackPoint> _pointsOf(TrainingSessionRow s) {
    try {
      return [for (final p in (_extraOf(s)['track'] as List?) ?? const []) TrackPoint.fromList(p as List)];
    } catch (_) {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    return FutureBuilder<_RunData?>(
      future: _load(db),
      builder: (context, snap) {
        final d = snap.data;
        if (d == null) return const ReadingPage(children: []);
        final t = d.track;
        final ride = d.s.sport == 'ride';
        final sp = splits(t);
        final best = bestEfforts(t);
        final gain = elevationGain(t.points);
        double? hrAt(int ms) => d.hr[ms ~/ 1000]?.toDouble();
        final hrs = d.hr.values.toList();
        final meanHr = hrs.isEmpty ? null : hrs.reduce((a, b) => a + b) / hrs.length;
        final dec = d.hr.isEmpty ? null : decoupling(t, hrAt);
        final cadence = d.steps == null || t.movingSeconds < 60 ? null : d.steps! / (t.movingSeconds / 60);
        final route = [for (final p in t.points) LatLng(p.lat, p.lon)];
        final lines = [
          if (d.route != null) ...routeOverlay(context, routePoints(d.route!), faint: true).lines,
          ...paceLines(t, slow: c.sleep, fast: c.strain),
        ];
        final markers = [
          if (route.isNotEmpty) MapMarker(route.first, color: c.recovery, ring: c.canvas, size: 12),
          if (route.length >= 2) MapMarker(route.last, color: c.text, ring: c.canvas, size: 12),
        ];

        return ReadingPage(
          children: [
            ReadingHero(
              eyebrow: d.s.title,
              value: Quantity.of((t.distance / 1000).toStringAsFixed(2), 'km'),
              color: c.strain,
              story: '${hhmm(DateTime.fromMillisecondsSinceEpoch(d.s.startUtc * 1000))}, '
                  '${formatDuration(t.movingSeconds)} moving at ${ride ? _speed(t.pace) : '${formatPace(t.pace)} /km'}'
                  '${t.elapsedSeconds - t.movingSeconds > 30 ? ', ${formatDuration(t.elapsedSeconds - t.movingSeconds)} paused' : ''}.',
            ),
            const SizedBox(height: Gap.s16),
            if (route.length >= 2) ...[
              SandPress(
                onTap: () => Navigator.of(context).push(SandRoute(
                  builder: (_) => _RouteMapScreen(title: d.s.title, fit: route, lines: lines, markers: markers),
                )),
                child: ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(24),
                  child: SizedBox(
                    height: 260,
                    child: SandMap(interactive: false, initialFit: route, lines: lines, markers: markers),
                  ),
                ),
              ),
              const SizedBox(height: Gap.s8),
              Row(children: [
                if (d.route != null)
                  Flexible(
                    child: Text('Planned: ${d.route!.name}',
                        overflow: TextOverflow.ellipsis, style: SandType.footnote.copyWith(color: c.textSecondary)),
                  ),
                const Spacer(),
                Text('slower', style: SandType.footnote.copyWith(color: c.sleep)),
                Text('  to  ', style: SandType.footnote.copyWith(color: c.textTertiary)),
                Text('faster', style: SandType.footnote.copyWith(color: c.strain)),
              ]),
            ],
            const SizedBox(height: Gap.s16),
            StatGrid([
              Stat('Moving time', Quantity.of(formatDuration(t.movingSeconds)), c.strain),
              Stat(ride ? 'Average speed' : 'Average pace', Quantity.of(ride ? _speed(t.pace) : formatPace(t.pace), ride ? '' : '/km'), c.strain),
              Stat('Climb', Quantity.of('${gain.round()}', 'm'), c.strain, note: 'from GPS, approximate'),
              if (meanHr != null) Stat('Heart rate', Quantity.of('${meanHr.round()}', 'bpm avg'), c.heart, note: 'from the strap'),
              if (cadence != null && !ride) Stat('Cadence', Quantity.of('${cadence.round()}', 'steps/min'), c.strain, note: 'phone pedometer'),
              if (dec != null)
                Stat('Decoupling', Quantity.of(dec.toStringAsFixed(1), '%'), dec < 5 ? c.recovery : c.load,
                    note: dec < 5 ? 'steady: aerobic endurance holding' : 'heart rate drifted up'),
            ]),
            if (sp.isNotEmpty) ...[
              SandSectionTitle(ride ? 'Kilometres' : 'Splits', top: Gap.s32),
              DataTableView(
                columns: [('Km', false), (ride ? 'Speed' : 'Pace', true), ('Time', true), if (d.hr.isNotEmpty) ('Heart rate', true)],
                rows: [
                  for (final s in sp)
                    [
                      s.meters < 1000 ? '${s.km - 1}.${(s.meters / 100).round()}' : '${s.km}',
                      ride ? _speed(s.pace) : formatPace(s.pace),
                      formatDuration(s.seconds),
                      if (d.hr.isNotEmpty) _splitHr(t, s.km, d.hr),
                    ],
                ],
              ),
            ],
            if (d.laps.isNotEmpty) ...[
              const SandSectionTitle('Laps', top: Gap.s32),
              DataTableView(
                columns: [('Lap', false), ('Distance', true), ('Time', true), (ride ? 'Speed' : 'Pace', true)],
                rows: [
                  for (final (i, l) in _lapRows(d.laps, t).indexed)
                    [
                      '${i + 1}',
                      routeKm(l.meters),
                      formatDuration(l.seconds),
                      l.meters < 20 ? '–' : (ride ? _speed(l.seconds / (l.meters / 1000)) : formatPace(l.seconds / (l.meters / 1000))),
                    ],
                ],
              ),
            ],
            if (best.isNotEmpty && !ride) ...[
              const SandSectionTitle('Best efforts', top: Gap.s32),
              DataTableView(
                columns: const [('Distance', false), ('Time', true), ('Pace', true), ('', false)],
                rows: [
                  for (final e in best.entries)
                    [
                      kBestEffortDistances[e.key]!,
                      formatDuration(e.value),
                      formatPace(e.value / (e.key / 1000)),
                      d.earlier[e.key] == null ? 'first' : (e.value < d.earlier[e.key]! ? 'PR' : ''),
                    ],
                ],
              ),
            ],
            const SizedBox(height: Gap.s32),
            SandGroup(children: [
              SandRow(
                title: 'Export GPX',
                subtitle: 'Saved to Files › SAND, ready for Strava or any app',
                leading: SandIconDot(SandIcons.download, color: c.strain),
                onTap: () async {
                  final dir = await getApplicationDocumentsDirectory();
                  final stamp = DateTime.fromMillisecondsSinceEpoch(d.s.startUtc * 1000).toIso8601String().substring(0, 16).replaceAll(':', '');
                  final f = File('${dir.path}/${d.s.sport}-$stamp.gpx');
                  await f.writeAsString(toGpx(t.points, name: d.s.title, type: ride ? 'cycling' : 'running'));
                  if (context.mounted) {
                    SandToast.show(context, 'Saved ${f.uri.pathSegments.last} to Files › SAND');
                  }
                },
              ),
              if (t.points.length >= 2)
                SandRow(
                  title: 'Save as a route',
                  subtitle: 'Follow it again on another day',
                  leading: SandIconDot(SandIcons.route, color: c.strain),
                  onTap: () async {
                    final name = await askRouteName(context, d.s.title);
                    if (name == null) return;
                    final pts = simplifyRoute([for (final p in t.points) (lat: p.lat, lon: p.lon)]);
                    await db.addRoute(
                      name: name,
                      points: [for (final p in pts) [p.lat, p.lon]],
                      meters: t.distance,
                      sport: d.s.sport,
                    );
                    if (context.mounted) {
                      SandToast.show(context, 'Saved $name to your routes');
                    }
                  },
                ),
              SandRow(
                title: 'Delete',
                titleColor: c.warning,
                leading: SandIconDot(SandIcons.delete, color: c.warning, muted: true),
                onTap: () async {
                  await db.deleteTrainingSession(sessionId);
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            ]),
          ],
        );
      },
    );
  }
}

/// Each lap's own distance and time, plus the stretch after the last lap.
List<Lap> _lapRows(List<Lap> marks, Track t) {
  final out = <Lap>[];
  var m = 0.0, s = 0.0;
  for (final l in [...marks, if (t.movingSeconds - (marks.isEmpty ? 0 : marks.last.seconds) >= 1) Lap(t.distance, t.movingSeconds)]) {
    out.add(Lap(l.meters - m, l.seconds - s));
    (m, s) = (l.meters, l.seconds);
  }
  return out;
}

/// The track as lines coloured from [slow] to [fast] by pace, judged on the
/// middle 80 % of the run's own paces. Neighbouring segments of the same
/// shade (eight shades) share one line, so a long run is a few dozen lines,
/// not thousands.
List<MapLine> paceLines(Track t, {required Color slow, required Color fast, double width = 5}) {
  if (t.points.length < 2) return const [];
  final segPace = <double>[];
  for (var i = 1; i < t.points.length; i++) {
    final dd = t.dist[i] - t.dist[i - 1], ds = t.moving[i] - t.moving[i - 1];
    segPace.add(dd < 1 ? double.nan : ds / (dd / 1000));
  }
  final valid = segPace.where((p) => p.isFinite).toList()..sort();
  int shade(double p) {
    if (valid.length < 5 || !p.isFinite) return 4;
    final lo = valid[(valid.length * 0.1).floor()], hi = valid[(valid.length * 0.9).floor()];
    final f = hi == lo ? 0.5 : (1 - ((p - lo) / (hi - lo))).clamp(0.0, 1.0);
    return (f * 7).round();
  }

  final lines = <MapLine>[];
  var run = [LatLng(t.points[0].lat, t.points[0].lon)];
  var level = shade(segPace[0]);
  for (var i = 1; i < t.points.length; i++) {
    final at = LatLng(t.points[i].lat, t.points[i].lon);
    final l = shade(segPace[i - 1]);
    if (l != level && run.length >= 2) {
      lines.add(MapLine(run, color: Color.lerp(slow, fast, level / 7)!, width: width));
      run = [run.last];
      level = l;
    }
    run.add(at);
  }
  if (run.length >= 2) lines.add(MapLine(run, color: Color.lerp(slow, fast, level / 7)!, width: width));
  return lines;
}

/// The finished route full screen, to pan and zoom.
class _RouteMapScreen extends StatelessWidget {
  const _RouteMapScreen({required this.title, required this.fit, required this.lines, required this.markers});
  final String title;
  final List<LatLng> fit;
  final List<MapLine> lines;
  final List<MapMarker> markers;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return SandLivePage(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.margin, Gap.s4, Gap.margin, Gap.s4),
            child: Row(children: [
              const BackLink('Back'),
              const Spacer(),
              Text(title, style: SandType.headline.copyWith(color: c.text)),
              const Spacer(),
              const SizedBox(width: 60),
            ]),
          ),
          Expanded(child: SandMap(initialFit: fit, lines: lines, markers: markers)),
        ]),
    );
  }
}

class _RunData {
  _RunData(this.s, this.points, this.track, this.earlier, this.hr, this.steps, this.laps, this.route);
  final TrainingSessionRow s;
  final List<TrackPoint> points;
  final Track track;
  final Map<double, double> earlier;
  final Map<int, int> hr;
  final int? steps;
  final List<Lap> laps;
  final RouteRow? route;
}
