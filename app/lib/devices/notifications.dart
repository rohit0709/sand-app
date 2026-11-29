import 'dart:async';

import 'package:flutter/services.dart';

/// How much a notification may interrupt (iOS interruption levels; spec §4.3).
/// Passive: no sound, does not wake the screen. Active: the usual sound.
enum NoteLevel { passive, active }

/// Buttons on a notification. The first two run on the phone without opening
/// SAND (the same notification again 30 or 15 min later); `start` opens it.
enum NoteAction { remindIn30, snooze15, start }

/// One local notification. [id] is stable per kind of notification (and per
/// session or bout when there can be several), so scheduling it again
/// replaces it. [route] is the screen it opens: `today`, `sleep`, `activity`,
/// `strap`, `session:<id>`, `tonight` (App maps it; Platform never imports
/// screens).
class SandNote {
  const SandNote({
    required this.id,
    required this.title,
    required this.body,
    required this.thread,
    required this.level,
    required this.route,
    this.actions = const [],
  });

  final String id;
  final String title;
  final String body;

  /// Notifications in one thread are grouped on the lock screen ("strap").
  final String thread;
  final NoteLevel level;
  final String route;
  final List<NoteAction> actions;

  Map<String, Object?> toMap({DateTime? at}) => {
        'id': id,
        'title': title,
        'body': body,
        'thread': thread,
        'level': level.name,
        'route': route,
        'actions': [for (final a in actions) a.name],
        if (at != null) 'at': at.millisecondsSinceEpoch / 1000,
      };

  @override
  String toString() => 'SandNote($id: $title / $body)';
}

/// Whether SAND may show notifications.
enum NotePermission { notAsked, denied, allowed }

/// SAND's local notifications (spec §4.3, request P5), handled natively on
/// iOS (`SandNotes` in `AppDelegate.swift`, channel `sand/notifications`).
/// Elsewhere every call does nothing. [instance] is replaced in tests.
class SandNotifications {
  static SandNotifications instance = SandNotifications();

  static const _channel = MethodChannel('sand/notifications');
  static final _routes = StreamController<String>.broadcast();
  static bool _listening = false;

  /// Shows [n] at [at], or now when [at] is null or past. Replaces a pending
  /// or shown notification with the same id.
  Future<void> schedule(SandNote n, {DateTime? at}) => _call('schedule', n.toMap(at: at));

  /// Withdraws the notification [id], pending or already shown.
  Future<void> cancel(String id) => _call('cancel', {'id': id});

  /// Withdraws every notification in [thread], pending or shown.
  Future<void> cancelAll(String thread) => _call('cancelAll', {'thread': thread});

  /// Ids of the notifications waiting to be shown.
  Future<Set<String>> pending() async => {...?(await _call<List<Object?>>('pending'))?.whereType<String>()};

  /// The system prompt (only shows once; afterwards it answers at once).
  /// Never provisional (owner, 2026-10-31): battery alerts must be heard.
  Future<bool> requestPermission() async => await _call<bool>('permission') ?? false;

  Future<NotePermission> permission() async => switch (await _call<String>('status')) {
        'authorized' || 'provisional' || 'ephemeral' => NotePermission.allowed,
        'denied' => NotePermission.denied,
        _ => NotePermission.notAsked,
      };

  /// N5 "SAND was closed": armed while a strap is kept in sync, so quitting
  /// SAND then schedules it natively (`applicationWillTerminate`).
  Future<void> closedReminder(bool armed) => _call('closedReminder', {'on': armed});

  /// Routes of tapped notifications, while SAND runs.
  Stream<String> get routes {
    if (!_listening) {
      _listening = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'open' && call.arguments is String) _routes.add(call.arguments as String);
      });
    }
    return _routes.stream;
  }

  /// The route of the notification whose tap launched SAND, once.
  Future<String?> launchRoute() => _call<String>('launchRoute');

  static Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null; // not iOS, or a test
    } on PlatformException {
      return null; // notifications unavailable; nothing else depends on them
    }
  }
}
