import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

void main() {
  test('saves, lists newest first, renames and deletes routes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final a = await db.addRoute(name: 'River loop', points: [[12.97, 77.59], [12.98, 77.60]], meters: 1520, sport: 'run');
    final b = await db.addRoute(name: 'Hill', points: [[12.9, 77.5], [12.91, 77.5]], meters: 1110, source: 'gpx');
    final all = await db.allRoutes();
    expect(all.map((r) => r.id), [b, a]);
    expect(all.last.sport, 'run');
    expect(all.first.source, 'gpx');
    expect(jsonDecode(all.last.points), [[12.97, 77.59], [12.98, 77.60]]);

    await db.renameRoute(a, 'River loop, long');
    await db.updateRoutePoints(a, [[1.0, 2.0], [1.0, 2.01], [1.0, 2.02]], 2200);
    final r = await db.routeById(a);
    expect(r!.name, 'River loop, long');
    expect(r.meters, 2200);
    expect((jsonDecode(r.points) as List).length, 3);

    await db.deleteRoute(b);
    expect((await db.watchRoutes().first).map((r) => r.id), [a]);
  });

  test('a version 8 database gains the routes and motion tables and keeps its data', () async {
    final dir = await Directory.systemTemp.createTemp('sand_store');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    // Build today's schema, then take it back to v8: no routes table.
    final fresh = AppDatabase(NativeDatabase(file));
    await fresh.addProgram(name: 'Base', startDay: '2026-10-01');
    await fresh.customStatement('DROP TABLE routes');
    await fresh.customStatement('DROP TABLE motion_seconds');
    await fresh.customStatement('DROP TABLE motion_captures');
    for (final t in ['strap_devices', 'strap_hours', 'raw_hours', 'plan_changes']) {
      await fresh.customStatement('DROP TABLE $t');
    }
    await fresh.customStatement('PRAGMA user_version = 8');
    await fresh.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.allPrograms()).single.name, 'Base');
    final id = await db.addRoute(name: 'After upgrade', points: [[0.0, 0.0], [0.0, 0.01]], meters: 1112);
    expect((await db.routeById(id))!.name, 'After upgrade');
    final v = await db.customSelect('PRAGMA user_version').getSingle();
    expect(v.data.values.first, db.schemaVersion);
    // v10 added motion capture on the way.
    expect(await db.startMotionCapture('strap', 1), greaterThan(0));
  });
}
