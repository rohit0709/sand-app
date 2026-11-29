import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';

import 'whoop4_link.dart';

/// Where the gaps record has been worked out to (unix seconds). Removed by
/// store repair 3 so the record is worked out again from all stored data.
const gapsDoneKey = 'gaps.processedUntil';

/// How far back the gaps record goes the first time.
const _firstLookBack = Duration(days: 60);

/// Keeps the gaps record (docs/design/data-gaps-and-notifications.md §2.2,
/// P2) up to date: after each download, the minutes downloaded since the last
/// run are classified, using the times the phone heard nothing from the strap
/// ([Whoop4Link.awaySpans]). Notifies after each update.
class StrapGapsKeeper extends ChangeNotifier {
  StrapGapsKeeper(this.db, this.link, {Future<void>? ready}) : _ready = ready ?? Future.value() {
    link.addListener(_onLink);
    _ready.then((_) => update());
  }

  final AppDatabase db;
  final Whoop4Link link;
  final Future<void> _ready;
  bool _wasSyncing = false;
  Future<void> _chain = Future.value();

  /// Gaps stored by the last update (in the window it worked out).
  List<StrapGap> lastGaps = const [];

  bool? _wearing;

  void _onLink() {
    if (_wasSyncing && !link.syncing) unawaited(update());
    _wasSyncing = link.syncing;
    // A wrist change seen live: downloads only carry the strap's own events.
    final w = link.phase == LinkPhase.live ? link.wearing : null;
    if (w != null && _wearing != null && w != _wearing) {
      unawaited(db.saveWristEvent(DateTime.now().millisecondsSinceEpoch ~/ 1000, on: w));
    }
    _wearing = w;
  }

  /// Works out the gaps since the last run. Runs one at a time, in order.
  Future<void> update({DateTime? now}) => _chain = _chain.then((_) => _update(now ?? DateTime.now()));

  Future<void> _update(DateTime now) async {
    await _ready;
    final prefs = await SharedPreferences.getInstance();
    final nowS = now.millisecondsSinceEpoch ~/ 1000;
    final done = prefs.getInt(gapsDoneKey);
    final span = await db.recordedSpan(sinceEpoch: nowS - _firstLookBack.inSeconds);
    if (span == null) return;
    // An hour back from where the last run stopped: its last minutes may have
    // been part-downloaded then.
    final from = done == null ? span.first : (done - 3600 < span.first ? span.first : done - 3600);
    final to = span.end < nowS ? span.end : nowS;
    if (to <= from) return;
    final away = [
      for (final a in link.awaySpans)
        (from: a.from.millisecondsSinceEpoch ~/ 1000, to: a.to.millisecondsSinceEpoch ~/ 1000, flat: a.flatEvidence),
    ];
    try {
      lastGaps = await db.updateGaps(from, to, away: away);
    } catch (e) {
      link.note('gaps: failed, tried again after the next download: $e');
      return;
    }
    await prefs.setInt(gapsDoneKey, to);
    // Spans fully downloaded are done; kept two hours more for the overlap above.
    await link.clearAwaySpans(DateTime.fromMillisecondsSinceEpoch((to - 7200) * 1000));
    if (lastGaps.isNotEmpty) {
      link.note('gaps: ${lastGaps.map((g) => '${g.cause.name} ${g.length.inMinutes} min').join(', ')}');
    }
    notifyListeners();
  }

  @override
  void dispose() {
    link.removeListener(_onLink);
    super.dispose();
  }
}
