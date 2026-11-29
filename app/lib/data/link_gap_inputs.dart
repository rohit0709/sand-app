import 'dart:async';

import 'package:store/store.dart';

import '../devices/whoop4_link.dart';
import 'gap_sources.dart';

/// [GapInputs] over the strap link and the gaps record. It needs Bluetooth,
/// so only strap_entry_native.dart may import this file.
class LinkGapInputs implements GapInputs {
  LinkGapInputs(this._link, this._db);

  final Whoop4Link _link;
  final AppDatabase _db;

  @override
  StrapContact? get lastContact => _link.lastContact;

  /// `BatteryLife.hoursLeft(pct:)`, from the drain the notification engine
  /// reads, so [ProbablyFlat] and N3 count from the same rate.
  @override
  double? hoursLeft(double pct) {
    final rate = _link.batteryDrainPerHour;
    return rate == null || rate <= 0 ? null : pct / rate;
  }

  /// The link notifies on most packets; this fires only for a new contact (at
  /// most once a minute unless the state changed) or a new gaps record.
  @override
  Stream<void> get changes {
    late final StreamController<void> out;
    StreamSubscription<Object?>? record;
    StrapContact? seen;
    void onLink() {
      if (identical(_link.lastContact, seen)) return;
      seen = _link.lastContact;
      out.add(null);
    }

    out = StreamController<void>(
      onListen: () {
        seen = _link.lastContact;
        _link.addListener(onLink);
        record = _db.select(_db.strapGaps).watch().listen((_) => out.add(null));
      },
      onCancel: () {
        _link.removeListener(onLink);
        return record?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Future<List<StrapGap>> gapsBetween(DateTime from, DateTime to) => _db.gapsBetween(from, to);

  @override
  Future<Map<DateTime, int>> coverageByHour(DateTime from, DateTime to) => _db.coverageByHour(from, to);
}
