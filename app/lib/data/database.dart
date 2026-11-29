import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/widgets.dart';
import 'package:store/store.dart';

/// Opens the on-device database: a file on phones and desktops, browser
/// storage (SQLite compiled to WebAssembly) on the web.
AppDatabase openAppDatabase() => AppDatabase(
  driftDatabase(
    name: 'training_os',
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
    ),
  ),
);

/// Makes the database available to every screen.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.db, required super.child});

  final AppDatabase db;

  static AppDatabase dbOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.db;

  @override
  bool updateShouldNotify(AppScope oldWidget) => db != oldWidget.db;
}
