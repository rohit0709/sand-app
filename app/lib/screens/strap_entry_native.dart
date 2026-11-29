import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:store/store.dart';

import '../data/gap_sources.dart';
import '../data/link_gap_inputs.dart';
import '../data/nightly.dart';

import '../devices/day_archive.dart';
import '../devices/motion_capture.dart';
import '../data/today_data.dart';
import '../devices/notify/engine.dart' show BoutNews, MorningNews, PlannedNews;
import '../devices/notify/notify_service.dart';
import '../devices/phone_storage.dart';
import '../devices/speed_capture.dart';
import '../devices/store_repair.dart';
import '../devices/strap_gaps.dart';
import '../devices/sync_reminders.dart';
import '../devices/whoop4_link.dart';
import 'strap_screen.dart';
import 'you_words.dart' show StrapCardInput;

/// The strap screen, where Bluetooth to the strap is available.
Widget? strapScreen() => const StrapScreen();

/// One line for the You tab, e.g. "Connected · 82 % · charging".
String? strapStatus() {
  final l = strapLink;
  if (l.phase == LinkPhase.waiting) return 'Remembered, connects when nearby';
  if (l.phase != LinkPhase.live) return null;
  final parts = <String>['Connected'];
  if (l.batteryPct != null) parts.add('${l.batteryPct!.round()} %');
  if (l.charging == true) parts.add('charging');
  return parts.join(', ');
}

/// The connected or remembered strap's model, e.g. "WHOOP 5.0".
String strapModel() => strapLink.modelName;

/// Notifies when the strap's state changes, so status lines stay current.
Listenable strapListenable() => strapLink;


AppLifecycleListener? _lifecycle;

/// Attach storage for strap history, then reconnect a remembered strap
/// (no-op if none was paired).
void strapAutoStart(AppDatabase db) {
  strapLink.onBatch = db.saveStrapBatch;
  // Record 100 Hz motion whenever heart rate says an activity is under way.
  motionCapture = MotionCapture(db, strapLink)..start();
  // Record the phone's speed while a stretch is open (activity-detection-fixes).
  speedCapture = SpeedCapture(db, hrRaised: () => motionCapture?.trigger.capturing ?? false)..start();
  // Once-only repairs of stored data first (devices/store_repair.dart), then
  // analyse stored days, and again after downloads (see below).
  final repaired = () async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final line = await runStoreRepairs(db, Directory('${docs.path}/archive'));
      if (line != null) strapLink.note(line);
    } catch (e) {
      strapLink.note('repair failed, tried again at next start: $e');
    }
  }();
  repaired.then((_) => updateNights(db));
  // The gaps record, worked out after each download (data-gaps P2).
  strapGaps = StrapGapsKeeper(db, strapLink, ready: repaired);
  // Notifications N1–N17 (devices/notify, spec §4).
  notifyService = NotifyService(link: strapLink, gaps: strapGaps)..start();
  var nightsAt = DateTime.now();
  void nights() {
    nightsAt = DateTime.now();
    // Timed in the strap log, with whether SAND was on screen: P6 measures
    // whether a night is scored inside a background Bluetooth wake.
    final watch = Stopwatch()..start();
    final state = WidgetsBinding.instance.lifecycleState?.name ?? 'unknown';
    updateNights(db).then((_) => strapLink.note('nights: updated in ${watch.elapsedMilliseconds} ms (app $state)'),
        onError: (Object e) => strapLink.note('nights: failed after ${watch.elapsedMilliseconds} ms (app $state): $e'));
  }

  // Pack finished hours into compressed chunks (docs/devices/sync-and-storage.md):
  // shortly after opening, and after each download.
  var packing = false;
  Future<void> pack() async {
    if (packing || strapLink.syncing) return;
    packing = true;
    try {
      await repaired; // the repair reads raw packets that archiving drops
      final packed = await db.packStrapHours();
      // Finished days go to the archive folder, on their way to the Mac.
      final docs = await getApplicationDocumentsDirectory();
      final a = await DayArchive(db, Directory('${docs.path}/archive')).run();
      // Keep the phone small: thin hours past 90 days, trim motion captures,
      // tidy old files (step 4).
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final thinned = await db.thinStrapHours(before: now - AppDatabase.thinAfterDays * 86400);
      final trimmed = await db.trimMotion(now: now);
      await tidyDocuments(docs);
      if (packed > 0 || a.written > 0 || thinned > 0 || trimmed > 0) await db.reclaimSpace();
    } finally {
      packing = false;
    }
  }

  Timer(const Duration(seconds: 20), pack);

  var wasSyncing = false;
  var frames = strapLink.framesOk;
  // Sync runs every 2 minutes; re-analysing the last two days after each one
  // would cost battery for nothing, so at most every 15 minutes, and whenever
  // the app comes to the front.
  var nightsDue = false;
  _lifecycle?.dispose();
  _lifecycle = AppLifecycleListener(onResume: () {
    if (strapLink.phase == LinkPhase.live) {
      nightsDue = true; // after the download this starts
      strapLink.syncNow();
    } else {
      nights();
    }
  });
  strapLink.addListener(() {
    if (wasSyncing && !strapLink.syncing) unawaited(pack());
    if (wasSyncing && !strapLink.syncing &&
        (nightsDue || DateTime.now().difference(nightsAt).inMinutes >= 15)) {
      nightsDue = false;
      nights();
    }
    wasSyncing = strapLink.syncing;
    // "SAND was closed" (devices/sync_reminders.dart): armed while data flows,
    // dropped when there is no strap to keep in sync.
    if (strapLink.savedId == null || strapLink.userStopped) {
      SyncReminders.stand();
    } else if (strapLink.framesOk != frames) {
      frames = strapLink.framesOk;
      SyncReminders.heard();
    }
  });
  strapLink.resume();
  // Notification permission is asked by the notification engine at a moment
  // that explains itself (devices/notify, spec §4.3), not after pairing.
}

/// The notification engine's runner; null until start-up. App feeds it
/// tonight's plan (`watchToday`), the morning (`morning`) and bouts (`bouts`).
NotifyService? notifyService;

/// Where Today's gap state reads the strap's last contact and the gap record.
GapInputs strapGapInputs(AppDatabase db) => LinkGapInputs(strapLink, db);

/// The gaps record's keeper (devices/strap_gaps.dart); null until start-up.
StrapGapsKeeper? strapGaps;

/// Records strap motion during activities (spec 44); null until start-up.
MotionCapture? motionCapture;

/// Records the phone's speed during stretches; null until start-up.
SpeedCapture? speedCapture;

/// Today's daytime resting and maximum heart rate, for the capture trigger.
void strapHeartLimits(double restingHr, double hrMax) {
  final m = motionCapture;
  if (m == null) return;
  m.restingHr = restingHr;
  m.hrMax = hrMax;
}

/// Buzz the strap, if connected (rest timer, round changes).
Future<void> strapBuzz({int times = 1}) => strapLink.buzz(times: times);

/// The strap's live heart rate, if connected and heard in the last 10 s.
int? strapHeartRate() {
  final l = strapLink;
  if (l.phase != LinkPhase.live) return null;
  final now = DateTime.now();
  if (l.hr != null && l.hrAt != null && now.difference(l.hrAt!).inSeconds < 10) return l.hr;
  if (l.hrsHr != null && l.hrsAt != null && now.difference(l.hrsAt!).inSeconds < 10) return l.hrsHr;
  return null;
}

/// Calls [f] on every packet from the strap (a timed session re-checks its
/// deadlines there, session_clock.dart); [strapOffPacket] removes it.
void strapOnPacket(VoidCallback f) => strapLink.onPacket.add(f);
void strapOffPacket(VoidCallback f) => strapLink.onPacket.remove(f);

/// Whether the strap is connected now.
bool strapConnected() => strapLink.phase == LinkPhase.live;

/// The strap at a glance, for the chip on Today; null if no strap is paired.
({bool connected, double? pct, bool charging, double? hoursLeft, DateTime? lastSyncAt})? strapGlance() {
  final l = strapLink;
  if (l.savedId == null && l.phase != LinkPhase.live) return null;
  return (
    connected: l.phase == LinkPhase.live,
    pct: l.batteryPct,
    charging: l.charging == true,
    hoursLeft: l.batteryHoursLeft,
    lastSyncAt: l.lastSyncAt,
  );
}

/// The live link's state the header needs: downloading now, on the wrist (null
/// when unknown), and the last frame heard.
({bool syncing, bool? worn, StrapContact? contact}) strapNow() =>
    (syncing: strapLink.syncing, worn: strapLink.wearing, contact: strapLink.lastContact);

/// What You's Strap card needs from the link.
StrapCardInput? strapCardInput() {
  final l = strapLink;
  return StrapCardInput(
    model: l.modelName,
    paired: l.savedId != null || l.phase == LinkPhase.live,
    connected: l.phase == LinkPhase.live,
    searching: switch (l.phase) {
      LinkPhase.waiting || LinkPhase.connecting || LinkPhase.discovering || LinkPhase.subscribing => true,
      _ => false,
    },
    pct: l.batteryPct,
    charging: l.charging == true,
    worn: l.wearing,
    syncing: l.syncing,
    hoursLeft: l.batteryHoursLeft,
    lastSyncAt: l.lastSyncAt,
    contact: l.lastContact,
  );
}

/// Collect what the strap has recorded since the last sync (pull to refresh).
Future<void> strapSync() async {
  if (strapLink.phase == LinkPhase.live) await strapLink.requestHistory();
}

/// What the notification engine needs from the app (screens/notify_wiring.dart).
void notifyWatchToday(TodayData d) => notifyService?.watchToday(d);
void notifyMorning(MorningNews? m) => notifyService?.morning(m);
void notifyBouts(List<BoutNews> b) => notifyService?.bouts(b);
void notifyPlanned(List<PlannedNews> p) => notifyService?.planned(p);
void notifyTodayOpened() => notifyService?.todayOpened();
