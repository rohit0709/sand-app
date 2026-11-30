import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show NutritionGoal, kMorningBaselineNights;
import 'package:path_provider/path_provider.dart';
import 'package:store/store.dart';

import '../app.dart' show appearance;
import '../data/clock.dart';
import '../data/database.dart';
import '../data/lift_units.dart';
import '../data/openstrap_check.dart';
import '../data/profile.dart';
import '../data/tank.dart' show kNormalDays;
import '../data/today_data.dart';
import '../data/tonight.dart';
import '../data/whoop_import.dart';
import '../design/analytics.dart' show MethodDisclosure;
import '../design/charts.dart' show hhmm;
import '../design/components.dart';
import '../design/sand_icons.dart';
import '../design/sand_motion_nav.dart' show SandToast;
import '../design/sand_strap.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../devices/notifications.dart';
import '../devices/notify/notify_settings.dart';
import '../devices/phone_storage.dart';
import '../today/today_model.dart' show MethodNote;
import 'notifications_screen.dart';
import 'places_screen.dart';
import 'profile_screen.dart';
import 'strap_entry.dart';
import 'strap_lead.dart';
import 'tab_common.dart' show openPage;
import 'training/common.dart' show showSandSheet;
import 'training/lift_units_sheet.dart';
import 'you_export_sheet.dart';

/// The version shown in About; keep in step with pubspec.yaml (`0.1.0+1`).
const kSandVersion = '0.1.0';
const kSandBuild = '1';

/// Strap, body, notifications, appearance, data and about (docs/design/you-page.md).
class YouScreen extends StatefulWidget {
  const YouScreen({super.key});

  @override
  State<YouScreen> createState() => _YouScreenState();
}

class _YouScreenState extends State<YouScreen> {
  bool _importing = false;

  Future<void> _importWhoop() async {
    final db = AppScope.dbOf(context);
    setState(() => _importing = true);
    try {
      final r = await pickAndImportWhoopExport(db, appNow());
      if (r == null || !mounted) return;
      final days = r.counts.cycles;
      SandToast.show(
        context,
        r.recentNights > 0
            ? 'Saved $days days. Reserve starts from your last ${r.recentNights.clamp(0, kMorningBaselineNights)} nights.'
            : 'Saved $days days. They are over $kNormalDays days old, so Reserve learns from SAND\'s nights.',
      );
    } catch (e) {
      if (mounted) SandToast.show(context, 'Couldn\'t read those files. Pick the WHOOP CSVs or NOOP\'s export zip.');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    return SandPage(
      title: 'You',
      tone: Tone.today,
      quietSky: true,
      leading: const BackLink('Today'),
      children: [
        ListenableBuilder(listenable: strapListenable(), builder: (context, _) => _strapCard(context)),
        const SandSectionTitle('About you', top: Gap.s32),
        SandGroup(divided: false, children: [
          ValueListenableBuilder<ProfileData>(
            valueListenable: profile,
            builder: (context, p, _) => _bodyRow(context, p),
          ),
          ValueListenableBuilder<ProfileData>(
            valueListenable: profile,
            builder: (context, p, _) => SandRow(
              title: 'Eating goal',
              value: p.goal.title,
              onTap: () => _pickGoal(context),
            ),
          ),
          StreamBuilder<List<PlaceRow>>(
            stream: db.watchPlaces(),
            builder: (context, snap) {
              final names = [for (final p in snap.data ?? const <PlaceRow>[]) p.name];
              return SandRow(
                title: 'Places',
                value: placesValue(names),
                valueColor: names.isEmpty ? c.sand : null,
                subtitle: names.isEmpty ? 'They tell SAND what each activity was.' : null,
                onTap: () => openPage(context, const BackLabel('You', child: PlacesScreen())),
              );
            },
          ),
        ]),
        const SandSectionTitle('Training', top: Gap.s32),
        SandGroup(divided: false, children: [
          ValueListenableBuilder<LiftUnits>(
            valueListenable: liftUnits,
            builder: (context, l, _) => SandRow(title: 'Weights', value: liftUnitsValue(l), onTap: () => showLiftUnits(context)),
          ),
        ]),
        const SandSectionTitle('Notifications', top: Gap.s32),
        SandGroup(divided: false, children: [_NotificationsRow(tonight: _tonight(context))]),
        const SandSectionTitle('Appearance', top: Gap.s32),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: appearance,
          builder: (context, mode, _) => Segmented(
            expand: true,
            options: const ['System', 'Light', 'Dark'],
            index: mode.index,
            onChanged: (i) => appearance.value = ThemeMode.values[i],
          ),
        ),
        const SandSectionTitle('Your data', top: Gap.s32),
        SandGroup(divided: false, children: [
          if (!kIsWeb) const _StorageRow(),
          const _ExportRow(),
          StreamBuilder<ImportCounts>(
            stream: db.watchCounts(),
            builder: (context, snap) {
              final n = snap.data;
              final none = n == null || n.total == 0;
              return SandRow(
                title: 'Bring your history',
                subtitle: none
                    ? 'From WHOOP or NOOP: starts Reserve on your first morning.'
                    : '${n.cycles} days from WHOOP or NOOP. Their own scores are never shown.',
                value: _importing ? 'Reading…' : (none ? 'Add' : 'Update'),
                valueColor: c.sand,
                onTap: _importing ? null : _importWhoop,
              );
            },
          ),
        ]),
        const SizedBox(height: Gap.s32),
        SandGroup(divided: false, children: [
          SandRow(title: 'SAND 0.1 · open source', onTap: () => showSandSheet<void>(context, (_) => const _AboutSheet())),
        ]),
        const SizedBox(height: Space.xxl),
        const Center(child: SandMark()),
        const SizedBox(height: Space.xl),
      ],
    );
  }

  /// Tonight's bedtime, when Today's data has loaded (the scope may be absent
  /// in a test).
  DateTime? _tonight(BuildContext context) {
    final d = context.getInheritedWidgetOfExactType<TodayScope>()?.notifier;
    final pic = d?.picture;
    return pic == null ? null : TonightPlan.of(pic, tank: d?.tank).inBedBy;
  }

  Widget _strapCard(BuildContext context) {
    final input = strapCardInput();
    final page = strapScreen();
    if (input == null || page == null) {
      return const StrapCard(title: 'Strap', line1: 'Connect from the phone app.');
    }
    return strapLeadCard(context, input, onTap: () => openPage(context, page));
  }

  Widget _bodyRow(BuildContext context, ProfileData p) {
    final c = context.signal;
    if (!p.complete) {
      return SandRow(
        title: 'Body',
        value: 'Add',
        valueColor: c.sand,
        subtitle: 'Needed for calories and Load.',
        onTap: () => openPage(context, const BackLabel('You', child: ProfileScreen())),
      );
    }
    final w = p.weightKg!;
    final age = appNow().year - p.birthYear!;
    return SandRow(
      title: 'Body',
      value: '$age · ${p.heightCm!.round()} cm · ${w.toStringAsFixed(w % 1 == 0 ? 0 : 1)} kg',
      onTap: () => openPage(context, const BackLabel('You', child: ProfileScreen())),
    );
  }

  Future<void> _pickGoal(BuildContext context) => showSandSheet<void>(context, (sheet) {
        final c = sheet.signal;
        const lines = {
          NutritionGoal.lose: 'Targets sit below what you burn',
          NutritionGoal.maintain: 'Targets match what you burn',
          NutritionGoal.gain: 'Targets sit above what you burn',
        };
        return ValueListenableBuilder<ProfileData>(
          valueListenable: profile,
          builder: (_, p, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Eating goal', style: SandType.title.copyWith(color: c.text)),
              const SizedBox(height: Gap.s8),
              for (final g in NutritionGoal.values)
                SandRow(
                  title: g.title,
                  subtitle: lines[g],
                  trailing: g == p.goal ? SandIcon(SandIcons.check, size: 18, color: c.sand) : null,
                  onTap: () {
                    saveProfile(p.copyWith(goal: g));
                    Navigator.of(sheet).pop();
                  },
                ),
            ],
          ),
        );
      });
}

/// "Gym, academy and 2 more", "Gym and academy", "Gym"; "Add" when none.
String placesValue(List<String> names) => switch (names.length) {
      0 => 'Add',
      1 => names[0],
      2 => '${names[0]} and ${names[1].toLowerCase()}',
      final n => '${names[0]}, ${names[1].toLowerCase()} and ${n - 2} more',
    };

/// "7 on · quiet 22:30": the switches that are on (the hidden N13 and N16
/// left out) and tonight's quiet start.
String notificationsValue(NotifySettings s, DateTime? inBedBy) {
  final on = NotifySettings.defaults.keys.where((id) => id != 'N13' && id != 'N16' && s.on(id)).length;
  return '$on on · quiet ${hhmm(inBedBy ?? DateTime(2000, 1, 1, 22, 30))}';
}

class _NotificationsRow extends StatefulWidget {
  const _NotificationsRow({required this.tonight});
  final DateTime? tonight;

  @override
  State<_NotificationsRow> createState() => _NotificationsRowState();
}

class _NotificationsRowState extends State<_NotificationsRow> {
  late Future<(NotifySettings, NotePermission)> _state = _load();

  Future<(NotifySettings, NotePermission)> _load() async =>
      (await NotifySettings.load(), await SandNotifications.instance.permission());

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return FutureBuilder<(NotifySettings, NotePermission)>(
      future: _state,
      builder: (context, snap) {
        final st = snap.data;
        Future<void> open() async {
          await openPage(context, const NotificationsScreen());
          if (mounted) setState(() => _state = _load());
        }

        if (st == null) return SandRow(title: 'Notifications', value: '…', onTap: open);
        final (settings, perm) = st;
        return switch (perm) {
          NotePermission.notAsked => SandRow(
              title: 'Notifications',
              value: 'Not asked yet',
              subtitle: 'SAND asks after your first measured night.',
              onTap: open,
            ),
          NotePermission.denied => SandRow(
              title: 'Notifications',
              value: 'Off',
              valueColor: c.warning,
              valueNote: 'Turned off in iPhone Settings.',
              noteColor: c.warning,
              onTap: open,
            ),
          NotePermission.allowed =>
            SandRow(title: 'Notifications', value: notificationsValue(settings, widget.tonight), onTap: open),
        };
      },
    );
  }
}

class _ExportRow extends StatefulWidget {
  const _ExportRow();

  @override
  State<_ExportRow> createState() => _ExportRowState();
}

class _ExportRowState extends State<_ExportRow> {
  @override
  void initState() {
    super.initState();
    exportLastLabel().then((v) => exportLast.value ??= v);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
        valueListenable: exportLast,
        builder: (context, last, _) => SandRow(
          title: 'Export everything',
          value: last,
          onTap: () => showExportSheet(context),
        ),
      );
}

class _AboutSheet extends StatelessWidget {
  const _AboutSheet();

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final check = OpenStrapCheck.run();
    final rmssd = check.rmssdMs?.toStringAsFixed(2) ?? '–';
    final crc = check.crc8 == null ? 'not part of the web build' : '0x${check.crc8!.toRadixString(16).padLeft(2, '0')}';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SAND $kSandVersion (build $kSandBuild)', style: SandType.title.copyWith(color: c.text)),
        const SizedBox(height: Gap.s8),
        Text('Open source, AGPL-3.0', style: SandType.body.copyWith(color: c.textSecondary)),
        const SizedBox(height: Gap.s4),
        Text('Not a medical device.', style: SandType.body.copyWith(color: c.textSecondary)),
        const SizedBox(height: Gap.s16),
        SandButton(
          'Licences',
          kind: SandButtonKind.tinted,
          color: c.sand,
          height: 44,
          onTap: () => showLicensePage(context: context, applicationName: 'SAND', applicationVersion: kSandVersion),
        ),
        const SizedBox(height: Gap.s24),
        Text('Self-check', style: SandType.headline.copyWith(color: c.text)),
        const SizedBox(height: Gap.s4),
        Text(
          check.passed
              ? 'Passed. SAND\'s numbers match the reference test.'
              : 'Failed. Export your data and send it to the developer.',
          style: SandType.body.copyWith(color: check.passed ? c.textSecondary : c.warning),
        ),
        const SizedBox(height: Gap.s8),
        MethodDisclosure(MethodNote(
          summary: 'Metrics test RMSSD $rmssd ms (expected ${OpenStrapCheck.expectedRmssd}). Protocol CRC-8 $crc.',
          citation: 'Reference test shipped with SAND',
          confidence: check.passed ? 'Passed' : 'Failed',
          version: 'SAND $kSandVersion',
        )),
      ],
    );
  }
}

typedef _Storage = ({int total, List<StoragePart> parts, List<String> lostDays});

Future<_Storage> _loadStorage(AppDatabase db) async =>
    phoneStorage(db, await getApplicationDocumentsDirectory());

/// "7.2 MB on this phone", and what each part is (docs/devices/sync-and-storage.md).
class _StorageRow extends StatefulWidget {
  const _StorageRow();

  @override
  State<_StorageRow> createState() => _StorageRowState();
}

class _StorageRowState extends State<_StorageRow> {
  Future<_Storage>? _use;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _use ??= _loadStorage(AppScope.dbOf(context));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return FutureBuilder<_Storage>(
      future: _use,
      builder: (context, snap) {
        final u = snap.data;
        final lost = u?.lostDays.length ?? 0;
        return SandRow(
          title: 'On this phone',
          value: u == null ? '…' : storageSize(u.total),
          subtitle: lost == 0 ? 'Nothing leaves it unless you export it.' : null,
          valueNote: lost == 0 ? null : '$lost ${lost == 1 ? 'day' : 'days'} never reached your Mac.',
          noteColor: c.strain,
          onTap: u == null
              ? null
              : () async {
                  await showSandSheet<void>(context, (_) => _StorageSheet(u));
                  if (mounted) setState(() => _use = _loadStorage(AppScope.dbOf(context)));
                },
        );
      },
    );
  }
}

class _StorageSheet extends StatelessWidget {
  const _StorageSheet(this.use);
  final _Storage use;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Storage', style: SignalType.title.copyWith(color: c.text)),
        const SizedBox(height: Space.xs),
        Text(
          '${storageSize(use.total)} on this phone. Each finished day goes to your Mac at full detail; '
          'the phone then keeps only what the app needs.',
          style: SignalType.caption.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: Space.md),
        for (final p in use.parts)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.label, style: SignalType.body.copyWith(color: c.text)),
                      const SizedBox(height: 2),
                      Text(p.note, style: SignalType.caption.copyWith(color: c.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(width: Space.md),
                Text(storageSize(p.bytes), style: SignalType.number.copyWith(color: c.text)),
              ],
            ),
          ),
        if (use.lostDays.isNotEmpty) ...[
          const SizedBox(height: Space.sm),
          Text(
            'Never reached the Mac (dropped after 14 days): ${use.lostDays.join(', ')}. '
            'Heart rate for these days is still here; their full detail is gone.',
            style: SignalType.caption.copyWith(color: c.textSecondary),
          ),
        ],
      ],
    );
  }
}
