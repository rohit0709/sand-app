import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:metrics/metrics.dart' show RoundsSummary, Second, bjjRounds, fitterOver, median;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';

import '../../data/clock.dart';
import '../../data/database.dart';
import '../../data/training.dart';
import '../../design/analytics.dart';
import '../../design/components.dart';
import '../../design/sand_charts.dart' show Sparkline;
import '../../design/sand_icons.dart';
import '../../design/sand_live.dart' show SandField;
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import '../../design/statistics.dart';
import '../tab_common.dart';
import '../training/bjj_screen.dart' show BjjSummaryScreen, kBelts, kBjjTags;
import '../training/common.dart';

/// Data › BJJ: mat time, your gas tank, what you work on, your hardest
/// sessions (docs/tasks/R15, spec docs/metrics/80-performance-and-plan.md §7).

const _phases = ['Drilling', 'Sparring', 'Open mat'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

Map<String, Object?> _extra(TrainingSessionRow s) {
  try {
    return (jsonDecode(s.extra) as Map).cast<String, Object?>();
  } catch (_) {
    return {};
  }
}

List<Map<String, Object?>> _list(Map<String, Object?> x, String k) =>
    [for (final e in (x[k] as List?) ?? const []) if (e is Map) e.cast<String, Object?>()];

DateTime _at(int epoch) => DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
DateTime _monday(DateTime t) => DateTime(t.year, t.month, t.day).subtract(Duration(days: t.weekday - 1));

class HardSession {
  const HardSession({required this.id, required this.at, required this.title, required this.rounds, required this.peak, required this.cost});
  final int id;
  final DateTime at;
  final String title;
  final int rounds;
  final int? peak;
  final double cost;
}

class BjjData {
  const BjjData({
    required this.weeks,
    required this.sessions,
    required this.rounds,
    required this.hours,
    required this.hoursBefore,
    required this.matWeeks,
    required this.hrSeries,
    required this.dropSeries,
    required this.fitter,
    required this.tags,
    required this.leastTag,
    required this.hardest,
  });
  final int weeks;
  final int sessions, rounds;
  final double hours, hoursBefore;

  /// Per week (Monday, seconds per phase), oldest first.
  final List<(DateTime, Map<String, double>)> matWeeks;

  /// Per session with rounds, oldest first.
  final List<double> hrSeries, dropSeries;
  final bool fitter;

  /// Counts in the period, most first.
  final List<(String, int)> tags;

  /// The least-practised tag used before and how often it came up in the period.
  final (String, int)? leastTag;
  final List<HardSession> hardest;

  bool get hasGasTank => hrSeries.length >= 4;
}

/// Splits a session's time into drilling, sparring and open mat. Warm-up counts
/// as drilling. Phase marks say when each began (the first runs from the start);
/// with none, logged rounds are sparring and the rest drilling.
Map<String, double> matSplit(int start, int end, Map<String, Object?> x) {
  final out = {for (final p in _phases) p: 0.0};
  final marks = _list(x, 'phases')..sort((a, b) => ((a['at'] as num?) ?? 0).compareTo((b['at'] as num?) ?? 0));
  String name(Object? n) => n == 'Open mat' ? 'Open mat' : n == 'Sparring' ? 'Sparring' : 'Drilling';
  if (marks.isNotEmpty) {
    for (final (i, m) in marks.indexed) {
      final from = i == 0 ? start : ((m['at'] as num).toInt()).clamp(start, end);
      final to = i + 1 < marks.length ? ((marks[i + 1]['at'] as num).toInt()).clamp(start, end) : end;
      if (to > from) out[name(m['name'])] = out[name(m['name'])]! + (to - from);
    }
    return out;
  }
  var spar = 0;
  for (final r in _list(x, 'rounds')) {
    if (r['start'] is num && r['end'] is num) spar += math.max(0, (r['end'] as num).toInt() - (r['start'] as num).toInt());
  }
  spar = math.min(spar, end - start);
  out['Sparring'] = spar.toDouble();
  out['Drilling'] = (end - start - spar).toDouble();
  return out;
}

Future<BjjData> loadBjj(AppDatabase db, List<TrainingSessionRow> all, {required int weeks, required DateTime now}) async {
  final today = DateTime(now.year, now.month, now.day);
  final from = today.subtract(Duration(days: weeks * 7 - 1));
  final to = today.add(const Duration(hours: 23, minutes: 59, seconds: 59));
  final prevFrom = from.subtract(Duration(days: weeks * 7));
  final bjj = [for (final s in all) if (s.sport == 'bjj' && s.endUtc != null) s]
    ..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  bool within(TrainingSessionRow s, DateTime a, DateTime b) {
    final t = _at(s.startUtc);
    return !t.isBefore(a) && !t.isAfter(b);
  }

  double hoursOf(Iterable<TrainingSessionRow> l) => l.fold(0.0, (a, s) => a + (s.endUtc! - s.startUtc) / 3600);
  final inRange = [for (final s in bjj) if (within(s, from, to)) s];
  final before = [for (final s in bjj) if (within(s, prevFrom, from.subtract(const Duration(seconds: 1)))) s];

  final byWeek = <DateTime, Map<String, double>>{};
  for (final s in inRange) {
    final w = _monday(_at(s.startUtc));
    final m = byWeek.putIfAbsent(w, () => {for (final p in _phases) p: 0.0});
    matSplit(s.startUtc, s.endUtc!, _extra(s)).forEach((k, v) => m[k] = m[k]! + v);
  }
  final matWeeks = <(DateTime, Map<String, double>)>[];
  for (var w = _monday(from); !w.isAfter(to); w = DateTime(w.year, w.month, w.day + 7)) {
    matWeeks.add((w, byWeek[w] ?? {for (final p in _phases) p: 0.0}));
  }

  var roundCount = 0;
  final summaries = <RoundsSummary>[];
  final hardest = <HardSession>[];
  for (final s in inRange) {
    final x = _extra(s);
    final rounds = [
      for (final r in _list(x, 'rounds'))
        if (r['start'] is num && r['end'] is num) ((r['start'] as num).toInt(), (r['end'] as num).toInt()),
    ];
    roundCount += _list(x, 'rounds').length;
    final rows = await db.strapSamplesBetween(s.startUtc, s.endUtc! + 70);
    if (rounds.isNotEmpty) {
      summaries.add(bjjRounds([for (final r in rows) Second(ts: r.tsEpoch, hr: r.hr)], rounds));
    }
    final cost = await sessionCost(db, s);
    if (cost != null) {
      final peaks = [for (final r in rows) if (r.tsEpoch <= s.endUtc! && r.hr != null && r.hr! > 0) r.hr!];
      hardest.add(HardSession(
        id: s.id,
        at: _at(s.startUtc),
        title: s.title,
        rounds: rounds.length,
        peak: peaks.isEmpty ? null : peaks.reduce(math.max),
        cost: cost,
      ));
    }
  }
  hardest.sort((a, b) => b.cost.compareTo(a.cost));

  final counts = <String, int>{};
  for (final s in inRange) {
    for (final t in _list(_extra(s), 'techniques')) {
      final tag = t['tag'];
      if (tag is String && tag.isNotEmpty) counts[tag] = (counts[tag] ?? 0) + 1;
    }
  }
  final tags = counts.entries.map((e) => (e.key, e.value)).toList()
    ..sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1));
  final used = <String>{
    for (final s in bjj)
      for (final t in _list(_extra(s), 'techniques'))
        if (t['tag'] is String && kBjjTags.contains(t['tag'])) t['tag'] as String,
  };
  (String, int)? least;
  for (final t in used) {
    final n = counts[t] ?? 0;
    if (least == null || n < least.$2 || (n == least.$2 && t.compareTo(least.$1) < 0)) least = (t, n);
  }
  if (least != null && (tags.isEmpty || least.$2 * 4 > tags.first.$2)) least = null;

  return BjjData(
    weeks: weeks,
    sessions: inRange.length,
    rounds: roundCount,
    hours: hoursOf(inRange),
    hoursBefore: hoursOf(before),
    matWeeks: matWeeks,
    hrSeries: [for (final r in summaries) if (r.meanHr != null) r.meanHr!],
    dropSeries: [for (final r in summaries) if (r.dropAfter != null) r.dropAfter!],
    fitter: fitterOver(summaries),
    tags: tags,
    leastTag: least,
    hardest: hardest.take(3).toList(),
  );
}

/// Median of the latest four, and its change since the first four (as in
/// [fitterOver]); the change is null under two values.
(double, double?) _latest(List<double> v) {
  final k = v.length >= 8 ? 4 : v.length ~/ 2;
  final value = median(v.sublist(math.max(0, v.length - 4)));
  return (value, k < 1 ? null : value - median(v.sublist(0, k)));
}

class BjjPage extends StatefulWidget {
  const BjjPage({super.key, this.weeks = 12});
  final int weeks;

  @override
  State<BjjPage> createState() => _BjjPageState();
}

class _BjjPageState extends State<BjjPage> {
  Future<BjjData>? _future;
  (int, int)? _key;

  @override
  Widget build(BuildContext context) {
    final db = AppScope.dbOf(context);
    return BackLabel(
      'Data',
      child: StreamBuilder<List<TrainingSessionRow>>(
        stream: db.watchTrainingSessions(),
        builder: (context, snap) {
          final all = snap.data ?? const <TrainingSessionRow>[];
          final now = appNow();
          final key = (all.length, widget.weeks * 100000 + now.day);
          if (_key != key || _future == null) {
            _key = key;
            _future = loadBjj(db, all, weeks: widget.weeks, now: now);
          }
          return FutureBuilder<BjjData>(
            future: _future,
            builder: (context, perf) {
              final d = perf.data;
              return ReadingPage(
                children: d == null
                    ? const []
                    : [
                        ..._top(context, d),
                        ..._mat(context, d),
                        ..._gas(context, d),
                        ..._tags(context, d),
                        ..._hardest(context, d),
                        const SandSectionTitle('Belt and journal', top: Gap.s32),
                        _BeltAndJournal(sessions: [for (final s in all) if (s.sport == 'bjj' && s.endUtc != null) s]),
                      ],
              );
            },
          );
        },
      ),
    );
  }

  List<Widget> _top(BuildContext context, BjjData d) {
    final c = context.signal;
    final range = '${d.weeks} weeks';
    final String story;
    if (d.fitter && d.hrSeries.length >= 2 && d.dropSeries.length >= 2) {
      final hr = _latest(d.hrSeries).$2!.abs().round();
      final drop = _latest(d.dropSeries).$2!.round();
      story = 'The same rounds cost you less: heart rate $hr bpm lower, and it falls $drop bpm further in the minute after each round.';
    } else if (d.sessions == 0) {
      story = 'Classes you log here build your mat hours, rounds, tags and hardest sessions.';
    } else {
      story = '${d.sessions} ${d.sessions == 1 ? 'session' : 'sessions'} and ${d.rounds} ${d.rounds == 1 ? 'round' : 'rounds'} in the last $range.';
    }
    final diff = d.hours - d.hoursBefore;
    final rounded = diff.abs().toStringAsFixed(1);
    final String? word = d.hoursBefore == 0 || rounded == '0.0'
        ? null
        : diff > 0
            ? '↑ $rounded h on the $range before'
            : '$rounded h less than before';
    return [
      ReadingHero(eyebrow: 'BJJ', value: Quantity.of(d.hours.toStringAsFixed(1), 'h'), color: c.strain, detail: 'on the mat', story: story),
      if (word != null)
        Padding(
          padding: const EdgeInsets.only(top: Gap.s8),
          child: Text(word, style: SandType.subhead.copyWith(color: diff > 0 ? c.positive : c.textSecondary)),
        ),
    ];
  }

  List<Widget> _mat(BuildContext context, BjjData d) {
    final c = context.signal;
    final total = d.matWeeks.fold(0.0, (a, w) => a + w.$2.values.fold(0.0, (x, y) => x + y));
    final colors = [c.strain.withValues(alpha: 0.22), c.strain.withValues(alpha: 0.55), c.strain];
    String label(DateTime t) => '${t.day} ${_months[t.month - 1]}';
    return [
      const SandSectionTitle('Mat time per week', top: Gap.s32),
      if (total == 0)
        Text('Finished BJJ sessions in this period show their weeks here.', style: SandType.footnote.copyWith(color: c.textTertiary))
      else ...[
        SizedBox(
          height: 120,
          child: CustomPaint(
            size: Size.infinite,
            painter: _StackPainter([for (final w in d.matWeeks) [for (final p in _phases) w.$2[p]! / 3600]], colors, c.hairline),
          ),
        ),
        const SizedBox(height: Gap.s8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label(d.matWeeks.first.$1), style: SandType.footnote.copyWith(color: c.textTertiary)),
          Text(label(d.matWeeks.last.$1), style: SandType.footnote.copyWith(color: c.textTertiary)),
        ]),
        const SizedBox(height: Gap.s12),
        Wrap(spacing: Gap.s16, runSpacing: Gap.s4, children: [
          for (final (i, p) in _phases.indexed)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[i], borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 6),
              Text(p, style: SandType.footnote.copyWith(color: c.textSecondary)),
            ]),
        ]),
      ],
    ];
  }

  List<Widget> _gas(BuildContext context, BjjData d) {
    final c = context.signal;
    Widget col(String title, List<double> v, {required bool wantFall}) {
      final (value, change) = _latest(v);
      final good = d.fitter && change != null && (wantFall ? change < 0 : change > 0);
      final word = !good
          ? null
          : wantFall
              ? '↓ ${change.abs().round()}, fitter'
              : '↑ ${change.abs().round()}, recovering faster';
      return Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: SandType.footnote.copyWith(color: c.textSecondary)),
          const SizedBox(height: Gap.s4),
          Text.rich(TextSpan(children: [
            TextSpan(text: '${value.round()}', style: SandType.largeTitle.copyWith(color: c.text)),
            TextSpan(text: ' bpm', style: SandType.footnote.copyWith(color: c.textSecondary)),
          ])),
          const SizedBox(height: Gap.s8),
          Sparkline(values: v, color: c.heart, width: 120, height: 36),
          const SizedBox(height: Gap.s4),
          Text(word ?? ' ', style: SandType.footnote.copyWith(color: c.positive)),
        ]),
      );
    }

    return [
      const SandSectionTitle('Your gas tank', top: Gap.s32),
      if (!d.hasGasTank || d.dropSeries.length < 4)
        Text('Log rounds in your BJJ sessions to see this.', style: SandType.footnote.copyWith(color: c.textTertiary))
      else ...[
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          col('Heart rate in rounds', d.hrSeries, wantFall: true),
          const SizedBox(width: Gap.s16),
          col('Drop in the minute after', d.dropSeries, wantFall: false),
        ]),
        if (!d.fitter) ...[
          const SizedBox(height: Gap.s8),
          Text('Not enough change yet to call it fitter.', style: SandType.footnote.copyWith(color: c.textTertiary)),
        ],
      ],
    ];
  }

  List<Widget> _tags(BuildContext context, BjjData d) {
    final c = context.signal;
    final top = d.tags.isEmpty ? 1 : d.tags.first.$2;
    final least = d.leastTag;
    return [
      const SandSectionTitle('What you work on', top: Gap.s32),
      if (d.tags.isEmpty)
        Text('Tag the techniques you log in a class to see what you work on.', style: SandType.footnote.copyWith(color: c.textTertiary))
      else ...[
        for (final (tag, n) in d.tags)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.s8),
            child: Row(children: [
              SizedBox(width: 96, child: Text(tag, style: SandType.subhead.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis)),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: math.max(6, box.maxWidth * n / top),
                      height: 10,
                      decoration: BoxDecoration(color: c.strain, borderRadius: BorderRadius.circular(5)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Gap.s8),
              SizedBox(width: 24, child: Text('$n', textAlign: TextAlign.right, style: SandType.footnote.copyWith(color: c.textSecondary, fontFeatures: const [FontFeature.tabularFigures()]))),
            ]),
          ),
        if (least != null)
          Padding(
            padding: const EdgeInsets.only(top: Gap.s4),
            child: Text(
              least.$2 == 0
                  ? "${least.$1} didn't come up in ${d.weeks} weeks."
                  : '${least.$1} came up ${least.$2 == 1 ? 'once' : '${least.$2} times'} in ${d.weeks} weeks.',
              style: SandType.footnote.copyWith(color: c.textTertiary),
            ),
          ),
      ],
    ];
  }

  List<Widget> _hardest(BuildContext context, BjjData d) {
    final c = context.signal;
    return [
      const SandSectionTitle('Your hardest sessions', top: Gap.s32),
      if (d.hardest.isEmpty)
        Text('Sessions with a strap on show how hard they were.', style: SandType.footnote.copyWith(color: c.textTertiary))
      else
        SandGroup(children: [
          for (final h in d.hardest)
            SandRow(
              title: h.title,
              subtitle: [
                '${h.at.day} ${_months[h.at.month - 1]}',
                '${h.rounds} ${h.rounds == 1 ? 'round' : 'rounds'}',
                if (h.peak != null) 'peak ${h.peak} bpm',
              ].join(' · '),
              value: '${h.cost.round()} pts',
              valueColor: c.strain,
              onTap: () => openPage(context, BjjSummaryScreen(sessionId: h.id)),
            ),
        ]),
    ];
  }
}

/// One stacked bar per week; heights are hours, phases bottom to top.
class _StackPainter extends CustomPainter {
  _StackPainter(this.weeks, this.colors, this.axis);
  final List<List<double>> weeks;
  final List<Color> colors;
  final Color axis;

  @override
  void paint(Canvas canvas, Size size) {
    final top = weeks.fold(1.0, (a, w) => math.max(a, w.fold(0.0, (x, y) => x + y)));
    final slot = size.width / weeks.length;
    final bar = math.min(slot * 0.7, 28.0);
    canvas.drawLine(Offset(0, size.height - 0.5), Offset(size.width, size.height - 0.5), Paint()..color = axis);
    for (final (i, w) in weeks.indexed) {
      var y = size.height - 1;
      final x = slot * i + (slot - bar) / 2;
      for (final (j, h) in w.indexed) {
        if (h <= 0) continue;
        final px = h / top * (size.height - 4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y - px, bar, px), const Radius.circular(2)),
          Paint()..color = colors[j],
        );
        y -= px;
      }
    }
  }

  @override
  bool shouldRepaint(_StackPainter o) => o.weeks != weeks || o.colors != colors;
}

/// Belt, promotions, submissions and the technique journal (from the old
/// BJJ progress screen).
class _BeltAndJournal extends StatefulWidget {
  const _BeltAndJournal({required this.sessions});
  final List<TrainingSessionRow> sessions;

  @override
  State<_BeltAndJournal> createState() => _BeltAndJournalState();
}

class _BeltAndJournalState extends State<_BeltAndJournal> {
  String _belt = 'White';
  int _stripes = 0;
  List<Map<String, Object?>> _promotions = const [];
  final _q = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadBelt();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _loadBelt() async {
    try {
      final p = await SharedPreferences.getInstance();
      setState(() {
        _belt = p.getString('bjj.belt') ?? 'White';
        _stripes = p.getInt('bjj.stripes') ?? 0;
        _promotions = [for (final e in jsonDecode(p.getString('bjj.promotions') ?? '[]') as List) (e as Map).cast<String, Object?>()];
      });
    } catch (_) {}
  }

  Future<void> _promote(String belt, int stripes) async {
    final promotions = [..._promotions, {'belt': belt, 'stripes': stripes, 'day': dayString(appNow())}];
    setState(() {
      _belt = belt;
      _stripes = stripes;
      _promotions = promotions;
    });
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('bjj.belt', belt);
      await p.setInt('bjj.stripes', stripes);
      await p.setString('bjj.promotions', jsonEncode(promotions));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final all = widget.sessions.toList()..sort((a, b) => b.startUtc.compareTo(a.startUtc));
    final rounds = [for (final s in all) ..._list(_extra(s), 'rounds')];
    final subsFor = <String, int>{}, subsAgainst = <String, int>{};
    for (final r in rounds) {
      final o = ((r['outcomes'] as List?) ?? const []).cast<String>();
      final name = (r['submission'] as String?)?.trim();
      if (name == null || name.isEmpty) continue;
      if (o.contains('Submitted them')) subsFor[name.toLowerCase()] = (subsFor[name.toLowerCase()] ?? 0) + 1;
      if (o.contains('Got submitted')) subsAgainst[name.toLowerCase()] = (subsAgainst[name.toLowerCase()] ?? 0) + 1;
    }
    final journal = [
      for (final s in all)
        for (final t in _list(_extra(s), 'techniques')) (t, _at(s.startUtc)),
    ];
    final q = _q.text.toLowerCase();
    final found = [
      for (final (t, d) in journal)
        if (q.isEmpty || '${t['name']} ${t['tag']} ${t['notes']}'.toLowerCase().contains(q)) (t, d),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
            const SizedBox(height: Gap.s8),
            Row(children: [
              Expanded(child: Text('$_belt belt${_stripes == 0 ? '' : ', $_stripes stripe${_stripes == 1 ? '' : 's'}'}',
                  style: SandType.title.copyWith(color: c.text))),
              SandButton(
                'Promoted?',
                color: c.sand,
                kind: SandButtonKind.text,
                height: 44,
                expand: false,
                onTap: () async {
                  var b = _belt;
                  var st = _stripes;
                  final ok = await showSandSheet<bool>(
                    context,
                    (sheet) => StatefulBuilder(
                      builder: (ctx, set) => Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Promotion', style: SandType.title.copyWith(color: c.text)),
                          const SizedBox(height: Gap.s12),
                          Wrap(spacing: Gap.s8, runSpacing: Gap.s8, children: [
                            for (final x in kBelts) Choice(x, selected: b == x, onTap: () => set(() => b = x)),
                          ]),
                          const SizedBox(height: Gap.s12),
                          Row(children: [
                            Expanded(child: Text('Stripes', style: SandType.body.copyWith(color: c.text))),
                            NumStepper(value: st.toDouble(), onChanged: (v) => set(() => st = v.round().clamp(0, 4))),
                          ]),
                          const SizedBox(height: Gap.s12),
                          PrimaryButton('Save, dated today', onPressed: () => Navigator.of(sheet).pop(true)),
                        ],
                      ),
                    ),
                  );
                  if (ok == true) await _promote(b, st);
                },
              ),
            ]),
            for (final p in _promotions.reversed)
              Text('${p['day']}: ${p['belt']}${(p['stripes'] as int) == 0 ? '' : ', ${p['stripes']} stripes'}',
                  style: SandType.footnote.copyWith(color: c.textSecondary)),
            if (rounds.isNotEmpty) ...[
              const SandSectionTitle('Submissions', top: Gap.s24),
              KeyValueTable([
                ('Rounds logged', '${rounds.length}'),
                for (final e in (subsFor.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(6)) ('For: ${e.key}', '${e.value}'),
                for (final e in (subsAgainst.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(6)) ('Against: ${e.key}', '${e.value}'),
              ]),
            ],
            const SandSectionTitle('Technique journal', top: Gap.s24),
            if (journal.isEmpty)
              Text('Techniques you log in a class show here, searchable.',
                  style: SandType.footnote.copyWith(color: c.textTertiary))
            else
              SandField(
              controller: _q,
              hint: 'Search ${journal.length} techniques',
              icon: SandIcons.search,
              capitalise: false,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.s8),
            for (final (t, d) in found.take(40))
              LinkRow(
                icon: SandIcons.techniques,
                title: t['name'] as String,
                note: ['${d.day}/${d.month}', t['tag'], t['notes']].whereType<String>().where((x) => x.isNotEmpty).join(', '),
                color: c.sand,
              ),
      ],
    );
  }
}
