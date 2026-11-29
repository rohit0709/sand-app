import 'package:flutter/services.dart';

/// Location permission as SAND sees it.
enum PlacesPermission { always, whenInUse, denied, notDetermined, unavailable }

/// iOS visit monitoring (`AppDelegate.swift`, SandPlaces): places you spend
/// time at, delivered in the background at low power. Elsewhere every call
/// returns unavailable or empty.
abstract final class PhonePlaces {
  static const _channel = MethodChannel('sand/places');

  static Future<PlacesPermission> status() async => _parse(await _call<String>('status'));

  /// Asks for "Always". Resolves with the answer, or the current status if
  /// iOS shows nothing (already decided) within a minute.
  static Future<PlacesPermission> request() async =>
      _parse(await _call<String>('request').timeout(const Duration(minutes: 1), onTimeout: () => null) ??
          await _call<String>('status'));

  /// Visits stored on the phone that ended at or after [since] (or are still
  /// going on).
  static Future<List<PhoneVisit>> visits(DateTime since) async {
    final list = await _call<List<Object?>>('visits', {'since': since.millisecondsSinceEpoch / 1000});
    if (list == null) return const [];
    return [
      for (final e in list)
        if (e is Map)
          PhoneVisit(
            arrive: _time(e['arrive']),
            depart: _time(e['depart']),
            lat: (e['lat'] as num).toDouble(),
            lon: (e['lon'] as num).toDouble(),
            accuracyM: (e['acc'] as num?)?.toDouble() ?? 100,
          ),
    ];
  }

  /// One location fix now, for naming the place you are at.
  static Future<({double lat, double lon, double accuracyM})?> current() async {
    final m = await _call<Map<Object?, Object?>>('current')
        .timeout(const Duration(seconds: 20), onTimeout: () => null);
    if (m == null) return null;
    return (lat: (m['lat'] as num).toDouble(), lon: (m['lon'] as num).toDouble(), accuracyM: (m['acc'] as num).toDouble());
  }

  static DateTime? _time(Object? v) => v is num ? DateTime.fromMillisecondsSinceEpoch((v * 1000).round()) : null;

  static PlacesPermission _parse(String? s) => switch (s) {
        'always' => PlacesPermission.always,
        'whenInUse' => PlacesPermission.whenInUse,
        'denied' => PlacesPermission.denied,
        'notDetermined' => PlacesPermission.notDetermined,
        _ => PlacesPermission.unavailable,
      };

  static Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

class PhoneVisit {
  const PhoneVisit({this.arrive, this.depart, required this.lat, required this.lon, required this.accuracyM});
  final DateTime? arrive;
  final DateTime? depart;
  final double lat;
  final double lon;
  final double accuracyM;
}
