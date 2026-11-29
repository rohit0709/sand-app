import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:metrics/metrics.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';
import 'package:training_os/data/database.dart';
import 'package:training_os/design/sand_map.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/training/routes.dart';
import 'package:training_os/screens/training/run_screen.dart';

import 'support.dart';

/// A home with one button that opens [screen], keeping what it returns.
class _Launcher extends StatelessWidget {
  const _Launcher(this.screen, this.result);
  final Widget screen;
  final List<Object?> result;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async => result.add(await Navigator.of(context).push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen))),
            child: const Text('open'),
          ),
        ),
      );
}

Future<void> _pump(WidgetTester tester, AppDatabase db, Widget screen, {List<Object?>? result}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SandMap.tiles = false;
  addTearDown(() => SandMap.tiles = true);
  await tester.pumpWidget(AppScope(
    db: db,
    child: MaterialApp(theme: signalTheme(SignalColors.dark), home: _Launcher(screen, result ?? [])),
  ));
  await tester.tap(find.text('open'));
  await settleWithDb(tester);
}

/// Taps the map [dx], [dy] from its centre, waiting out the double-tap window.
Future<void> _tapMap(WidgetTester tester, double dx, double dy) async {
  await tester.tapAt(tester.getCenter(find.byType(FlutterMap)) + Offset(dx, dy));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

String _distance(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('route-distance'))).data!;

void main() {
  testWidgets('the route editor: tap points, see the distance, undo, loop, save with a name', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final result = <Object?>[];
    await _pump(tester, db, const RoutePlanScreen(center: LatLng(12.97, 77.59), sport: 'run'), result: result);

    expect(find.text('Tap the map where the route starts'), findsOneWidget);
    expect(_distance(tester), '0 m');

    await _tapMap(tester, -100, 80);
    expect(find.text('Tap the next turn'), findsOneWidget);
    await _tapMap(tester, 0, -80);
    await _tapMap(tester, 100, 80);
    expect(find.text('3 points'), findsOneWidget);
    final three = _distance(tester);
    expect(three, isNot('0 m'));

    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(find.text('2 points'), findsOneWidget);
    expect(_distance(tester), isNot(three));

    await tester.tap(find.text('Loop'));
    await tester.pump();
    expect(find.text('3 points'), findsOneWidget);

    await tester.tap(find.text('Save route'));
    await tester.pumpAndSettle();
    expect(find.text('Name the route'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('route-name')), 'Lake loop');
    await tester.tap(find.text('Save'));
    await settleWithDb(tester);

    final routes = (await tester.runAsync(db.allRoutes))!;
    expect(routes.single.name, 'Lake loop');
    expect(routes.single.sport, 'run');
    expect(routes.single.source, 'drawn');
    final pts = routePoints(routes.single);
    expect(pts.length, 3);
    expect(pts.first, pts.last); // a loop
    expect(routes.single.meters, closeTo(routeLength(toLatLon(pts)), 0.01));
    expect(result.single, routes.single.id);
    expectClean(tester, 'editor');
    await unmount(tester, db);
  });

  testWidgets('saved routes: listed, renamed, deleted; GPX imports as a route', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() async {
      await db.addRoute(name: 'Drawn one', points: [[12.97, 77.59], [12.98, 77.59]], meters: 1112);
      await saveGpxRoute(
        db,
        '<gpx><trk><name>Sunday long</name><trkseg>'
        '${[for (var i = 0; i <= 50; i++) '<trkpt lat="${12.9 + i * 0.001}" lon="77.5"/>'].join()}'
        '</trkseg></trk></gpx>',
        fileName: 'sunday.gpx',
      );
    });
    await _pump(tester, db, const RoutesScreen());

    expect(find.text('Sunday long'), findsOneWidget);
    expect(find.text('Imported'), findsOneWidget);
    expect(find.text('5.56 km'), findsOneWidget);
    expect(find.text('Drawn one'), findsOneWidget);
    expect(find.text('1.11 km'), findsOneWidget);

    // A straight imported track is kept as its two ends.
    final gpx = (await tester.runAsync(db.allRoutes))!.firstWhere((r) => r.source == 'gpx');
    expect((jsonDecode(gpx.points) as List).length, 2);

    await tester.tap(find.text('Drawn one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('route-name')), 'Park lap');
    await tester.tap(find.text('Save'));
    await settleWithDb(tester);
    expect(find.text('Park lap'), findsOneWidget);

    await tester.tap(find.text('Sunday long'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await settleWithDb(tester);
    expect(find.text('Sunday long'), findsNothing);
    expect((await tester.runAsync(db.allRoutes))!.map((r) => r.name), ['Park lap']);
    expectClean(tester, 'routes');
    await unmount(tester, db);
  });

  testWidgets('the run screen shows a chosen route and remembers the audio switch', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    final id = (await tester.runAsync(() => db.addRoute(name: 'River', points: [[12.97, 77.59], [12.98, 77.59]], meters: 1112)))!;
    final route = (await tester.runAsync(() => db.routeById(id)))!;
    await _pump(tester, db, RunScreen(sport: 'run', route: route));

    expect(find.text('River'), findsOneWidget);
    expect(find.text('1.11 km'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    final map = tester.widget<SandMap>(find.byType(SandMap));
    expect(map.lines.single.points.length, 2); // the planned route

    await tester.tap(find.byKey(const ValueKey('audio-cues')));
    await settleWithDb(tester);
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
    expect(prefs.getBool(kAudioCuesPref), isFalse);
    expectClean(tester, 'run');
    await unmount(tester, db);
  });

  test('spoken cues', () {
    expect(spokenDuration(312), '5 minutes 12 seconds');
    expect(spokenDuration(3600), '1 hour');
    expect(spokenDuration(61), '1 minute 1 second');
    expect(kmCue(km: 1, movingSeconds: 312, splitSeconds: 312, ride: false, hr: 152),
        '1 kilometre. Time 5 minutes 12 seconds. Pace 5 minutes 12 seconds per kilometre. Heart rate 152.');
    expect(kmCue(km: 3, movingSeconds: 600, splitSeconds: 120, ride: true),
        '3 kilometres. Time 10 minutes. Speed 30.0 kilometres an hour.');
  });

  test('pace lines: one line per stretch of the same shade, joined end to end', () {
    // 2 km steady then 1 km much faster.
    final pts = [
      for (var s = 0; s <= 600; s++) TrackPoint(t: s * 1000, lat: 12.97 + 3.33 * s / 111195, lon: 77.59, accuracy: 5),
      for (var s = 1; s <= 200; s++)
        TrackPoint(t: (600 + s) * 1000, lat: 12.97 + (3.33 * 600 + 5 * s) / 111195, lon: 77.59, accuracy: 5),
    ];
    final t = cleanTrack(pts);
    final lines = paceLines(t, slow: const Color(0xFF0000FF), fast: const Color(0xFFFF0000));
    expect(lines.length, lessThan(10));
    expect(lines.length, greaterThan(1));
    for (var i = 1; i < lines.length; i++) {
      expect(lines[i].points.first, lines[i - 1].points.last);
    }
    expect(lines.fold<int>(0, (n, l) => n + l.points.length - 1), t.points.length - 1);
  });
}
