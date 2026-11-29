import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart' show Stage;
import 'package:training_os/data/nightly.dart';

import 'support.dart';

void main() {
  testWidgets('every analysed night carries sleep stages that cover the night', (tester) async {
    final db = await seededDb(tester, 3);
    final rows = await tester.runAsync(() => db.nightsSince(0));
    for (final r in rows!) {
      final n = StoredNight(r);
      final st = n.stages;
      expect(st, isNotNull, reason: 'night ${n.onset}');
      expect(st!.epochs.length * st.epochSec, closeTo(n.wake - n.onset, 60));
      // Time asleep from the stages agrees with the detector within a minute per hour.
      final asleep = st.epochs.where((e) => e != Stage.wake).length * st.epochSec;
      expect(asleep, closeTo(n.asleep, (n.wake - n.onset) / 60));
    }
    await unmount(tester, db);
  });
}
