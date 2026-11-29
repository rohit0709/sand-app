import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';
import 'package:training_os/data/gaps.dart';
import 'package:training_os/data/link_gap_inputs.dart';
import 'package:training_os/data/today_data.dart';
import 'package:training_os/devices/whoop4_link.dart';

class _Link extends Whoop4Link {
  double? drain = 2;
  @override
  double? get batteryDrainPerHour => drain;
  void ping() => notifyListeners();
  void heard(DateTime at) {
    touchContactForTest(at, loaded: false);
    notifyListeners();
  }
}

Future<void> _until(bool Function() ok) async {
  for (var i = 0; i < 200 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  expect(ok(), isTrue);
}

void main() {
  late AppDatabase db;
  late _Link link;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    link = _Link()
      ..batteryPct = 3
      ..charging = false;
  });
  tearDown(() => db.close());

  test('hours left come from the drain the engine reads', () {
    final s = LinkGapInputs(link, db);
    expect(s.hoursLeft(3), 1.5);
    link.drain = null;
    expect(s.hoursLeft(3), isNull);
  });

  test('changes fires for a new contact, not for every packet', () async {
    final s = LinkGapInputs(link, db);
    var n = 0;
    final sub = s.changes.listen((_) => n++);
    await pumpEventQueue();
    final start = n; // the gaps record's first reading
    link.heard(DateTime(2026, 10, 30, 8));
    await pumpEventQueue();
    expect(n, start + 1);
    link.ping();
    await pumpEventQueue();
    expect(n, start + 1);
    await sub.cancel();
  });

  test('TodayData.gap follows the contact and the gaps record', () async {
    final now = DateTime.now();
    link.heard(now.subtract(const Duration(hours: 3)));
    final data = TodayData(db, strap: LinkGapInputs(link, db));
    addTearDown(data.dispose);

    // 3 % at 2 % an hour ran out after 1 h 30 m, plus the margin.
    await _until(() => data.gap is ProbablyFlat);

    // Heard again: back, and nothing is missing.
    link.heard(now);
    await _until(() => data.gap is NoGap);

    // A download then records what was lost.
    await db.into(db.strapGaps).insert(StrapGapsCompanion.insert(
          startUtc: Value(now.subtract(const Duration(days: 3)).millisecondsSinceEpoch ~/ 1000),
          endUtc: now.subtract(const Duration(minutes: 5)).millisecondsSinceEpoch ~/ 1000,
          cause: GapCause.flat,
          confirmed: const Value(true),
        ));
    await _until(() => data.gap is DaysMissing);
    expect((data.gap as DaysMissing).days, 3);
  });
}
