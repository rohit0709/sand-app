import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';

import '../data/clock.dart';
import '../data/database.dart';
import '../data/export.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../design/statistics.dart' show KeyValueTable;
import '../devices/phone_storage.dart' show storageSize;
import 'training/common.dart' show showSandSheet;

/// Where the time of the last export is kept, for You's row.
const kExportLastAt = 'export.lastAt';

/// The same label, kept live: You's row listens, the sheet sets it.
final exportLast = ValueNotifier<String?>(null);

/// "Last 31 Oct", for You's Export row; null before the first export.
Future<String?> exportLastLabel() async {
  try {
    final ms = (await SharedPreferences.getInstance()).getInt(kExportLastAt);
    if (ms == null) return null;
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return 'Last ${d.day} ${months[d.month - 1]}';
  } catch (_) {
    return null;
  }
}

/// Export everything (docs/design/you-page.md §7). Dragging the sheet down
/// stops a pack under way.
Future<void> showExportSheet(BuildContext context) async {
  final db = AppScope.dbOf(context);
  final cancel = ExportCancel();
  await showSandSheet<void>(context, (_) => ExportSheet(db: db, cancel: cancel));
  cancel.cancel();
}

typedef Exporter = Future<File> Function(AppDatabase db, {void Function(double)? onProgress, ExportCancel? cancel});

class ExportSheet extends StatefulWidget {
  const ExportSheet({super.key, required this.db, required this.cancel, this.exporter = exportDatabase, this.sharer = shareFile});
  final AppDatabase db;
  final ExportCancel cancel;
  final Exporter exporter;
  final Future<void> Function(File file) sharer;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  double? _progress;
  String? _failure;
  late final Future<List<(String, String)>> _held = _load();

  Future<List<(String, String)>> _load() async {
    Future<int> count(String sql) async => (await widget.db.customSelect(sql).getSingle()).read<int>('n');
    final nights = await count('SELECT COUNT(*) AS n FROM sleep_nights');
    final sessions = await count('SELECT COUNT(*) AS n FROM training_sessions');
    final use = await widget.db.storageUse();
    return [('Nights', '$nights'), ('Sessions', '$sessions'), ('Size', '${storageSize(use.file)} before packing')];
  }

  void _fail(String why) {
    if (mounted) {
      setState(() {
        _progress = null;
        _failure = why;
      });
    }
  }

  Future<void> _run() async {
    final nav = Navigator.of(context);
    setState(() {
      _progress = 0;
      _failure = null;
    });
    try {
      final f = await widget.exporter(widget.db, cancel: widget.cancel, onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      });
      if (!mounted) return;
      try {
        await (await SharedPreferences.getInstance()).setInt(kExportLastAt, appNow().millisecondsSinceEpoch);
      } catch (_) {}
      exportLast.value = await exportLastLabel();
      Feel.done();
      nav.pop();
      await widget.sharer(f);
    } on ExportCancelled {
      // The sheet was dragged down: nothing to show.
    } on ExportNoSpace catch (e) {
      _fail('Not enough free space: needs ${storageSize(e.needBytes)}.');
    } catch (_) {
      _fail('Couldn\'t export. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final p = _progress;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Export everything', style: SandType.title.copyWith(color: c.text)),
        const SizedBox(height: Gap.s8),
        Text(
          'One file with all your nights, days, sessions and settings. Open it on your Mac with SAND\'s tools, or keep it as a backup.',
          style: SandType.body.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: Gap.s16),
        FutureBuilder<List<(String, String)>>(
          future: _held,
          builder: (context, snap) => KeyValueTable(snap.data ?? const [('Nights', '…'), ('Sessions', '…'), ('Size', '…')]),
        ),
        const SizedBox(height: Gap.s24),
        if (p == null)
          SandButton('Export', color: c.sand, onTap: _run, feel: Feel.commit)
        else
          Semantics(
            label: 'Packing ${(p * 100).round()} percent',
            excludeSemantics: true,
            child: Container(
              height: 52,
              decoration: ShapeDecoration(
                color: c.sand.withValues(alpha: 0.14),
                shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(28)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(widthFactor: p.clamp(0, 1), heightFactor: 1, child: ColoredBox(color: c.sand)),
                  ),
                  Text('Packing · ${(p * 100).round()} %', style: SandType.headline.copyWith(color: c.text, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        if (_failure != null) ...[
          const SizedBox(height: Gap.s8),
          Text(_failure!, style: SandType.subhead.copyWith(color: c.warning)),
        ],
      ],
    );
  }
}
