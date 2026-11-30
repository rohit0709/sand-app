import 'package:flutter/material.dart';

import 'app.dart';
import 'design/sand_symbols.dart';
import 'data/database.dart';
import 'data/profile.dart';
import 'data/lift_units.dart';
import 'data/training.dart' show closeStaleSessions;
import 'screens/strap_entry.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SymbolSheet.load();
  final db = openAppDatabase();
  // Sessions left open by mistake would name every later activity.
  closeStaleSessions(db, DateTime.now());
  loadProfile().then((_) => followWeightLog(db));
  loadLiftUnits();
  loadAppearance();
  runApp(TrainingOsApp(db: db));
  // Save strap history to the database, and reconnect a remembered strap.
  strapAutoStart(db);
}
