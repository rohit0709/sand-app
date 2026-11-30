import 'package:flutter/material.dart';

import '../data/database.dart';
import '../data/imported_days.dart';
import '../design/analytics.dart';
import '../design/components.dart' show BackLink, SignalPage, pullToSync;
import '../design/sand_dashboard.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../today/today_model.dart' show MethodNote;
import 'reading_data.dart' show normalOf;

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String _date(DateTime t) => '${t.day} ${_months[t.month - 1]}';

/// The nights a WHOOP or NOOP export brought, listed apart from SAND's own
/// (docs/features/switching-from-whoop-noop.md, "Imported history"). Only
/// measured values, labelled by the app that measured them; never SAND's.
class ImportedHistoryScreen extends StatelessWidget {
  const ImportedHistoryScreen({super.key, this.before});

  /// SAND's first own day: imported days from then on are left out.
  final DateTime? before;

  @override
  Widget build(BuildContext context) {
    final db = AppScope.dbOf(context);
    return StreamBuilder<List<ImportedDay>>(
      stream: watchImportedDays(db, before: before),
      builder: (context, snap) => SignalPage(
        leading: const BackLink(),
        onRefresh: pullToSync,
        children: snap.data == null ? const [] : _body(context, snap.data!),
      ),
    );
  }

  List<Widget> _body(BuildContext context, List<ImportedDay> days) {
    final c = context.signal;
    if (days.isEmpty) {
      return [
        ReadingHero(eyebrow: 'From your earlier app', value: Quantity.of('0', 'nights'), color: c.sand,
            story: 'Nothing imported yet. Add a WHOOP or NOOP export under You › Bring your history.'),
      ];
    }
    final whoop = days.where((d) => d.fromWhoop).length, noop = days.length - whoop;
    final from = [if (noop > 0) '$noop from NOOP', if (whoop > 0) '$whoop from WHOOP'].join(', ');
    final app = whoop == 0 ? 'NOOP' : noop == 0 ? 'WHOOP' : 'WHOOP and NOOP';

    Widget card(String title, Color color, String? unit, double? Function(ImportedDay) pick, String Function(double) fmt) {
      final s = importedSeries(days, pick);
      final have = s.values.whereType<double>().toList()..sort();
      final median = have.isEmpty ? null : have[have.length ~/ 2];
      return DashCard(
        title: title,
        color: color,
        value: median == null ? '—' : fmt(median),
        unit: median == null ? null : unit,
        note: median == null ? 'Not in the export' : 'median of ${have.length}',
        picture: have.length >= 2
            ? TrendPicture(values: s.values, color: color, normal: normalOf(s.values), dates: s.dates)
            : null,
      );
    }

    String hm(double h) => '${h.floor()} h ${((h - h.floor()) * 60).round().toString().padLeft(2, '0')} m';
    return [
      ReadingHero(
        eyebrow: 'From your earlier app',
        value: Quantity.of('${days.length}', days.length == 1 ? 'night' : 'nights'),
        color: c.sand,
        detail: '${_date(days.first.date)} – ${_date(days.last.date)} · $from',
        story: 'Measured by $app with ${whoop > 0 && noop > 0 ? 'their' : 'its'} own methods, before SAND. '
            'They fill your cards until SAND has nights of its own, always marked as from your earlier app. '
            'Their scores are never shown.',
      ),
      const SizedBox(height: Gap.s16),
      DashGrid([
        card('HRV', c.recovery, 'ms', (d) => d.hrv, (v) => v.round().toString()),
        card('Resting heart rate', c.recovery, 'bpm', (d) => d.restingHr, (v) => v.round().toString()),
        card('Breathing', c.sleep, '/min', (d) => d.breathing, (v) => v.toStringAsFixed(1)),
        card('Asleep', c.sleep, null, (d) => d.asleepHours, hm),
      ]),
      const SandSectionTitle('What SAND does with them'),
      Text(
        'The last 60 days of HRV, resting heart rate and breathing start your Reserve and the normal '
        'on Sleep\'s cards, until SAND has 30 nights of its own. The Data cards show them before '
        'SAND\'s first night.',
        style: SandType.body.copyWith(color: c.textSecondary),
      ),
      const SizedBox(height: Gap.s16),
      const MethodDisclosure(MethodNote(
        summary: 'One night per day, the one you woke from. Where both exports have a day, WHOOP\'s row is kept. '
            'Days from SAND\'s first night on are left out, so a day never has two apps\' values. Each card is '
            'the median of the nights that have it; the band is the middle of their spread.',
        citation: 'docs/features/switching-from-whoop-noop.md',
        confidence: 'As measured by the other app; not checked against SAND',
        version: 'import-v1',
      )),
    ];
  }
}
