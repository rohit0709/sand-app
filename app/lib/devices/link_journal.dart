import 'dart:async';
import 'dart:io' show File, FileMode;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A small log of the link's life, kept for months, so a stretch without
/// data explains itself (docs/metrics/audit-gaps-2026-11.md P-a: nothing told
/// why 26–31 Oct had no download, as the strap log had rotated away). No
/// health values: starts, the times SAND was not running, connects,
/// disconnects, failures and what each download covered. Documents/
/// link-journal.txt, then link-journal-previous.txt past [maxBytes].
class LinkJournal {
  LinkJournal({Future<String?> Function()? folder}) : _folder = folder ?? _documents;

  final Future<String?> Function() _folder;

  /// About 6 months at a few dozen lines a day.
  static const maxBytes = 512 * 1000;

  /// How often SAND marks itself alive while it runs; a longer silence is a
  /// time it was not running (suspended, ended, or not opened).
  static const aliveEvery = Duration(minutes: 5);
  static const _prefAlive = 'journal.alive';

  File? _file;
  Timer? _alive;
  bool _started = false;

  static Future<String?> _documents() async {
    try {
      return (await getApplicationDocumentsDirectory()).path;
    } catch (_) {
      return null; // tests, or no file system: the journal is a convenience
    }
  }

  /// Once per run: the start line, the time not running before it, then the
  /// alive mark every [aliveEvery].
  Future<void> start({DateTime? now}) async {
    if (_started) return;
    _started = true;
    final at = now ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt(_prefAlive);
    final kind = await _launch<String>('kind');
    final expires = await _launch<int>('expires');
    buildExpires = expires == null ? null : DateTime.fromMillisecondsSinceEpoch(expires);
    for (final l in startLines(at, lastAlive: last == null ? null : DateTime.fromMillisecondsSinceEpoch(last), launch: kind, buildExpires: buildExpires)) {
      await write(l, at: at);
    }
    await prefs.setInt(_prefAlive, at.millisecondsSinceEpoch);
    _alive = Timer.periodic(aliveEvery, (_) => markAlive());
  }

  Future<void> markAlive([DateTime? now]) async =>
      (await SharedPreferences.getInstance()).setInt(_prefAlive, (now ?? DateTime.now()).millisecondsSinceEpoch);

  /// When this build stops opening (a 7-day profile from a free personal
  /// team); null when unknown. Read at [start].
  DateTime? buildExpires;

  /// AppDelegate's "sand/launch": `kind` is why iOS started SAND
  /// ("bluetooth" when state restoration relaunched it for the strap,
  /// "location", "background", "opened"); `expires` the build's profile
  /// expiry (ms). Null where nobody answers.
  static Future<T?> _launch<T>(String method) async {
    try {
      return await const MethodChannel('sand/launch').invokeMethod<T>(method);
    } catch (_) {
      return null;
    }
  }

  /// The lines a start writes: the gap since SAND last marked itself alive,
  /// when over three alive marks long, then the start and why it happened.
  @visibleForTesting
  static List<String> startLines(DateTime now, {DateTime? lastAlive, String? launch, DateTime? buildExpires}) => [
        if (lastAlive != null && now.difference(lastAlive) > aliveEvery * 3)
          'not running ${stamp(lastAlive)} → ${stamp(now)} (${span(now.difference(lastAlive))})',
        'start${launch == null ? '' : ' ($launch)'}${buildExpires == null ? '' : ', build expires ${stamp(buildExpires)}'}',
      ];

  /// "2026-10-26 19:56".
  static String stamp(DateTime t) => t.toIso8601String().substring(0, 16).replaceFirst('T', ' ');

  /// "5 d 0 h", "4 h 29 min", "12 min".
  static String span(Duration d) {
    if (d.inHours >= 24) return '${d.inDays} d ${d.inHours % 24} h';
    if (d.inMinutes >= 60) return '${d.inHours} h ${d.inMinutes % 60} min';
    return '${d.inMinutes} min';
  }

  /// "download 08:10:00–10:24:59, 8100 s": what one download covered.
  static String downloadLine(int firstUnix, int lastUnix, int seconds) {
    String hms(int u) => DateTime.fromMillisecondsSinceEpoch(u * 1000).toIso8601String().substring(0, 19).replaceFirst('T', ' ');
    return 'download ${hms(firstUnix)} – ${hms(lastUnix)}, $seconds s';
  }

  /// Appends [line], after every earlier one; never throws.
  Future<void> write(String line, {DateTime? at}) {
    final when = at ?? DateTime.now();
    return _chain = _chain.then((_) async {
      try {
        final f = _file ??= await _open();
        if (f == null) return;
        await f.writeAsString('${stamp(when)} $line\n', mode: FileMode.append, flush: true);
        await markAlive(when);
      } catch (_) {}
    });
  }

  Future<void> _chain = Future.value();

  Future<File?> _open() async {
    final dir = await _folder();
    if (dir == null) return null;
    final f = File('$dir/link-journal.txt');
    if (f.existsSync() && f.lengthSync() > maxBytes) f.renameSync('$dir/link-journal-previous.txt');
    return f;
  }

  void dispose() => _alive?.cancel();
}
