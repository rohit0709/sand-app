import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/database.dart';
import '../../data/exercises.dart';
import '../../data/lift_units.dart';
import '../../data/training.dart';
import '../../design/analytics.dart';
import '../../design/components.dart';
import '../../design/sand_icons.dart';
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import '../../design/statistics.dart';
import '../../design/trend_chart.dart';
import 'common.dart';
import '../../design/sand_motion_nav.dart' show SandRoute;
import '../../design/sand_live.dart' show SandField;

/// The exercise library: search and filter; pick one (when [onPick]) or
/// open it (docs/areas/exercise-library.md).
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.onPick, this.onPickMany, this.title = 'Library'});
  final ValueChanged<Exercise>? onPick;

  /// Pick several: tap to tick, then Add.
  final ValueChanged<List<Exercise>>? onPickMany;
  final String title;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  ExerciseLibrary? _lib;
  final _q = TextEditingController();
  String? _muscle, _equipment, _pattern;
  final List<Exercise> _picked = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lib = await ExerciseLibrary.load(AppScope.dbOf(context));
      if (mounted) setState(() => _lib = lib);
    });
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _filter(String title, List<String> options, String? current, ValueChanged<String?> set) async {
    final picked = await showSandSheet<String>(
      context,
      (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: SandType.title.copyWith(color: context.signal.text)),
          const SizedBox(height: Gap.s16),
          Wrap(spacing: Gap.s8, runSpacing: Gap.s8, children: [
            Choice('Any', selected: current == null, onTap: () => Navigator.of(sheet).pop('')),
            for (final o in options) Choice(capitalise(o), selected: current == o, onTap: () => Navigator.of(sheet).pop(o)),
          ]),
        ],
      ),
    );
    if (picked != null) setState(() => set(picked.isEmpty ? null : picked));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final lib = _lib;
    final results = lib?.search(_q.text, muscle: _muscle, equipment: _equipment, pattern: _pattern) ?? const <Exercise>[];
    final many = widget.onPickMany != null;
    void tap(Exercise e) {
      if (many) {
        setState(() => _picked.contains(e) ? _picked.remove(e) : _picked.add(e));
      } else if (widget.onPick != null) {
        widget.onPick!(e);
      } else {
        Navigator.of(context).push(SandRoute(builder: (_) => ExerciseScreen(exercise: e)));
      }
    }

    Widget row(Exercise e) {
      final r = SandRow(
        title: e.name,
        subtitle: [e.primary.map(capitalise).join(', '), capitalise(e.equipment)].where((x) => x.isNotEmpty).join(', '),
        // Opening one gets the row's chevron; picking shows what a tap does.
        onTap: many || widget.onPick != null ? null : () => tap(e),
        trailing: many
            ? SandIcon(_picked.contains(e) ? SandIcons.done : SandIcons.notDone,
                size: 20, color: _picked.contains(e) ? c.sand : c.textTertiary)
            : widget.onPick != null
                ? SandIcon(SandIcons.add, size: 18, color: c.textTertiary)
                : null,
      );
      return many || widget.onPick != null ? SandPress(onTap: () => tap(e), feel: many ? Feel.choose : null, child: r) : r;
    }

    return SandPage(
      title: widget.title,
      tone: Tone.activity,
      quietSky: true,
      leading: const BackLink(),
      actions: [
        if (many && _picked.isNotEmpty)
          SandButton('Add ${_picked.length}',
              color: c.sand, height: 36, expand: false, feel: Feel.commit, onTap: () => widget.onPickMany!(_picked)),
      ],
      children: [
        SandField(
          controller: _q,
          hint: 'Search ${lib?.all.length ?? ''} exercises',
          icon: SandIcons.search,
          capitalise: false,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Gap.s12),
        if (lib != null)
          Wrap(spacing: Gap.s8, runSpacing: Gap.s8, children: [
            Choice(_muscle == null ? 'Muscle' : capitalise(_muscle!), selected: _muscle != null,
                onTap: () => _filter('Muscle', lib.muscles, _muscle, (v) => _muscle = v)),
            Choice(_equipment == null ? 'Equipment' : capitalise(_equipment!), selected: _equipment != null,
                onTap: () => _filter('Equipment', lib.equipments, _equipment, (v) => _equipment = v)),
            Choice(_pattern == null ? 'Movement' : capitalise(_pattern!), selected: _pattern != null,
                onTap: () => _filter('Movement', lib.patterns, _pattern, (v) => _pattern = v)),
          ]),
        if (lib == null)
          const SizedBox(height: 200)
        else ...[
          SandSectionTitle('${results.length} exercises', top: Gap.s24),
          if (results.isNotEmpty) SandGroup(children: [for (final e in results.take(80)) row(e)]),
          if (results.length > 80)
            Padding(
              padding: const EdgeInsets.only(top: Gap.s12),
              child: Text('Showing 80; search or filter to narrow.', style: SandType.footnote.copyWith(color: c.textTertiary)),
            ),
        ],
      ],
    );
  }
}

/// One exercise: what it trains, how to do it, and your progress on it.
class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({super.key, required this.exercise});
  final Exercise exercise;

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  List<LoggedSet>? _sets;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final rows = await AppScope.dbOf(context).setsForExercise(widget.exercise.id);
      if (mounted) setState(() => _sets = loggedSets(rows));
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final e = widget.exercise;
    final sets = _sets ?? const <LoggedSet>[];
    final rec = recordsOf(sets);
    // Best estimated one-rep max per day.
    final byDay = <DateTime, double>{};
    for (final s in sets) {
      final d = DateTime(s.at.year, s.at.month, s.at.day);
      final v = s.estimate;
      if (v != null && v > (byDay[d] ?? 0)) byDay[d] = v;
    }
    final pts = [for (final d in byDay.keys.toList()..sort()) TrendPoint(d, byDay[d] == null ? null : liftUnits.value.show(byDay[d]!))];
    return ReadingPage(
      children: [
        ReadingHero(
          eyebrow: e.name,
          value: rec.bestE1rm == null ? Quantity.none : Quantity.of(rec.bestE1rm!.toStringAsFixed(1), 'kg e1RM'),
          color: c.strain,
          story: sets.isEmpty
              ? 'Your progress appears here once you log it. ${e.primary.isEmpty ? '' : 'Works ${e.primary.join(', ')}.'}'
              : 'Best estimated one-rep max from ${sets.length} working sets.',
        ),
        const SizedBox(height: Gap.s16),
        Wrap(spacing: Gap.s8, runSpacing: Gap.s8, children: [
          for (final m in e.primary) Choice(capitalise(m), selected: true, onTap: () {}),
          for (final m in e.secondary) Choice(capitalise(m), selected: false, onTap: () {}),
        ]),
        if (pts.length >= 2) ...[
          const SizedBox(height: Gap.s24),
          ChartFrame(
            title: 'Estimated one-rep max',
            builder: (onReadout) => TrendChart(points: pts, color: c.strain, decimals: 1, unit: ' ${liftUnits.value.label}', onReadout: onReadout),
          ),
        ],
        if (rec.repMax.isNotEmpty) ...[
          const SandSectionTitle('Heaviest for each rep count'),
          DataTableView(
            columns: const [('Reps', false), ('Heaviest', true), ('When', true)],
            rows: [
              for (final r in rec.repMax.keys.toList()..sort())
                ['$r', liftUnits.value.words(rec.repMax[r]!.$1), '${rec.repMax[r]!.$2.day}/${rec.repMax[r]!.$2.month}'],
            ],
          ),
        ],
        const SandSectionTitle('About'),
        KeyValueTable([
          ('Movement', capitalise(e.pattern)),
          ('Equipment', capitalise(e.equipment)),
          if (e.level != null) ('Level', capitalise(e.level!)),
          if (e.qualities.isNotEmpty) ('Trains', e.qualities.join(', ')),
        ]),
        if (e.instructions.isNotEmpty) ...[
          const SandSectionTitle('How to do it'),
          SandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, s) in e.instructions.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : Gap.s12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 24, child: Text('${i + 1}', style: SandType.body.copyWith(color: c.textTertiary))),
                        Expanded(child: Text(s, style: SandType.body.copyWith(color: c.textSecondary))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: Gap.s24),
        SandGroup(children: [
          SandRow(
            leading: SandIconDot(SandIcons.search, color: c.sand),
            title: 'Look it up',
            subtitle: 'Videos and form guides on the web',
            onTap: () => launchUrl(
              Uri.parse('https://www.youtube.com/results?search_query=${Uri.encodeQueryComponent('${e.name} exercise form')}'),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ]),
        const SizedBox(height: Gap.s16),
        Text('Library: free-exercise-db, public domain. Movement and qualities assigned by rule.',
            style: SandType.footnote.copyWith(color: c.textTertiary)),
      ],
    );
  }
}
