import 'package:flutter/widgets.dart';
import 'package:store/store.dart';

import '../data/gap_sources.dart';
import '../data/today_data.dart';
import '../devices/notify/engine.dart' show BoutNews, MorningNews, PlannedNews;
import 'you_words.dart' show StrapCardInput;


/// No strap screen on the web.
Widget? strapScreen() => null;

/// No strap status on the web.
String? strapStatus() => null;

/// Nothing changes on the web.
Listenable strapListenable() => const AlwaysStoppedAnimation<double>(0);

/// No strap on the web.
void strapAutoStart(AppDatabase db) {}

/// No strap on the web.
String strapModel() => 'WHOOP';

/// No strap on the web.
Future<void> strapBuzz({int times = 1}) async {}

int? strapHeartRate() => null;

/// No strap on the web.
void strapOnPacket(VoidCallback f) {}
void strapOffPacket(VoidCallback f) {}

/// No strap on the web.
bool strapConnected() => false;

/// No strap on the web.
({bool connected, double? pct, bool charging, double? hoursLeft, DateTime? lastSyncAt})? strapGlance() => null;

/// No strap on the web.
StrapCardInput? strapCardInput() => null;

/// No strap on the web.
Future<void> strapSync() async {}

/// No strap on the web.
void strapHeartLimits(double restingHr, double hrMax) {}

/// No strap on the web, so no gaps to report.
GapInputs strapGapInputs(AppDatabase db) => const NoGapInputs();

/// No strap on the web.
({bool syncing, bool? worn, StrapContact? contact}) strapNow() => (syncing: false, worn: null, contact: null);

/// No notifications engine on the web.
void notifyWatchToday(TodayData d) {}
void notifyMorning(MorningNews? m) {}
void notifyBouts(List<BoutNews> b) {}
void notifyPlanned(List<PlannedNews> p) {}
void notifyTodayOpened() {}
