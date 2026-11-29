import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'components.dart';
import 'sand_icons.dart';
import 'signal.dart';

// Statistics and data tables: the "Statistics" and "Data" sections every
// Reading ends with (docs/design/analytics-language.md).

/// Descriptive statistics of a daily series, with the latest value placed in
/// it and a linear trend.
class SeriesStats {
  SeriesStats._(this.values, this.days);

  /// [values] oldest first; [days] the matching dates (for the trend slope).
  factory SeriesStats.of(List<double> values, [List<DateTime>? days]) => SeriesStats._(values, days);

  final List<double> values;
  final List<DateTime>? days;

  int get n => values.length;
  double get mean => values.reduce((a, b) => a + b) / n;
  double? get sd => n < 2 ? null : math.sqrt(values.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) / (n - 1));

  /// Coefficient of variation, %.
  double? get cv => sd == null || mean == 0 ? null : sd! / mean.abs() * 100;
  double get min => values.reduce(math.min);
  double get max => values.reduce(math.max);
  double get last => values.last;

  /// Linear-interpolated percentile (0–100) of the values.
  double percentile(double p) {
    final s = [...values]..sort();
    if (s.length == 1) return s.first;
    final r = p / 100 * (s.length - 1);
    final lo = r.floor(), hi = r.ceil();
    return s[lo] + (s[hi] - s[lo]) * (r - lo);
  }

  /// Latest value in SDs from the mean of the earlier values.
  double? get zLast {
    if (n < 4) return null;
    final e = SeriesStats.of(values.sublist(0, n - 1));
    final s = e.sd;
    return s == null || s == 0 ? null : (last - e.mean) / s;
  }

  /// Share of earlier values below the latest, %.
  double? get rankLast {
    if (n < 4) return null;
    final e = values.sublist(0, n - 1);
    return e.where((v) => v < last).length / e.length * 100;
  }

  /// Mean of the last [k] values.
  double meanLast(int k) {
    final t = values.sublist(math.max(0, n - k));
    return t.reduce((a, b) => a + b) / t.length;
  }

  /// Least-squares slope per 7 days and its 95 % confidence half-width
  /// (t ≈ 2 for the small samples here; null under 5 points).
  (double, double)? get weeklyTrend {
    if (n < 5) return null;
    final d = days;
    final x = <double>[
      for (var i = 0; i < n; i++) d == null ? i.toDouble() : d[i].difference(d.first).inHours / 24,
    ];
    final mx = x.reduce((a, b) => a + b) / n, my = mean;
    var sxx = 0.0, sxy = 0.0;
    for (var i = 0; i < n; i++) {
      sxx += (x[i] - mx) * (x[i] - mx);
      sxy += (x[i] - mx) * (values[i] - my);
    }
    if (sxx == 0) return null;
    final b = sxy / sxx;
    var sse = 0.0;
    for (var i = 0; i < n; i++) {
      final r = values[i] - (my + b * (x[i] - mx));
      sse += r * r;
    }
    final se = math.sqrt(sse / (n - 2) / sxx);
    return (b * 7, _t95(n - 2) * se * 7);
  }

  static double _t95(int df) => switch (df) {
        1 => 12.71,
        2 => 4.30,
        3 => 3.18,
        4 => 2.78,
        5 => 2.57,
        6 => 2.45,
        7 => 2.36,
        8 => 2.31,
        9 => 2.26,
        10 => 2.23,
        < 20 => 2.10,
        < 30 => 2.05,
        _ => 2.00,
      };
}

/// Statistics a Reading can show. Each metric picks only the ones that mean
/// something for it (docs/design/analytics-language.md).
enum StatKey { n, latest, mean, sd, cv, median, spread, minMax, mean7, latestVsMean, z, trend }

/// The chosen statistics of a series as a two-column key/value table.
class StatsTable extends StatelessWidget {
  const StatsTable(this.s, {super.key, required this.format, required this.show, this.unit = '', this.labels = const {}});
  final SeriesStats s;

  /// Which statistics, in this order.
  final List<StatKey> show;

  /// Overrides for a statistic's label (e.g. "CV of ln RMSSD, 7 days").
  final Map<StatKey, String> labels;

  /// Formats a value in the metric's units.
  final String Function(double) format;

  /// Unit for spreads that are in the metric's units (e.g. " ms").
  final String unit;

  @override
  Widget build(BuildContext context) {
    final trend = s.weeklyTrend;
    // No sign on values that show as zero at this precision.
    String sign(double v) => format(v.abs()) == format(0) ? '' : (v >= 0 ? '+' : '−');
    (String, String)? row(StatKey k) {
      String l(String d) => labels[k] ?? d;
      return switch (k) {
        StatKey.n => (l('Nights'), '${s.n}'),
        StatKey.latest => (l('Latest'), format(s.last)),
        StatKey.mean => (l('Mean'), format(s.mean)),
        StatKey.sd => s.sd == null ? null : (l('SD'), format(s.sd!)),
        StatKey.cv => s.cv == null ? null : (l('CV'), '${s.cv!.toStringAsFixed(1)} %'),
        StatKey.median => (l('Median'), format(s.percentile(50))),
        StatKey.spread => s.n < 5 ? null : (l('P10 – P90'), '${format(s.percentile(10))} – ${format(s.percentile(90))}'),
        StatKey.minMax => (l('Min – max'), '${format(s.min)} – ${format(s.max)}'),
        StatKey.mean7 => s.n < 7 ? null : (l('Mean, last 7'), format(s.meanLast(7))),
        StatKey.latestVsMean => s.n < 3 ? null : (l('Latest vs mean'), '${sign(s.last - s.mean)}${format((s.last - s.mean).abs())}'),
        StatKey.z => s.zLast == null ? null : (l('Latest, z'), '${sign(s.zLast!)}${s.zLast!.abs().toStringAsFixed(2)} SD'),
        StatKey.trend => trend == null || s.n < 10
            ? null
            : (l('Trend'), '${sign(trend.$1)}${format(trend.$1.abs())}/wk ± ${format(trend.$2)}'),
      };
    }

    final rows = [for (final k in show) ?row(k)];
    return KeyValueTable(rows);
  }
}

/// Label/value rows in two columns, values in tabular digits.
class KeyValueTable extends StatelessWidget {
  const KeyValueTable(this.rows, {super.key});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final half = (rows.length / 2).ceil();
    Widget col(List<(String, String)> r) => Expanded(
          child: Column(
            children: [
              for (final (i, (k, v)) in r.indexed)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  decoration: BoxDecoration(
                    color: i.isEven ? c.surface : null,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: Text(k, style: SignalType.caption.copyWith(color: c.textSecondary))),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        flex: 4,
                        child: Text(v, textAlign: TextAlign.right, style: SignalType.smallNumber.copyWith(color: c.text)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < 360
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [col(rows)])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [col(rows.sublist(0, half)), const SizedBox(width: Space.lg), col(rows.sublist(half))],
            ),
    );
  }
}

/// A data table: header row, tabular rows, hairlines; long tables show the
/// first [initialRows] with a toggle for the rest. Scrolls sideways when wide.
class DataTableView extends StatefulWidget {
  const DataTableView({
    super.key,
    required this.columns,
    required this.rows,
    this.initialRows = 8,
    this.highlight,
    this.onRowTap,
  });

  /// Tapping a row (index into [rows]) opens it, e.g. that day.
  final ValueChanged<int>? onRowTap;

  /// (title, right-aligned?) per column.
  final List<(String, bool)> columns;
  final List<List<String>> rows;
  final int initialRows;

  /// Row index to emphasise (e.g. the latest night).
  final int? highlight;

  @override
  State<DataTableView> createState() => _DataTableViewState();
}

class _DataTableViewState extends State<DataTableView> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final shown = _all || widget.rows.length <= widget.initialRows + 2
        ? widget.rows
        : widget.rows.sublist(0, widget.initialRows);
    Widget cell(String s, bool right, {bool head = false, bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
          child: Text(
            s,
            textAlign: right ? TextAlign.right : TextAlign.left,
            style: head
                ? SignalType.caption.copyWith(color: c.textTertiary)
                : SignalType.smallNumber.copyWith(color: strong ? c.text : c.textSecondary),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            // Estimated natural width per column (characters × 7.2 px + padding).
            final est = [
              for (var j = 0; j < widget.columns.length; j++)
                [widget.columns[j].$1, for (final r in shown) r[j]].map((v) => v.length).fold(0, math.max) * 7.2 + 14,
            ];
            final natural = est.fold(0.0, (a, b) => a + b);
            final fits = natural <= box.maxWidth;
            final table = Table(
              columnWidths: fits
                  ? {for (var j = 0; j < est.length; j++) j: FlexColumnWidth(est[j])}
                  : null,
              defaultColumnWidth: const IntrinsicColumnWidth(),
              children: [
                TableRow(children: [for (final (t, r) in widget.columns) cell(t, r, head: true)]),
                for (final (i, row) in shown.indexed)
                  TableRow(decoration: BoxDecoration(color: i.isEven ? c.surface : null), children: [
                    for (final (j, v) in row.indexed)
                      widget.onRowTap == null
                          ? cell(v, widget.columns[j].$2, strong: i == widget.highlight)
                          : GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => widget.onRowTap!(i),
                              child: cell(v, widget.columns[j].$2, strong: i == widget.highlight),
                            ),
                  ]),
              ],
            );
            return fits ? table : SingleChildScrollView(scrollDirection: Axis.horizontal, child: table);
          },
        ),
        if (widget.rows.length > widget.initialRows + 2)
          Pressable(
            onTap: () => setState(() => _all = !_all),
            child: Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_all ? 'Show fewer' : 'Show all ${widget.rows.length} rows',
                      style: SignalType.caption.copyWith(color: c.textSecondary)),
                  const SizedBox(width: 4),
                  SandIcon(_all ? SandIcons.collapse : SandIcons.expand, size: 13, color: c.textSecondary),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
