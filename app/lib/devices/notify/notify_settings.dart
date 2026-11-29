import 'package:shared_preferences/shared_preferences.dart';

/// Which notifications are on (docs/design/data-gaps-and-notifications.md
/// §4.2, §4.4): one switch per N-number, in SharedPreferences under
/// `notify.<id>` (for example `notify.N1`). App's You › Notifications page
/// reads and writes them; the engine obeys them.
class NotifySettings {
  NotifySettings(this._prefs);

  final SharedPreferences _prefs;

  /// The defaults from spec §4.2. N5 "SAND was closed" is always on while a
  /// strap is paired (§4.4 footnote), so it has no switch.
  static const defaults = <String, bool>{
    'N1': true, // Charge before bed
    'N2': true, // Strap battery low
    'N3': true, // Strap probably flat
    'N4': true, // Strap not seen (6 h)
    'N6': true, // Strap memory filling (waits on P4)
    'N7': false, // Strap off at bedtime
    'N8': false, // Download stalled
    'N9': true, // Morning Reserve
    'N10': true, // Wind down
    'N11': false, // Session reminder
    'N12': false, // Strap back
    'N13': false, // Illness watch (until Science validates it)
    'N14': false, // Evening check
    'N15': true, // Activity detected
    'N16': false, // Session start prompt
    'N17': false, // Today's room used
  };

  static String key(String id) => 'notify.$id';

  static Future<NotifySettings> load() async => NotifySettings(await SharedPreferences.getInstance());

  bool on(String id) => _prefs.getBool(key(id)) ?? defaults[id] ?? false;

  Future<void> set(String id, bool value) => _prefs.setBool(key(id), value);

  /// Writes the defaults for switches never set, so they show in storage.
  Future<void> writeDefaults() async {
    for (final e in defaults.entries) {
      if (_prefs.getBool(key(e.key)) == null) await _prefs.setBool(key(e.key), e.value);
    }
  }
}
