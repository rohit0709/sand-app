// Moving between days (docs/design/dashboard-cards.md, "Days"): a week strip
// under a tab's title, swipe for other weeks, tap a day; the month name
// opens a calendar sheet. Days with data carry a dot; days without can't be
// picked, unless they carry a mark (DayMark): a not-measured day is a real
// page (docs/design/data-gaps-and-notifications.md §3.9). Replaces the
// arrows-and-date stepper and Material's date picker.

import 'package:flutter/material.dart';

import 'sand_gaps.dart';
import 'sand_icons.dart';
import 'sand_motion_nav.dart' show showSandSheetRoute;
import 'sand_ui.dart';
import 'signal.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

DateTime _date(DateTime d) => DateTime(d.year, d.month, d.day);

/// Calendar days from [a] to [b] (DST-safe).
int _daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// [marks] by plain date, without any after [today] (the future has no mark).
Map<DateTime, DayMarkKind> _datedMarks(Map<DateTime, DayMarkKind> marks, DateTime today) => {
      for (final e in marks.entries)
        if (!_date(e.key).isAfter(_date(today))) _date(e.key): e.value,
    };

/// The oldest date in [days] or [marks], or null when there are none.
DateTime? _oldest(List<DateTime> days, Map<DateTime, DayMarkKind> marks) {
  DateTime? out = days.isEmpty ? null : _date(days.first);
  for (final d in marks.keys) {
    if (out == null || d.isBefore(out)) out = d;
  }
  return out;
}

/// A day's dot. 4 pt as it always was until marks come in; then 5, so the
/// half-filled dot and the ring can be told apart. Its slot stays 4 pt high,
/// so the row doesn't move.
class _DayDot extends StatelessWidget {
  const _DayDot({required this.kind, required this.color, required this.marked});
  final DayMarkKind kind;
  final Color color;
  final bool marked;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 4,
        child: OverflowBox(maxWidth: 5, maxHeight: 5, child: DayMark(kind: kind, color: color, size: marked ? 5 : 4)),
      );
}

/// The week strip. [days] are the dates that have something to show, oldest
/// first; [today] is the newest date the strip reaches (usually today).
/// [marks] says how much of a day was measured (§3.9). A day with a mark can
/// be picked even when it isn't in [days], and the mark wins over [days]:
/// give a not-measured day [DayMarkKind.none] to open its page.
class DaySwitcher extends StatefulWidget {
  const DaySwitcher({
    super.key,
    required this.selected,
    required this.days,
    required this.today,
    required this.onSelect,
    this.tone = Tone.today,
    this.calendarTitle = 'Pick a day',
    this.inCard = false,
    this.marks = const {},
  });

  final DateTime selected;
  final List<DateTime> days;
  final DateTime today;
  final ValueChanged<DateTime> onSelect;
  final Tone tone;
  final Map<DateTime, DayMarkKind> marks;

  /// The calendar sheet's title ("Pick a night" on Sleep).
  final String calendarTitle;

  /// Drawn on a card with a calendar link under the days, for a
  /// [PeriodHeader]'s drop-down; the month row is left out.
  final bool inCard;

  @override
  State<DaySwitcher> createState() => _DaySwitcherState();
}

class _DaySwitcherState extends State<DaySwitcher> {
  late PageController _pages;
  late Set<DateTime> _have;
  late Map<DateTime, DayMarkKind> _marks;

  void _load() {
    _have = {for (final d in widget.days) _date(d)};
    _marks = _datedMarks(widget.marks, widget.today);
  }

  // Pages are seven days each, counted back from today: page 0 ends today,
  // so today always sits at the right and nothing after it is shown.
  DateTime get _today => _date(widget.today);
  int get _weeks {
    final first = _oldest(widget.days, _marks);
    return (first == null ? 0 : _daysBetween(first, _today) ~/ 7) + 1;
  }

  int _pageOf(DateTime d) => (_daysBetween(_date(d), _today) ~/ 7).clamp(0, _weeks - 1);
  DateTime _startOf(int page) => _today.subtract(Duration(days: page * 7 + 6));

  /// The page on screen, which can differ from the selected day's while
  /// swiping; the month label follows it.
  late int _page;

  @override
  void initState() {
    super.initState();
    _load();
    _page = _pageOf(widget.selected);
    _pages = PageController(initialPage: _page);
  }

  @override
  void didUpdateWidget(DaySwitcher old) {
    super.didUpdateWidget(old);
    _load();
    final want = _pageOf(widget.selected);
    if (_date(old.selected) != _date(widget.selected) && want != _page && _pages.hasClients) {
      _pages.animateToPage(want, duration: Motion.base, curve: Motion.move);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _pick(DateTime d) {
    if (!(_have.contains(d) || _marks.containsKey(d)) || d == _date(widget.selected)) return;
    Feel.choose();
    widget.onSelect(d);
    if (widget.inCard) PeriodHeader.closeOf(context);
  }

  Future<void> _calendar() async {
    final d = await showDayCalendar(
      context,
      selected: widget.selected,
      days: widget.days,
      today: widget.today,
      tone: widget.tone,
      title: widget.calendarTitle,
      marks: widget.marks,
    );
    if (d != null) _pick(d);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final hue = c.tone(widget.tone);
    // Name the month most of the seven days are in.
    final mid = _startOf(_page).add(const Duration(days: 3));
    final onToday = _date(widget.selected) == _date(widget.today) ||
        (widget.days.isNotEmpty && _date(widget.selected) == _date(widget.days.last));
    final monthName =
        mid.year == widget.today.year ? _months[mid.month - 1] : '${_months[mid.month - 1]} ${mid.year}';
    // The circles are fixed-size, so the strip's text grows only a little.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15);
    final days = SizedBox(
      height: 64,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: PageView.builder(
        controller: _pages,
        reverse: true,
        itemCount: _weeks,
        onPageChanged: (p) => setState(() => _page = p),
        itemBuilder: (context, p) {
          final start = _startOf(p);
          final at = _daysBetween(start, _date(widget.selected));
          return Stack(children: [
            // The selected day's circle slides between days; the
            // cells draw only today's ring and the numbers.
            _SlidingMark(index: at >= 0 && at < 7 ? at : null, color: hue.withValues(alpha: 0.18)),
            Row(children: [
              for (var i = 0; i < 7; i++)
                Expanded(child: _dayCell(context, _date(start.add(Duration(days: i))), hue)),
            ]),
          ]);
        },
        ),
      ),
    );
    if (widget.inCard) {
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(24), boxShadow: c.cardShadows()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            days,
            const SizedBox(height: Gap.s8),
            Container(height: 0.5, color: c.hairline),
            const SizedBox(height: Gap.s8),
            Row(
              children: [
                Expanded(
                  child: Text('Swipe for earlier weeks', style: SandType.footnote.copyWith(color: c.textSecondary)),
                ),
                SandPress(
                  onTap: _calendar,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: Gap.s4),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      SandIcon(SandIcons.days, size: 16, color: hue),
                      const SizedBox(width: Gap.s4),
                      Text(monthName, style: SandType.footnote.copyWith(color: hue, fontWeight: FontWeight.w500)),
                    ]),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: Gap.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SandPress(
                onTap: _calendar,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gap.s4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      monthName,
                      style: SandType.subhead.copyWith(color: c.textSecondary),
                    ),
                    const SizedBox(width: Gap.s4),
                    SandIcon(SandIcons.day, size: 15, color: c.textTertiary),
                  ]),
                ),
              ),
              const Spacer(),
              AnimatedOpacity(
                duration: Motion.quick,
                opacity: onToday ? 0 : 1,
                child: IgnorePointer(
                  ignoring: onToday,
                  child: SandPress(
                    onTap: () => widget.onSelect(widget.days.isEmpty ? _date(widget.today) : _date(widget.days.last)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: Gap.s12, vertical: Gap.s4),
                      decoration: BoxDecoration(color: hue.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
                      child: Text('Latest', style: SandType.footnote.copyWith(color: hue, fontWeight: FontWeight.w500)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.s8),
          days,
        ],
      ),
    );
  }

  Widget _dayCell(BuildContext context, DateTime d, Color hue) {
    final c = context.signal;
    final sel = d == _date(widget.selected);
    final mark = _marks[d];
    final open = mark != null || _have.contains(d);
    final kind = mark ?? (open ? DayMarkKind.full : DayMarkKind.none);
    final future = d.isAfter(_date(widget.today));
    final isToday = d == _date(widget.today);
    final ink = sel
        ? hue
        : kind != DayMarkKind.none
            ? c.text
            : c.textTertiary.withValues(alpha: open ? 1 : (future ? 0.35 : 0.7));
    return Semantics(
      button: open,
      selected: sel,
      label: '${d.day} ${_months[d.month - 1]}${_saying(mark, open)}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open ? () => _pick(d) : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_letters[d.weekday - 1],
                style: SandType.footnote.copyWith(color: sel ? hue : c.textTertiary, fontSize: 11, height: 13 / 11)),
            const SizedBox(height: Gap.s4),
            AnimatedContainer(
              duration: Motion.quick,
              curve: Motion.settle,
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: isToday && !sel ? Border.all(color: c.hairlineStrong) : null,
              ),
              child: Text('${d.day}',
                  style: SandType.subhead.copyWith(color: ink, fontWeight: sel ? FontWeight.w500 : FontWeight.w400)),
            ),
            const SizedBox(height: 3),
            _DayDot(
              kind: sel ? DayMarkKind.none : kind,
              color: hue.withValues(alpha: 0.6),
              marked: _marks.isNotEmpty,
            ),
          ],
        ),
      ),
    );
  }
}

/// What a screen reader adds after a day's date.
String _saying(DayMarkKind? mark, bool open) => switch (mark) {
      DayMarkKind.full => '',
      DayMarkKind.half => ', partly measured',
      DayMarkKind.empty => ', not downloaded yet',
      DayMarkKind.none => ', not measured',
      null => open ? '' : ', nothing recorded',
    };

/// The filled circle behind the selected day, laid out like a day cell so
/// it sits exactly behind the number. Slides when the day changes within a
/// week; fades when it moves to another week.
class _SlidingMark extends StatelessWidget {
  const _SlidingMark({required this.index, required this.color});
  final int? index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final still = Motion.still(context);
    final i = index ?? 3;
    return Positioned.fill(
      child: AnimatedAlign(
        duration: still ? Duration.zero : Motion.base,
        curve: Motion.settle,
        alignment: Alignment(-1 + 2 * i / 6, 0),
        child: FractionallySizedBox(
          widthFactor: 1 / 7,
          child: AnimatedOpacity(
            duration: still ? Duration.zero : Motion.quick,
            opacity: index == null ? 0 : 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Same heights as a day cell: letter, gap, circle, gap, dot.
                Text(' ', style: SandType.footnote.copyWith(fontSize: 11, height: 13 / 11)),
                const SizedBox(height: Gap.s4),
                Container(width: 36, height: 36, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
                const SizedBox(height: 3 + 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A calendar in a sheet: the months that have data, newest at the bottom,
/// opened at the selected month. Returns the picked date, or null. [marks]
/// as on [DaySwitcher].
Future<DateTime?> showDayCalendar(
  BuildContext context, {
  required DateTime selected,
  required List<DateTime> days,
  required DateTime today,
  Tone tone = Tone.today,
  String title = 'Pick a day',
  Map<DateTime, DayMarkKind> marks = const {},
}) {
  return showSandSheetRoute<DateTime>(
    context,
    (sheet) => SizedBox(
      height: MediaQuery.sizeOf(sheet).height * 0.72,
      child: _Calendar(selected: _date(selected), days: days, today: _date(today), tone: tone, title: title, marks: marks),
    ),
    padded: false,
  );
}

class _Calendar extends StatefulWidget {
  const _Calendar({
    required this.selected,
    required this.days,
    required this.today,
    required this.tone,
    required this.title,
    required this.marks,
  });
  final DateTime selected;
  final List<DateTime> days;
  final DateTime today;
  final Tone tone;
  final String title;
  final Map<DateTime, DayMarkKind> marks;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  late final Set<DateTime> _have = {for (final d in widget.days) _date(d)};
  late final Map<DateTime, DayMarkKind> _marks = _datedMarks(widget.marks, widget.today);

  /// First of each month from the first day with data to today's month.
  late final List<DateTime> _monthsShown = () {
    final first = _oldest(widget.days, _marks) ?? widget.today;
    final out = <DateTime>[];
    for (var m = DateTime(first.year, first.month); !m.isAfter(widget.today); m = DateTime(m.year, m.month + 1)) {
      out.add(m);
    }
    return out;
  }();

  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _selectedKey.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final hue = c.tone(widget.tone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Gap.s8),
        Center(
          child: Container(
            width: 36,
            height: 5,
            decoration: BoxDecoration(color: c.hairlineStrong, borderRadius: BorderRadius.circular(3)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.margin, Gap.s16, Gap.margin, Gap.s12),
          child: Text(widget.title, style: SandType.headline.copyWith(color: c.text)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.margin),
          child: Row(children: [
            for (final l in _letters)
              Expanded(child: Center(child: Text(l, style: SandType.footnote.copyWith(color: c.textTertiary)))),
          ]),
        ),
        const SizedBox(height: Gap.s8),
        Container(height: 0.5, color: c.hairline),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Gap.margin, Gap.s8, Gap.margin, Gap.s48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final m in _monthsShown) _month(context, m, hue)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _month(BuildContext context, DateTime m, Color hue) {
    final c = context.signal;
    final lead = m.weekday - 1;
    final count = DateTime(m.year, m.month + 1, 0).day;
    final cells = [for (var i = 0; i < lead; i++) null, for (var d = 1; d <= count; d++) DateTime(m.year, m.month, d)];
    final rows = <List<DateTime?>>[];
    for (var i = 0; i < cells.length; i += 7) {
      final r = cells.sublist(i, (i + 7).clamp(0, cells.length));
      rows.add([...r, for (var k = r.length; k < 7; k++) null]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: Gap.s24, bottom: Gap.s8, left: Gap.s8),
          child: Text(
            m.year == widget.today.year ? _months[m.month - 1] : '${_months[m.month - 1]} ${m.year}',
            style: SandType.subhead.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ),
        for (final r in rows)
          SizedBox(
            height: 48,
            child: Row(children: [
              for (final d in r) Expanded(child: d == null ? const SizedBox.shrink() : _cell(context, d, hue)),
            ]),
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, DateTime d, Color hue) {
    final c = context.signal;
    final sel = d == widget.selected;
    final mark = _marks[d];
    final open = mark != null || _have.contains(d);
    final kind = mark ?? (open ? DayMarkKind.full : DayMarkKind.none);
    final isToday = d == widget.today;
    final ink = kind != DayMarkKind.none ? c.text : c.textTertiary.withValues(alpha: open ? 1 : 0.55);
    return Semantics(
      button: open,
      selected: sel,
      label: '${d.day} ${_months[d.month - 1]}${_saying(mark, open)}',
      excludeSemantics: true,
      child: GestureDetector(
        key: sel ? _selectedKey : null,
        behavior: HitTestBehavior.opaque,
        onTap: open
            ? () {
                Feel.choose();
                Navigator.of(context).pop(d);
              }
            : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: sel ? hue : Colors.transparent,
                border: isToday && !sel ? Border.all(color: c.hairlineStrong) : null,
              ),
              child: Text(
                '${d.day}',
                style: SandType.subhead.copyWith(
                  color: sel ? c.canvas : ink,
                  fontWeight: sel ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(height: 2),
            _DayDot(
              kind: sel ? DayMarkKind.none : kind,
              color: hue.withValues(alpha: 0.6),
              marked: _marks.isNotEmpty,
            ),
          ],
        ),
      ),
    );
  }
}
