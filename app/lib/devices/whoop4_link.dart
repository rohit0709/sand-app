// Direct Bluetooth link to a WHOOP strap, 4.0 or 5.0: scan, connect,
// subscribe, start live heart rate, download history and decode what comes
// back. Everything about the strap's bytes lives in packages/strap; the
// sequence here follows docs/devices/whoop-protocol.md (§4 start-up, §5
// download, §7 quirks). The two generations differ only where [family] says.

import 'dart:async';
import 'dart:io' show File, FileMode, IOSink, Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:model/model.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:strap/strap.dart';

import 'battery_life.dart';
import 'link_journal.dart';
import 'strap_contact.dart';

/// Saves one batch of strap history. Must complete (data durably stored)
/// before the batch is confirmed to the strap, which then deletes it.
typedef StrapBatchSink = Future<void> Function(List<StrapSample> samples, List<RawStrapRecord> raws);

/// A decoded strap second as a stored sample.
StrapSample strapSampleOf(StrapSecond s, String deviceId) {
  final g = s.gravity;
  return StrapSample(
    deviceId: deviceId,
    tsEpoch: s.unix,
    hr: s.hr,
    rrMs: List<int>.of(s.rrMs),
    accelX: g?[0],
    accelY: g?[1],
    accelZ: g?[2],
    ppgGreen: s.ppgGreen,
    opticalRaw: s.opticalRaw,
    ambientRaw: s.ambientRaw,
    skinTempC: s.skinTempC,
    layoutVersion: s.layout,
  );
}

/// `waiting`: a standing connection request is armed with the OS; the link
/// comes up by itself as soon as the remembered strap is in range.
enum LinkPhase { idle, waiting, connecting, discovering, subscribing, live, disconnecting }

const _prefId = 'strap.remoteId';
const _prefBattery = 'strap.batteryHistory';
const _prefName = 'strap.name';
const _prefFamily = 'strap.family';
const _prefContact = 'strap.lastContact';
const _prefAway = 'strap.awaySpans';

class FoundStrap {
  FoundStrap(this.device, this.name, this.rssi, {this.family = StrapGen.whoop4});
  final BluetoothDevice device;
  final String name;
  final int rssi;

  /// Which WHOOP generation it advertised.
  final StrapGen family;
}

class Whoop4Link extends ChangeNotifier {
  /// Bluetooth is only touched on first use, so merely showing the strap's
  /// status never triggers the system Bluetooth permission prompt.
  void _ensureAdapter() {
    if (_adapterSub == null) {
      // Must be the first Bluetooth call. iOS state restoration: if the
      // system ends the app while the strap connection is pending, iOS
      // relaunches it in the background when the strap has something to
      // say. (A user swipe-quit is the exception: iOS never relaunches then.)
      FlutterBluePlus.setOptions(restoreState: true).catchError((Object e) => _log('restore option: $e'));
    }
    _adapterSub ??= FlutterBluePlus.adapterState.listen((s) {
      adapterState = s;
      _log('adapter: ${s.name}');
      notifyListeners();
    });
  }

  // ── Observable state ──────────────────────────────────────────────────────
  BluetoothAdapterState adapterState = BluetoothAdapterState.unknown;
  bool scanning = false;
  final Map<String, FoundStrap> found = {};
  BluetoothDevice? device;
  LinkPhase phase = LinkPhase.idle;

  /// WHOOP generation of the connected (or remembered) strap.
  StrapGen family = StrapGen.whoop4;
  String get modelName => family.label;
  Commands get _cmd => Commands(family);

  /// WHOOP 5.0's HELLO reply: serial, firmware, battery, wrist, clock.
  Hello? hello;

  /// Latest HR from the strap's own realtime packets (0x28).
  int? hr;
  DateTime? hrAt;
  bool? wearing;

  /// Latest HR from the standard Heart Rate Service, if the strap exposes it.
  int? hrsHr;
  DateTime? hrsAt;

  /// Most recent R-R intervals (ms), newest last.
  final List<int> rr = [];

  // ── Battery ──
  /// Strap battery, 0–100 %, from GET_BATTERY_LEVEL or a fresh BATTERY_LEVEL event.
  double? batteryPct;

  /// Strap battery voltage in millivolts, when a BATTERY_LEVEL event gave it.
  int? batteryMv;

  /// True while the strap is taking charge from its battery pack. With the
  /// pack on and the strap full this is false.
  bool? charging;

  /// True when the battery pack is attached.
  bool? packAttached;

  /// Recent battery readings, for the time-left estimate. Kept across app
  /// restarts so the estimate does not start from zero each time.
  BatteryLife _life = BatteryLife();
  bool _lifeLoaded = false;

  /// Hours of battery left at the recent rate, or null while learning it.
  double? get batteryHoursLeft => charging == true ? null : _life.hoursLeft(pct: batteryPct);

  /// The measured drain, % per hour, kept across charges; null while learning.
  double? get batteryDrainPerHour => _life.drainPerHour();

  void _noteBattery() {
    final pct = batteryPct;
    if (pct == null) return;
    _life.add(DateTime.now().millisecondsSinceEpoch ~/ 1000, pct, charging: charging == true);
    if (_lifeLoaded) {
      SharedPreferences.getInstance().then((p) => p.setString(_prefBattery, _life.toJson()));
    }
  }

  // Strap time (unix s) of the event behind [charging] and [packAttached].
  // The newest event wins, whatever order events arrive in.
  int _chargingTs = 0;
  int _packTs = 0;

  // Old events replayed during a history download. They are applied when the
  // download ends (if nothing newer arrived), so the state does not flicker
  // through months of old plug-ins while the backlog drains.
  (bool, int)? _replayCharging;
  (bool, int)? _replayPack;
  DateTime? batteryAt;

  // ── Contact ──
  /// When this phone last heard from the strap, and its state then. Updated
  /// on frames at most once a minute (sooner when the state changes) and kept
  /// across restarts. Not the end of the last download: that is [lastSyncAt].
  StrapContact? lastContact;
  bool _contactLoaded = false;

  /// Silences of at least [awayAfter] between two contacts, waiting to be
  /// worked into the gaps record (devices/strap_gaps.dart), oldest first.
  final List<AwaySpan> awaySpans = [];
  static const awayAfter = Duration(minutes: 10);

  /// When frames last showed the strap's clock ahead of the phone, which it
  /// is after running flat until SET_CLOCK (evidence of flat, spec §2.2).
  DateTime? clockWrongAt;

  void _touchContact([DateTime? at]) {
    final now = at ?? DateTime.now();
    final c = StrapContact(at: now, pct: batteryPct, charging: charging, worn: wearing);
    final prev = lastContact;
    if (prev != null && now.difference(prev.at) < const Duration(minutes: 1) && prev.sameState(c)) return;
    lastContact = c;
    if (!_contactLoaded) return;
    var awayChanged = false;
    if (prev != null && now.difference(prev.at) >= awayAfter) {
      awaySpans.add(AwaySpan(prev.at, now,
          pctBefore: prev.pct, hoursLeftBefore: prev.charging == true ? null : _life.hoursLeft(pct: prev.pct)));
      if (awaySpans.length > 50) awaySpans.removeAt(0);
      awayChanged = true;
      _log('contact back after ${now.difference(prev.at).inMinutes} min (last ${prev.pct?.round()} %)');
    }
    // Charging soon after coming back: the strap was probably put on its pack flat.
    final last = awaySpans.lastOrNull;
    if (charging == true && last != null && !last.charging && now.difference(last.to) < const Duration(minutes: 30)) {
      last.charging = true;
      awayChanged = true;
    }
    SharedPreferences.getInstance().then((p) {
      p.setString(_prefContact, c.toJson());
      if (awayChanged) p.setString(_prefAway, AwaySpan.listToJson(awaySpans));
    });
  }

  /// Something from the strap was dated ahead of the phone.
  void _clockWrong([DateTime? at]) {
    final now = at ?? DateTime.now();
    final first = clockWrongAt == null || now.difference(clockWrongAt!) > const Duration(minutes: 30);
    clockWrongAt = now;
    if (first) {
      _log('strap clock ahead of the phone (it was probably flat)');
      journal.write('strap clock ahead of the phone');
    }
    final last = awaySpans.lastOrNull;
    if (last != null && !last.clockWrong && now.difference(last.to) < const Duration(hours: 1)) {
      last.clockWrong = true;
      if (_contactLoaded) SharedPreferences.getInstance().then((p) => p.setString(_prefAway, AwaySpan.listToJson(awaySpans)));
    }
  }

  /// Drops the away spans up to [until], once they are in the gaps record.
  Future<void> clearAwaySpans(DateTime until) async {
    awaySpans.removeWhere((a) => !a.to.isAfter(until));
    (await SharedPreferences.getInstance()).setString(_prefAway, AwaySpan.listToJson(awaySpans));
  }

  // ── History download ──
  /// Where downloaded history is saved. Without it, nothing is confirmed to
  /// the strap, so it never deletes data we did not keep.
  StrapBatchSink? onBatch;
  bool syncing = false;
  int syncedRecords = 0;
  DateTime? lastSyncAt;
  String? syncError;

  // What the running download has saved, for the journal.
  int? _downloadFirst, _downloadLast;
  int _downloadSeconds = 0;
  final List<StrapSample> _pendingSamples = [];
  final List<RawStrapRecord> _pendingRaws = [];
  Future<void> _ackChain = Future.value();
  bool _batchHadBadFrame = false;
  Timer? _syncTimer;
  Timer? _syncWatchdog;
  // Completes when the running download ends. Other commands wait for it:
  // a battery query written mid-batch makes the strap drop that batch, or
  // ignore our confirmation of it, and the download stalls (2026-10-20 log).
  Completer<void>? _syncIdle;
  static const _historyOpcodes = {Op.sendHistory, Op.historyResult, Op.getDataRange};

  Timer? _batteryPoll;

  /// Set when iOS refuses the connection because it holds an old pairing
  /// the strap has since dropped (CBError peerRemovedPairingInformation).
  /// Only the user can fix this, in the phone's Bluetooth settings.
  bool stalePairing = false;

  int framesOk = 0;
  int framesBad = 0;
  final List<String> log = [];

  // ── Internals ─────────────────────────────────────────────────────────────
  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  final List<StreamSubscription<List<int>>> _notifySubs = [];
  final Map<String, FrameReader> _readers = {};
  BluetoothCharacteristic? _cmdTo;
  int _seq = 0x10;

  // The strap log is also appended to Documents/strap-log.txt, so it can be
  // read from the Files app or pulled to a Mac while decoding new fields.
  // devicectl copies only the first 10 MB of a file, so past 4 MB the log
  // moves to strap-log-previous.txt and a new one starts; both stay pullable.
  IOSink? _logFile;
  bool _logFileOpening = false;
  int _logLines = 0;
  static const _logMaxBytes = 4 * 1000 * 1000;

  Future<void> _openLogFile() async {
    if (_logFile != null || _logFileOpening) return;
    _logFileOpening = true;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/strap-log.txt');
      if (file.existsSync() && file.lengthSync() > _logMaxBytes) {
        file.renameSync('${dir.path}/strap-log-previous.txt');
      }
      _logFile = file.openWrite(mode: FileMode.append);
    } catch (_) {
      // Logging to a file is a convenience; never let it break the link.
    }
    _logFileOpening = false;
  }

  // A link can stay up for days; check the size now and then, not only at
  // the first line.
  Future<void> _rollLogFile() async {
    final sink = _logFile;
    if (sink == null) return;
    _logFile = null;
    try {
      await sink.flush();
      await sink.close();
    } catch (_) {}
    await _openLogFile();
  }

  /// Adds a line to the strap log from outside the link (storage upkeep).
  void note(String line) => _log(line);

  void _log(String line) {
    final now = DateTime.now();
    final t = now.toIso8601String().substring(11, 23);
    final entry = '$t $line';
    debugPrint('[strap] $entry');
    _openLogFile();
    _logFile?.writeln('${now.toIso8601String().substring(0, 10)} $entry');
    if (++_logLines % 20000 == 0) _rollLogFile();
    log.insert(0, entry);
    if (log.length > 400) log.removeLast();
    notifyListeners();
  }

  // ── Motion stream (spec 44, step 0) ───────────────────────────────────────
  // The strap's 100 Hz accelerometer, streamed live while something (the
  // capture service) asks for it. WHOOP 4.0 sends an R10 packet a second
  // (100 samples per axis) plus an R11 that is not motion and is dropped.
  // Measured cost at a desk: about 0.3 % strap battery an hour (spec 44, E1).

  /// Called with each decoded motion packet while streaming.
  void Function(MotionSecond motion)? onMotion;
  bool motionStreaming = false;
  DateTime? motionStreamSince;
  int motionFrames = 0;
  Timer? _motionRearm;
  static const _prefMotion = 'motion_experiment_on';

  /// Starts the live motion stream. On WHOOP 5.0 the strap bounds it itself
  /// (30 min) and it is renewed every 25 min, so a dead app cannot leave it on.
  Future<void> startMotionStream() async {
    if (motionStreaming || phase != LinkPhase.live) return;
    motionStreaming = true;
    motionStreamSince = DateTime.now();
    motionFrames = 0;
    (await SharedPreferences.getInstance()).setBool(_prefMotion, true);
    await _motionOn();
    _motionRearm?.cancel();
    if (family == StrapGen.whoop5) {
      _motionRearm = Timer.periodic(const Duration(minutes: 25), (_) => _motionOn());
    }
    // If nothing arrives, also switch on the IMU stream.
    Timer(const Duration(seconds: 10), () async {
      if (motionStreaming && motionFrames == 0) await _send(_cmd.imuMode(_nextSeq(), true));
    });
    _log('motion stream: on');
    notifyListeners();
  }

  Future<void> stopMotionStream() async {
    if (!motionStreaming) return;
    motionStreaming = false;
    _motionRearm?.cancel();
    await _motionOff();
    _log('motion stream: off after $motionFrames frames');
    notifyListeners();
  }

  Future<void> _motionOn() => _send(family == StrapGen.whoop5
      ? _cmd.startRawData(_nextSeq(), const Duration(minutes: 30))
      : _cmd.r10r11(_nextSeq(), true));

  /// Switch every motion stream off. Also sent on connect after a stream the
  /// app did not stop (killed mid-capture).
  Future<void> _motionOff() async {
    (await SharedPreferences.getInstance()).setBool(_prefMotion, false);
    if (_cmdTo == null) return;
    await _send(family == StrapGen.whoop5 ? _cmd.stopRawData(_nextSeq()) : _cmd.r10r11(_nextSeq(), false));
    await _send(_cmd.imuMode(_nextSeq(), false));
  }

  void _onMotionFrame(Frame f) {
    final m = readMotion(f.inner);
    if (m == null) return; // R11 and other non-motion packets
    motionFrames++;
    if (motionFrames == 1) _log('motion stream: first frame, ${f.inner.length} B, ${m.x.length} samples');
    onMotion?.call(m);
  }

  // ── Scan ──────────────────────────────────────────────────────────────────
  Future<void> scan() async {
    if (scanning) return;
    _ensureAdapter();
    found.clear();
    scanning = true;
    if (adapterState != BluetoothAdapterState.on) {
      // Stays "unknown" until the user answers the macOS permission prompt.
      _log('scan: waiting for Bluetooth (now ${adapterState.name})');
      try {
        await FlutterBluePlus.adapterState
            .where((s) => s == BluetoothAdapterState.on)
            .first
            .timeout(const Duration(seconds: 60));
      } on TimeoutException {
        _log('scan: Bluetooth never turned on (${adapterState.name})');
        scanning = false;
        notifyListeners();
        return;
      }
    }
    _log('scan: starting (10 s)');
    _scanSub?.cancel();
    _scanSub = FlutterBluePlus.onScanResults.listen((results) {
      for (final r in results) {
        final name = r.advertisementData.advName.isNotEmpty ? r.advertisementData.advName : r.device.platformName;
        final uuids = r.advertisementData.serviceUuids.map((u) => u.str128.toLowerCase());
        final gen5 = uuids.any((u) => u.startsWith(StrapGen.whoop5.uuids.scanPrefix));
        final hasService = gen5 || uuids.any((u) => u.startsWith(StrapGen.whoop4.uuids.scanPrefix));
        if (!hasService && !name.toUpperCase().contains('WHOOP')) continue;
        final id = r.device.remoteId.str;
        if (!found.containsKey(id)) _log('scan: found "$name" $id rssi ${r.rssi}${gen5 ? ' (WHOOP 5.0)' : ''}');
        found[id] = FoundStrap(r.device, name.isEmpty ? '(no name)' : name, r.rssi,
            family: gen5 ? StrapGen.whoop5 : StrapGen.whoop4);
      }
      notifyListeners();
    }, onError: (Object e) => _log('scan error: $e'));
    try {
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));
      await FlutterBluePlus.isScanning.where((s) => !s).first;
    } catch (e) {
      _log('scan failed: $e');
    }
    scanning = false;
    _log('scan: done, ${found.length} strap(s)');
  }

  // ── Connect ───────────────────────────────────────────────────────────────
  /// The remembered strap, if one has been paired before.
  String? savedId;
  String? savedName;

  /// Completes once [resume] has read the remembered strap from storage.
  final savedLoaded = Completer<void>();

  /// True after the user pressed Disconnect: no automatic reconnect until the
  /// next Connect or app start.
  bool _userStopped = false;

  /// True after the user pressed Disconnect (until the next Connect).
  bool get userStopped => _userStopped;
  int _rearmFailures = 0;
  AppLifecycleListener? _lifecycle;

  /// The link's life, kept for months (devices/link_journal.dart).
  final LinkJournal journal = LinkJournal();

  /// On app start: if a strap was paired before, arm a standing connection so
  /// it connects by itself whenever it is in range. Does nothing (and never
  /// touches Bluetooth) if no strap was ever paired.
  Future<void> resume() async {
    unawaited(journal.start());
    final prefs = await SharedPreferences.getInstance();
    savedId = prefs.getString(_prefId);
    savedName = prefs.getString(_prefName);
    family = prefs.getString(_prefFamily) == 'gen5' ? StrapGen.whoop5 : StrapGen.whoop4;
    if (!_lifeLoaded) {
      final restored = BatteryLife.fromJson(prefs.getString(_prefBattery));
      for (final p in _life.points) {
        restored.add(p.$1, p.$2, charging: false);
      }
      _life = restored;
      _lifeLoaded = true;
    }
    if (!_contactLoaded) {
      lastContact ??= StrapContact.fromJson(prefs.getString(_prefContact));
      awaySpans.insertAll(0, AwaySpan.listFromJson(prefs.getString(_prefAway)));
      _contactLoaded = true;
    }
    if (!savedLoaded.isCompleted) savedLoaded.complete();
    notifyListeners();
    if (savedId == null) return;
    _userStopped = false;
    _lifecycle ??= AppLifecycleListener(onResume: _onForeground);
    _ensureAdapter();
    await FlutterBluePlus.adapterState.where((s) => s == BluetoothAdapterState.on).first;
    if (phase == LinkPhase.idle) await connect(BluetoothDevice.fromId(savedId!), auto: true);
  }

  /// Forget the remembered strap: no more automatic connections.
  Future<void> forget() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefId);
    await prefs.remove(_prefName);
    savedId = null;
    savedName = null;
    await disconnect();
    notifyListeners();
  }

  Future<void> _remember(BluetoothDevice d) async {
    final prefs = await SharedPreferences.getInstance();
    final name = d.platformName.isNotEmpty ? d.platformName : (savedName ?? modelName);
    await prefs.setString(_prefId, d.remoteId.str);
    await prefs.setString(_prefName, name);
    // The stored words predate StrapGen; kept so a remembered strap survives.
    await prefs.setString(_prefFamily, family == StrapGen.whoop5 ? 'gen5' : 'gen4');
    savedId = d.remoteId.str;
    savedName = name;
  }

  /// How long to wait before re-arming after [failures] failed attempts in a
  /// row; null: re-arm now. A pending OS connection survives the app being
  /// suspended, a Dart timer does not: on 2026-10-20 a 5 s re-arm waited from
  /// 06:42 to 10:23, until SAND was opened (audit-gaps-2026-11 P-e). So the
  /// first tries arm at once, and only a link that keeps failing backs off
  /// (and is re-armed at the latest when SAND comes to the front).
  @visibleForTesting
  static Duration? rearmDelay(int failures) =>
      failures < 3 ? null : Duration(seconds: [15, 30, 60][(failures - 3).clamp(0, 2)]);

  void _scheduleRearm(BluetoothDevice d) {
    if (_userStopped || savedId != d.remoteId.str) return;
    final delay = rearmDelay(_rearmFailures);
    _rearmFailures++;
    void arm() {
      if (phase == LinkPhase.idle && !_userStopped) connect(d, auto: true);
    }

    if (delay == null) {
      _log('reconnect: re-arming now');
      journal.write('re-arm now');
      scheduleMicrotask(arm);
      return;
    }
    _log('reconnect: re-arming in ${delay.inSeconds}s (or when SAND comes to the front)');
    journal.write('re-arm in ${delay.inSeconds} s');
    Future<void>.delayed(delay, arm);
  }

  /// An error's first line, at most 120 characters, for the journal.
  static String _short(Object e) {
    final l = e.toString().split('\n').first;
    return l.length > 120 ? l.substring(0, 120) : l;
  }

  /// SAND came to the front: a link left idle by a backed-off re-arm (its
  /// timer may never have run while suspended) is armed again now.
  void _onForeground() {
    final id = savedId;
    if (id == null || _userStopped || phase != LinkPhase.idle || stalePairing) return;
    _rearmFailures = 0;
    _log('reconnect: SAND in front, re-arming');
    journal.write('in front, re-arm');
    connect(BluetoothDevice.fromId(id), auto: true);
  }

  /// Connect to [d]. With [auto], arm a standing OS connection request that
  /// completes whenever the strap comes into range (no timeout).
  Future<void> connect(BluetoothDevice d, {bool auto = false}) async {
    if (phase != LinkPhase.idle) return;
    _ensureAdapter();
    if (!auto) _userStopped = false;
    if (scanning) await FlutterBluePlus.stopScan();
    device = d;
    _setPhase(auto ? LinkPhase.waiting : LinkPhase.connecting);
    _connSub?.cancel();
    _connSub = d.connectionState.listen((s) {
      _log('connection: ${s.name}');
      final wasUp = phase == LinkPhase.live || phase == LinkPhase.discovering || phase == LinkPhase.subscribing;
      if (s == BluetoothConnectionState.disconnected && wasUp) {
        journal.write('disconnected');
        _teardown();
        _scheduleRearm(d);
      }
    });
    try {
      if (auto) {
        // Returns at once; the OS completes it when the strap is in range.
        await d.connect(autoConnect: true, mtu: null);
        _log('reconnect: waiting for ${savedName ?? d.remoteId.str}');
        await d.connectionState.firstWhere((s) => s == BluetoothConnectionState.connected);
        if (phase != LinkPhase.waiting) return; // cancelled meanwhile
        _setPhase(LinkPhase.connecting);
      } else {
        // mtu: null — on Apple platforms the OS negotiates MTU itself.
        await d.connect(timeout: const Duration(seconds: 20), mtu: null);
      }
    } catch (e) {
      _log('connect failed: $e');
      journal.write('connect failed: ${_short(e)}');
      stalePairing = e.toString().contains('Peer removed pairing information') ||
          e.toString().contains('peerRemovedPairingInformation');
      _teardown();
      if (!stalePairing) _scheduleRearm(d);
      return;
    }
    stalePairing = false;

    try {
      _setPhase(LinkPhase.discovering);
      final services = await d.discoverServices();
      for (final s in services) {
        _log('service ${s.uuid.str128} (${s.characteristics.map((c) => c.uuid.str128.substring(4, 8)).join(",")})');
      }
      try {
        final m = await d.requestMtu(247);
        _log('MTU negotiated: $m');
      } catch (e) {
        _log('requestMtu not available here (${Platform.operatingSystem}); MTU now ${d.mtuNow}');
      }

      // Which generation: discovery is the truth (scan and memory are hints).
      BluetoothService? service(String uuid) {
        for (final s in services) {
          if (s.uuid.str128.toLowerCase() == uuid) return s;
        }
        return null;
      }

      if (service(StrapGen.whoop5.uuids.service) != null) family = StrapGen.whoop5;
      if (service(StrapGen.whoop4.uuids.service) != null) family = StrapGen.whoop4;
      _log('strap: $modelName');
      await _subscribeAll(service(family.uuids.service), service(heartRateService), service(batteryService));

      if (_cmdTo == null) {
        _log('no command characteristic; cannot start the strap');
      } else if (family == StrapGen.whoop5) {
        await _startWhoop5();
      } else {
        await _startWhoop4();
      }
      // A motion stream the app never finished: switch it off.
      if ((await SharedPreferences.getInstance()).getBool(_prefMotion) ?? false) {
        _log('motion stream: left on by an earlier run; switching it off');
        await _motionOff();
      }
      _setPhase(LinkPhase.live);
      journal.write('connected, $modelName');
      _rearmFailures = 0;
      await _remember(d);
      await requestHistory();
      _syncTimer?.cancel();
      // The strap keeps recording; collect what is new every 2 minutes, so the
      // phone is never far behind (a 2-minute backlog downloads in about 4 s).
      _syncTimer = Timer.periodic(const Duration(minutes: 2), (_) => requestHistory());
    } catch (e) {
      _log('setup failed: $e');
      journal.write('setup failed: ${_short(e)}');
      // iOS reports a refused pairing on WHOOP 5.0 as insufficient encryption
      // (or authentication) at the first encrypted operation, with no prompt.
      // Seen when the strap was not in pairing mode (confirmed on hardware),
      // and when one side kept old keys the other dropped.
      final m = e.toString();
      if (m.contains('Encryption is insufficient') || m.contains('Authentication is insufficient')) {
        stalePairing = true;
        _log('pairing: the strap rejected this phone\'s keys; put the strap in pairing mode and connect again');
        notifyListeners();
      }
      // Not the user's Disconnect: drop this attempt and keep the standing
      // reconnect, or one failed setup leaves the strap unsynced for hours
      // (06:42 to 10:23 on 2026-10-20).
      await _drop();
      if (!stalePairing) _scheduleRearm(d);
    }
  }

  /// Notifications from the strap's own service, the standard Heart Rate
  /// Service and the standard Battery Service.
  Future<void> _subscribeAll(BluetoothService? whoop, BluetoothService? hrs, BluetoothService? bas) async {
    _setPhase(LinkPhase.subscribing);
    final ids = family.uuids;
    // WHOOP 5.0 wants a pause before notification registration.
    if (family == StrapGen.whoop5) await Future<void>.delayed(const Duration(milliseconds: 600));
    if (whoop == null) {
      _log('$modelName service not found on this device');
    } else {
      BluetoothCharacteristic? char(String uuid) {
        for (final c in whoop.characteristics) {
          if (c.uuid.str128.toLowerCase() == uuid) return c;
        }
        return null;
      }

      _cmdTo = char(ids.commands);
      // Registration order per generation (protocol §1).
      final order = family == StrapGen.whoop5
          ? [('cmd_from', ids.replies), ('data', ids.data), ('events', ids.events)]
          : [('cmd_from', ids.replies), ('events', ids.events), ('data', ids.data)];
      for (final (role, uuid) in order) {
        final c = char(uuid);
        if (c == null) {
          _log('missing characteristic $role');
          continue;
        }
        _readers[role] = FrameReader(family);
        await c.setNotifyValue(true);
        _notifySubs.add(c.onValueReceived.listen((chunk) => _onChunk(role, chunk)));
        _log('subscribed: $role');
      }
    }

    final hrm = hrs?.characteristics.where((c) => c.uuid.str128 == heartRateMeasurement).firstOrNull;
    if (hrm != null) {
      await hrm.setNotifyValue(true);
      _notifySubs.add(hrm.onValueReceived.listen(_onHrs));
      _log('subscribed: standard Heart Rate Service (0x2A37)');
    } else {
      _log('no standard Heart Rate Service (0x180D) exposed');
    }

    // Standard battery level: read now, and subscribe if the strap notifies.
    final level = bas?.characteristics.where((c) => c.uuid.str128 == batteryLevel).firstOrNull;
    if (level != null) {
      _basChar = level;
      if (level.properties.notify) {
        await level.setNotifyValue(true);
        _notifySubs.add(level.onValueReceived.listen(_onBas));
      }
      await _readBas();
    } else {
      _log('no standard Battery Service (0x180F) exposed');
    }
  }

  /// WHOOP 4.0 start-up (protocol §4). The first write with response is also
  /// what triggers pairing on Apple platforms.
  Future<void> _startWhoop4() async {
    await _send(_cmd.setClock(_nextSeq(), DateTime.now()));
    await _send(_cmd.realtimeHr(_nextSeq(), true));
    await readName();
    await _send(_cmd.sendEvents(_nextSeq()));
    await _startBatteryPoll();
  }

  /// WHOOP 5.0 start-up (protocol §4): a pause after registration, the
  /// mandatory HELLO, the clock corrected only when it has drifted, then
  /// realtime HR and the battery poll.
  Future<void> _startWhoop5() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final reply = await _ask(_cmd.hello(_nextSeq()));
    if (reply == null || reply.status != 1) {
      _log('HELLO: no successful reply; the strap ignores commands until it answers');
      return;
    }
    final h = Hello.read(reply.body);
    hello = h;
    if (h != null) {
      _log('HELLO: serial ${h.serial}, firmware ${h.firmware}, battery ${h.batteryPct} %, '
          'charging ${h.charging}, on wrist ${h.onWrist}');
      if (h.batteryPct != null) {
        batteryPct = h.batteryPct!.toDouble();
        batteryAt = DateTime.now();
        _noteBattery();
      }
      charging = h.charging;
      wearing = h.onWrist;
      notifyListeners();
      final drift = (DateTime.now().millisecondsSinceEpoch - h.clockMs).abs();
      if (drift > 2000) {
        _log('clock off by ${drift ~/ 1000} s');
        if (h.clockMs > DateTime.now().millisecondsSinceEpoch + 120000) _clockWrong();
        await _send(_cmd.setClock(_nextSeq(), DateTime.now()));
      } else {
        _log('clock in sync (drift $drift ms)');
      }
    }
    await _send(_cmd.realtimeHr(_nextSeq(), true));
    await _startBatteryPoll();
  }

  Future<void> _startBatteryPoll() async {
    await requestBattery();
    _batteryPoll?.cancel();
    _batteryPoll = Timer.periodic(const Duration(minutes: 5), (_) => requestBattery());
  }

  /// Replies awaited by opcode.
  final Map<int, Completer<Reply>> _awaiting = {};

  /// Sends [c] and waits up to 5 s for the strap's final reply to it.
  Future<Reply?> _ask(Command c) async {
    final done = Completer<Reply>();
    _awaiting[c.opcode] = done;
    if (!await _send(c)) {
      _awaiting.remove(c.opcode);
      return null;
    }
    try {
      return await done.future.timeout(const Duration(seconds: 5));
    } on TimeoutException {
      return null;
    } finally {
      _awaiting.remove(c.opcode);
    }
  }

  int _nextSeq() => _seq = (_seq + 1) & 0xFF;

  Future<bool> _send(Command c) async {
    // The builders only make allowed commands; this is the last guard before
    // the radio, so nothing persistent or destructive can ever be written.
    if (!Op.sendable.contains(c.opcode) || Op.neverSend.contains(c.opcode)) {
      _log('REFUSED to send opcode 0x${c.opcode.toRadixString(16)}');
      return false;
    }
    final idle = _syncIdle;
    if (syncing && idle != null && !_historyOpcodes.contains(c.opcode)) {
      _log('${c.label} waits for the history download');
      await idle.future;
    }
    final ch = _cmdTo;
    if (ch == null) return false;
    try {
      await ch.write(c.bytes, withoutResponse: false, allowLongWrite: true).timeout(const Duration(seconds: 8));
      _log('sent ${c.label} (${c.bytes.length} B)');
      return true;
    } catch (e) {
      _log('write ${c.label} failed: $e');
      return false;
    }
  }

  // ── Strap name ────────────────────────────────────────────────────────────
  /// Ask the strap for its advertising name; the reply shows up in the log.
  Future<void> readName() async {
    if (family == StrapGen.whoop5) return; // WHOOP 4.0's name opcodes only
    await _send(_cmd.getName(_nextSeq()));
  }

  bool renaming = false;

  /// Rename the strap (WHOOP 4.0 SET_ADVERTISING_NAME). Saved on the strap.
  ///
  /// The strap acks with "deferred" and then changes its GAP name, which makes
  /// macOS drop the cached GATT services, so the link reconnects afterwards and
  /// reads the name back on the fresh connection.
  Future<bool> rename(String name) async {
    final d = device;
    if (phase != LinkPhase.live || renaming || d == null || family == StrapGen.whoop5) return false;
    if (name.isEmpty || name.length > 15 || name.codeUnits.any((c) => c < 0x20 || c > 0x7e)) {
      _log('rename: "$name" must be 1-15 printable ASCII chars');
      return false;
    }
    renaming = true;
    notifyListeners();
    final ok = await _send(_cmd.setName(_nextSeq(), name));
    if (ok) {
      await Future<void>.delayed(const Duration(seconds: 2));
      _log('rename: reconnecting so the new GATT table is picked up');
      await disconnect();
      await connect(d);
    }
    renaming = false;
    notifyListeners();
    return ok;
  }

  BluetoothCharacteristic? _basChar;

  Future<void> _readBas() async {
    final c = _basChar;
    if (c == null) return;
    try {
      _onBas(await c.read());
    } catch (e) {
      _log('battery service read failed: $e');
    }
  }

  void _onBas(List<int> v) {
    if (v.isEmpty || v[0] > 100) return;
    batteryPct = v[0].toDouble();
    batteryAt = DateTime.now();
    _noteBattery();
    _log('battery service: ${v[0]} %');
    notifyListeners();
  }

  /// Buzz the strap ([times] short pulses, ~0.6 s apart): rest over, round
  /// change. Silently does nothing when not connected.
  Future<void> buzz({int times = 1}) async {
    if (_cmdTo == null) return;
    for (var i = 0; i < times; i++) {
      if (i > 0) await Future<void>.delayed(const Duration(milliseconds: 600));
      await _send(_cmd.buzz(_nextSeq()));
    }
  }

  /// Ask the strap for its battery level (read-only command), and re-read the
  /// standard battery characteristic.
  Future<void> requestBattery() async {
    await _readBas();
    // The strap replays its battery events during a download; no need to ask.
    if (_cmdTo == null || syncing) return;
    await _send(_cmd.getBattery(_nextSeq()));
    if (family == StrapGen.whoop5) return; // the extended record is WHOOP 4.0's
    await _send(_cmd.getExtendedBattery(_nextSeq()));
  }

  /// The strap replays its buffered event log on connect, so an event only
  /// describes the present if its own timestamp is recent.
  static bool _fresh(int unix) {
    final age = DateTime.now().millisecondsSinceEpoch ~/ 1000 - unix;
    return age >= -120 && age <= 600;
  }

  /// Cell voltage from the WHOOP 4.0 extended battery record. A cached
  /// fuel-gauge record that can be minutes old, so it never decides charging
  /// state; see docs/devices/whoop4-battery.md for what else was learned.
  void _absorbExtended(Uint8List body, {required bool live}) {
    final mv = extendedBatteryMv(body);
    if (!live || mv == null || batteryMv != null) return;
    batteryMv = mv;
    notifyListeners();
  }

  void _absorbBattery(BatteryNews n) {
    // A reply describes now; an event only if its own time is recent.
    final at = n.at;
    // A strap that ran flat comes back with a wrong clock (one seen 36 h
    // ahead) until SET_CLOCK. Events it logged meanwhile would outrank every
    // real one, so anything dated ahead of the phone is dropped.
    if (at != null && at > DateTime.now().millisecondsSinceEpoch ~/ 1000 + 120) {
      _clockWrong();
      return;
    }
    final live = at == null || _fresh(at);
    var changed = false;
    if (n.pct != null && live) {
      batteryPct = n.pct;
      changed = true;
    }
    if (n.mv != null && live) {
      batteryMv = n.mv;
      changed = true;
    }
    // Charging and pack state come only from the strap's own timestamped
    // events: CHARGING_ON/OFF, BATTERY_PACK_CONNECTED/REMOVED, and the flag
    // in BATTERY_LEVEL (pushed every 30–60 s while charging, so a fresh one
    // arrives soon after connecting). In this strap's log all three agree.
    if (at != null) {
      if (live) {
        if (n.charging != null) changed |= _setCharging(n.charging!, at);
        if (n.packOn != null) changed |= _setPack(n.packOn!, at);
      } else {
        // On a tie the later event in the log wins, as it does live.
        if (n.charging != null && at >= (_replayCharging?.$2 ?? 0)) _replayCharging = (n.charging!, at);
        if (n.packOn != null && at >= (_replayPack?.$2 ?? 0)) _replayPack = (n.packOn!, at);
      }
    }
    if (changed) {
      batteryAt = DateTime.now();
      _noteBattery();
      notifyListeners();
    }
  }

  bool _setCharging(bool on, int t) {
    if (t < _chargingTs) return false;
    _chargingTs = t;
    charging = on;
    // The WHOOP 4.0 only charges through its pack.
    if (on) _setPack(true, t);
    return true;
  }

  bool _setPack(bool on, int t) {
    if (t < _packTs) return false;
    _packTs = t;
    packAttached = on;
    if (!on) _setCharging(false, t);
    return true;
  }

  /// A frame at [at]; [loaded] as if the stored contact had been read.
  @visibleForTesting
  void touchContactForTest(DateTime at, {bool loaded = true}) {
    _contactLoaded |= loaded;
    _touchContact(at);
  }

  @visibleForTesting
  void clockWrongForTest(DateTime at) => _clockWrong(at);

  @visibleForTesting
  void absorbBatteryForTest(BatteryNews n) => _absorbBattery(n);

  @visibleForTesting
  void endDownloadForTest() => _applyReplayedBattery();

  /// Applies the newest replayed charging and pack events once a download ends.
  void _applyReplayedBattery() {
    var changed = false;
    final c = _replayCharging, p = _replayPack;
    _replayCharging = null;
    _replayPack = null;
    if (p != null) changed |= _setPack(p.$1, p.$2);
    if (c != null) changed |= _setCharging(c.$1, c.$2);
    if (changed) notifyListeners();
  }

  /// Download what is new now, if the strap is connected (e.g. when the app
  /// comes to the front).
  Future<void> syncNow() async {
    if (phase == LinkPhase.live) await requestHistory();
  }

  /// Ask the strap to send the history it has stored since the last
  /// confirmed batch (protocol §5).
  Future<void> requestHistory() async {
    if (syncing || _cmdTo == null) return;
    if (onBatch == null) {
      _log('history: no storage attached; not downloading');
      return;
    }
    syncing = true;
    _syncIdle = Completer<void>();
    syncError = null;
    notifyListeners();
    _armSyncWatchdog();
    if (family == StrapGen.whoop5) await _send(_cmd.getDataRange(_nextSeq()));
    final ok = await _send(_cmd.sendHistory(_nextSeq()));
    if (!ok) _endSync('request failed');
  }

  void _armSyncWatchdog() {
    _syncWatchdog?.cancel();
    // No history traffic for a minute: the transfer ended without a marker.
    _syncWatchdog = Timer(const Duration(seconds: 60), () {
      if (syncing) _endSync('timed out waiting for the strap');
    });
  }

  void _releaseSync() {
    final idle = _syncIdle;
    _syncIdle = null;
    if (idle != null && !idle.isCompleted) idle.complete();
  }

  void _endSync([String? error]) {
    syncing = false;
    _releaseSync();
    _applyReplayedBattery();
    syncError = error;
    _syncWatchdog?.cancel();
    if (error == null) lastSyncAt = DateTime.now();
    final first = _downloadFirst, last = _downloadLast;
    if (first != null && last != null) journal.write(LinkJournal.downloadLine(first, last, _downloadSeconds));
    if (error != null) journal.write('download stopped: $error');
    _downloadFirst = _downloadLast = null;
    _downloadSeconds = 0;
    _log(error == null ? 'history: complete, $syncedRecords records this session' : 'history: $error');
    notifyListeners();
  }

  String get _deviceId => device?.remoteId.str ?? 'unknown';

  /// Keeps [f]'s bytes in the batch being downloaded. Raw packets are keyed by
  /// CRC-32 and length, so a batch the strap sends again is stored once.
  void _keepRaw(Frame f, {required bool decoded, required int? tsEpoch}) {
    // A stamp from a wrong strap clock (ahead of the phone) would file the
    // packet under a future hour; without one it goes under its arrival.
    // The bytes keep the strap's own stamp.
    final now = DateTime.now();
    if (tsEpoch != null && tsEpoch > now.millisecondsSinceEpoch ~/ 1000 + 120) {
      tsEpoch = null;
      _clockWrong();
    }
    _pendingRaws.add(RawStrapRecord(
      deviceId: _deviceId,
      key: '${crc32(f.inner).toRadixString(16)}-${f.inner.length}',
      packetType: f.type,
      receivedAt: now,
      bytes: List<int>.of(f.inner),
      decoded: decoded,
      tsEpoch: tsEpoch,
    ));
  }

  void _onHistoryRecord(Frame f) {
    _armSyncWatchdog();
    final rec = readHistory(family, f.inner);
    final second = rec?.second;
    // `decoded` keeps its stored meaning: on WHOOP 4.0 a recognised record
    // (layout 25's timestamp included), on WHOOP 5.0 a per-second sample.
    _keepRaw(f, decoded: family == StrapGen.whoop4 ? rec != null : second != null, tsEpoch: rec?.unix);
    // Waveform and buffer layouts (WHOOP 4.0 layout 25, WHOOP 5.0 20/21/22/26)
    // share their second with a real sample, so they make none.
    // A second dated ahead of the phone (wrong clock after a flat battery)
    // would be filed under a day still to come; its packet is kept above.
    if (second != null && second.unix <= DateTime.now().millisecondsSinceEpoch ~/ 1000 + 120) {
      _pendingSamples.add(strapSampleOf(second, _deviceId));
    }
  }

  void _onMarker(Frame f) {
    final m = readMarker(f.inner);
    if (m == null) return;
    _armSyncWatchdog();
    switch (m.kind) {
      case MarkerKind.historyStart:
        _log('history: batch starting');
      case MarkerKind.historyEnd:
        // A corrupted frame in this batch: keep the good records but do not
        // confirm, so the strap re-sends the whole batch (saving is idempotent).
        final token = _batchHadBadFrame ? null : m.token;
        if (_batchHadBadFrame) _log('history: batch had a corrupted frame; asking the strap to re-send');
        _batchHadBadFrame = false;
        // Hand this batch over and start a fresh buffer straight away; saves and
        // confirmations run strictly in order.
        final samples = List<StrapSample>.of(_pendingSamples);
        final raws = List<RawStrapRecord>.of(_pendingRaws);
        _pendingSamples.clear();
        _pendingRaws.clear();
        _ackChain = _ackChain.then((_) => _commitAndAck(samples, raws, token));
      case MarkerKind.historyComplete:
        // Finished: nothing to confirm.
        _ackChain = _ackChain.then((_) => _endSync());
      case MarkerKind.other:
        break;
    }
    _log('data METADATA ${m.name}');
  }

  Future<void> _commitAndAck(List<StrapSample> samples, List<RawStrapRecord> raws, List<int>? token) async {
    final sink = onBatch;
    if (sink == null) return;
    try {
      // Save FIRST. Only a durable save may tell the strap to delete the batch.
      await sink(samples, raws);
    } catch (e) {
      _endSync('saving failed ($e); batch left on the strap');
      return;
    }
    syncedRecords += samples.length;
    for (final x in samples) {
      if (_downloadFirst == null || x.tsEpoch < _downloadFirst!) _downloadFirst = x.tsEpoch;
      if (_downloadLast == null || x.tsEpoch > _downloadLast!) _downloadLast = x.tsEpoch;
    }
    _downloadSeconds += samples.length;
    notifyListeners();
    if (token == null || token.length != 8) {
      _log('history: batch saved but no confirmation token; strap will re-send');
      return;
    }
    _log('history: ${samples.length} records, ${raws.length} packets archived');
    await _send(_cmd.historyResult(_nextSeq(), token));
  }

  // ── Inbound ───────────────────────────────────────────────────────────────
  /// Called on every packet from the strap (any characteristic), so a timer
  /// can be re-checked while the app is in the background (session_clock.dart).
  final List<VoidCallback> onPacket = [];

  void _packet() {
    for (final f in List.of(onPacket)) {
      f();
    }
  }

  void _onChunk(String role, List<int> chunk) {
    _packet();
    for (final f in _readers[role]?.add(chunk) ?? const <Frame>[]) {
      _onFrame(role, f);
    }
    _touchContact();
  }

  void _onFrame(String role, Frame f) {
    final type = Packet.name(f.type);
    if (!f.valid) {
      framesBad++;
      if (syncing) _batchHadBadFrame = true;
      _log('$role $type len ${f.inner.length} CRC FAIL (header ${f.headerOk}, crc32 ${f.crcOk})');
      return;
    }
    framesOk++;

    switch (f.type) {
      case Packet.history:
        _onHistoryRecord(f);
        return;
      case Packet.realtimeRaw || Packet.imuStream:
        _onMotionFrame(f);
        return;
      case Packet.marker:
        _onMarker(f);
        return;
    }
    // During a history download the strap also sends its stored events and
    // console logs. Archive every one of them in the batch, so confirming the
    // batch never deletes something we did not keep.
    if (syncing && role == 'data' && f.type != Packet.realtimeHr) {
      _armSyncWatchdog();
      _keepRaw(f, decoded: true, tsEpoch: f.inner.length >= 8 ? ByteData.sublistView(f.inner).getUint32(4, Endian.little) : null);
      if (f.type == Packet.consoleLog) return; // not worth a log line each
    }

    switch (f.type) {
      case Packet.realtimeHr:
        // WHOOP 5.0 live HR comes through the standard Heart Rate Service.
        if (family == StrapGen.whoop4) _onLiveHr(role, f);
      case Packet.reply:
        _onReply(role, f);
      case Packet.event:
        _onEvent(role, f);
      case Packet.consoleLog:
        _log('$role $type "${consoleText(f.inner)}"');
      default:
        _log('$role $type len ${f.inner.length} CRC ok  raw ${_hex(f.inner)}');
    }
  }

  void _onLiveHr(String role, Frame f) {
    final l = readLiveHr(f.inner);
    if (l == null) return;
    hr = l.hr;
    hrAt = DateTime.now();
    if (l.onWrist != null) wearing = l.onWrist;
    if (l.rrMs.isNotEmpty) {
      rr.addAll(l.rrMs);
      if (rr.length > 20) rr.removeRange(0, rr.length - 20);
    }
    // Live frames arrive every second; log one per minute.
    if (framesOk % 60 == 0) {
      _log('$role REALTIME_DATA CRC ok  hr ${l.hr}  rr ${l.rrMs}  wearing ${wearing ?? "?"}  raw ${_hex(f.inner)}');
    }
  }

  void _onReply(String role, Frame f) {
    final r = readReply(f.inner);
    if (r == null) return;
    final waiting = _awaiting[r.opcode];
    // WHOOP 5.0 answers twice: "accepted" (status 2), then the real reply.
    if (waiting != null && !waiting.isCompleted && !r.interim) waiting.complete(r);
    final news = batteryNewsOfReply(family, r);
    if (news != null) _absorbBattery(news);
    if (r.opcode == Op.getExtendedBattery && r.status == 1) _absorbExtended(r.body, live: true);
    final name = replyName(r);
    final detail = [
      'opcode=${r.opcode} req_seq=${r.requestSeq} status=${r.status}',
      if (news?.pct != null) 'battery_pct=${news!.pct}',
      if (name != null) 'strap_name=$name',
    ].join(' ');
    _log('$role CMD_RESPONSE len ${f.inner.length} CRC ok  $detail  raw ${_hex(f.inner)}');
  }

  void _onEvent(String role, Frame f) {
    final e = readEvent(f.inner);
    if (e == null) return;
    final news = batteryNewsOfEvent(e);
    if (news != null) _absorbBattery(news);
    // Neither strap records seconds off the wrist (P7); a fresh event says
    // which it is now, also on WHOOP 5.0, whose live heart rate has no flag.
    if ((e.id == EventId.wristOn || e.id == EventId.wristOff) && _fresh(e.unix)) {
      wearing = e.id == EventId.wristOn;
      notifyListeners();
    }
    if (e.id == EventId.extendedBattery) _absorbExtended(e.body, live: _fresh(e.unix));
    final detail = [
      'event=${e.name} event_id=${e.id} ts_epoch=${e.unix}',
      if (news?.pct != null) 'battery_pct=${news!.pct}',
      if (news?.mv != null) 'battery_mv=${news!.mv}',
      if (news?.charging != null) 'charging=${news!.charging}',
      if (news?.packOn != null) 'pack_connected=${news!.packOn}',
    ].join(' ');
    // Raw bytes for events, so fields nobody has decoded yet (like the battery
    // pack's charge) can be studied.
    _log('$role EVENT len ${f.inner.length} CRC ok  $detail  raw ${_hex(f.inner)}');
  }

  void _onHrs(List<int> value) {
    _packet();
    final s = readHeartRateMeasurement(value);
    if (s == null) return;
    hrsHr = s.hr;
    hrsAt = DateTime.now();
    if (s.rrMs.isNotEmpty && hr == null) {
      rr.addAll(s.rrMs);
      if (rr.length > 20) rr.removeRange(0, rr.length - 20);
    }
    _touchContact();
    // Once a minute in the log (it was most of the file); every beat still
    // reaches the screen.
    final now = hrsAt!;
    if (_hrsLoggedAt == null || now.difference(_hrsLoggedAt!).inSeconds >= 60) {
      _hrsLoggedAt = now;
      _log('hrs hr ${s.hr} rr ${s.rrMs}');
    } else {
      notifyListeners();
    }
  }

  DateTime? _hrsLoggedAt;

  // ── Disconnect ────────────────────────────────────────────────────────────
  Future<void> disconnect() async {
    _userStopped = true;
    journal.write('disconnect pressed');
    await _drop();
  }

  Future<void> _drop() async {
    final d = device;
    if (d == null) return;
    final wasLive = phase == LinkPhase.live;
    _setPhase(LinkPhase.disconnecting);
    // Only undo what was set up: a link that never got past pairing cannot
    // take commands anyway.
    if (_cmdTo != null && d.isConnected && wasLive) await _send(_cmd.realtimeHr(_nextSeq(), false));
    try {
      await d.disconnect();
    } catch (e) {
      _log('disconnect error: $e');
    }
    _teardown();
  }

  void _teardown() {
    if (motionStreaming) {
      motionStreaming = false;
      _motionRearm?.cancel();
      _log('motion stream: lost with the connection');
    }
    for (final s in _notifySubs) {
      s.cancel();
    }
    _notifySubs.clear();
    _readers.clear();
    _batteryPoll?.cancel();
    _batteryPoll = null;
    _syncTimer?.cancel();
    _syncWatchdog?.cancel();
    _pendingSamples.clear();
    _pendingRaws.clear();
    if (syncing) {
      syncing = false;
      syncError = 'connection lost; the rest stays on the strap';
    }
    _releaseSync();
    _basChar = null;
    _cmdTo = null;
    if (phase != LinkPhase.idle) _setPhase(LinkPhase.idle);
  }

  void _setPhase(LinkPhase p) {
    phase = p;
    _log('phase: ${p.name}');
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    journal.dispose();
    _adapterSub?.cancel();
    _scanSub?.cancel();
    _connSub?.cancel();
    for (final s in _notifySubs) {
      s.cancel();
    }
    super.dispose();
  }
}

String _hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
