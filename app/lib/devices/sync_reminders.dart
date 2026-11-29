import 'notifications.dart';

/// N5 "SAND was closed" (docs/design/data-gaps-and-notifications.md §4.2):
/// while a strap is kept in sync, quitting SAND schedules a notification a
/// few seconds out asking to reopen it (`applicationWillTerminate` in
/// `AppDelegate.swift`, through [SandNotifications]).
///
/// The 15-minute "SAND is not syncing" reminder is retired (owner,
/// 2026-10-31): the strap keeps recording, and N4 "Strap not seen" takes over
/// at 6 h (devices/notify).
abstract final class SyncReminders {
  static bool? _armed;

  /// Data arrived from the strap: quitting SAND now would stop the syncing.
  static void heard() {
    if (_armed == true) return;
    _armed = true;
    SandNotifications.instance.closedReminder(true);
  }

  /// No strap to keep in sync (forgotten, or disconnected on purpose).
  static void stand() {
    if (_armed == false) return;
    _armed = false;
    SandNotifications.instance.closedReminder(false);
  }
}
