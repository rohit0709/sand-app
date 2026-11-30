import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'design/sand_symbols.dart';
import 'data/clock.dart';
import 'data/database.dart';
import 'data/profile.dart';
import 'data/lift_units.dart';
import 'data/training.dart' show closeStaleSessions;
import 'screens/opening.dart' show refillShownKey;

/// Design preview: the app on a copied database with the clock pinned, so a
/// past day can be looked at as if it were now. No strap link.
///
///   flutter build ios --simulator -t lib/main_preview.dart --dart-define=SAND_NOW=2026-10-18T19:30
///   (add --dart-define=SAND_INTRO=true for the opening, refill included, SAND_THEME=light or dark to force one)
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SymbolSheet.load();
  const intro = bool.fromEnvironment('SAND_INTRO');
  // With the opening on, every launch is this morning's first: the refill
  // plays whenever the pinned clock has a morning to pour.
  if (intro) await (await SharedPreferences.getInstance()).remove(refillShownKey);
  const now = String.fromEnvironment('SAND_NOW');
  if (now.isNotEmpty) {
    final pinned = DateTime.parse(now);
    final started = DateTime.now();
    appNow = () => pinned.add(DateTime.now().difference(started));
  }
  final db = openAppDatabase();
  closeStaleSessions(db, appNow());
  loadProfile().then((_) => followWeightLog(db));
  loadLiftUnits();
  loadAppearance().then((_) {
    const theme = String.fromEnvironment('SAND_THEME');
    if (theme.isNotEmpty) appearance.value = theme == 'light' ? ThemeMode.light : ThemeMode.dark;
  });
  runApp(TrainingOsApp(db: db, intro: intro));
}
