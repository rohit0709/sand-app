import 'package:flutter/material.dart';

import '../today/today_model.dart';
import 'analytics.dart' show ReadingHero;
import 'sand_icons.dart';
import 'sand_motion_nav.dart';
import 'sand_orb_art.dart' show OrbLinePainter;
import 'sand_ui.dart' show SandPress, SkyPainter, ToneColors;
import 'signal.dart';

/// What pulling down on a Reading does: collect what the strap has recorded.
/// Set once at start-up (app.dart), so the design code needs no strap import.
Future<void> Function()? pullToSync;

/// Page scaffold: canvas background, large title, gutters, safe areas.
class SignalPage extends StatelessWidget {
  const SignalPage({
    super.key,
    this.title,
    this.eyebrow,
    this.leading,
    this.trailing,
    this.onRefresh,
    required this.children,
  });

  final String? title;

  /// Small line above the title, e.g. the date.
  final String? eyebrow;
  final Widget? leading;
  final Widget? trailing;
  final List<Widget> children;

  /// Pull down to sync.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    // A Reading takes the sky in its hero's colour, like the tabs.
    final sky = children.whereType<ReadingHero>().firstOrNull?.color;
    return Scaffold(
      backgroundColor: c.canvas,
      body: Stack(
        children: [
          if (sky != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.paddingOf(context).top + 400,
              child: IgnorePointer(child: CustomPaint(painter: SkyPainter(c.skyFor(sky), c.canvas, c.brightness))),
            ),
          SafeArea(
            bottom: false,
            child: CustomScrollView(
              physics: const SandPullPhysics(),
              slivers: [
                if (onRefresh != null) SandPull(onRefresh: onRefresh),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(Space.gutter, Space.sm, Space.gutter, 120),
                  sliver: SliverList.list(
              children: [
                if (leading != null || trailing != null)
                  SizedBox(
                    height: 40,
                    child: Row(
                      children: [
                        Expanded(
                          child: Align(alignment: Alignment.centerLeft, child: leading),
                        ),
                        ?trailing,
                      ],
                    ),
                  ),
                if (eyebrow != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.sm),
                    child: Text(eyebrow!, style: SignalType.label.copyWith(color: c.textSecondary)),
                  ),
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.xxs, bottom: Space.lg),
                    child: Text(title!, style: SignalType.headline.copyWith(color: c.text)),
                  ),
                ...children,
              ],
                  ),
                ),
              ],
            ),
          ),
          // A Reading has no line 2 to say a sync in: only the thin bar.
          if (onRefresh != null)
            Positioned(
              top: MediaQuery.paddingOf(context).top,
              left: Space.gutter,
              right: Space.gutter,
              child: const SandPullBar(),
            ),
        ],
      ),
    );
  }
}

/// Back button used at the top of detail screens.
class BackLink extends StatelessWidget {
  const BackLink([this.label, Key? key]) : super(key: key);

  /// Defaults to the label of the screen this one was opened from, set with
  /// [BackLabel]; "Today" when nobody set one.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Pressable(
      onTap: () => Navigator.of(context).maybePop(),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SandIcon(SandIcons.back, size: 18, color: c.textSecondary),
            const SizedBox(width: 2),
            Text(label ?? BackLabel.of(context), style: SignalType.label.copyWith(color: c.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Names the screen a pushed screen was opened from, so its [BackLink] reads
/// "Body" rather than "Today" when opened from the Body screen.
class BackLabel extends InheritedWidget {
  const BackLabel(this.label, {super.key, required super.child});
  final String label;

  static String of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<BackLabel>()?.label ?? 'Today';

  @override
  bool updateShouldNotify(BackLabel old) => label != old.label;
}

/// Tap target with the shared press. See [SandPress].
class Pressable extends StatelessWidget {
  const Pressable({super.key, required this.child, this.onTap, this.feel});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? feel;

  @override
  Widget build(BuildContext context) => SandPress(onTap: onTap, feel: feel, child: child);
}

/// Small grey section heading.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing, this.top = Space.xxl});
  final String text;
  final Widget? trailing;
  final double top;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Padding(
      padding: EdgeInsets.only(top: top == Space.xxl ? Space.xxxl : top, bottom: Space.md),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: SignalType.title.copyWith(color: c.text)),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// One row: coloured dot, name, value, quiet context, chevron.
class MetricRow extends StatelessWidget {
  const MetricRow({
    super.key,
    required this.color,
    required this.name,
    required this.value,
    this.context,
    this.contextColor,
    this.trailing,
    this.onTap,
    this.first = false,
  });

  final Color color;
  final String name;
  final String value;
  final String? context;
  final Color? contextColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool first;

  @override
  Widget build(BuildContext ctx) {
    final c = ctx.signal;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        // Value with its context stacked on the right, so rows stay one
        // height and never overflow; the sparkline drops out on narrow screens.
        child: LayoutBuilder(
          builder: (_, box) => Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SignalType.body.copyWith(color: c.text),
                ),
              ),
              if (trailing != null && box.maxWidth >= 320) ...[trailing!, const SizedBox(width: Space.lg)],
              // The value side never takes more than 55 % of the row, and wraps.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * 0.55),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      value,
                      textAlign: TextAlign.right,
                      style: SignalType.number.copyWith(color: c.text),
                    ),
                    if (context != null)
                      Text(
                        context!,
                        textAlign: TextAlign.right,
                        style: SignalType.smallNumber.copyWith(color: contextColor ?? c.textSecondary),
                      ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: Space.sm),
                SandIcon(SandIcons.forward, size: 16, color: c.textTertiary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A raised block for one distinct object (a session, a briefing).
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(Space.lg)});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Pressable(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(Radii.lg), boxShadow: c.cardShadows()),
        child: child,
      ),
    );
  }
}

/// Method, citation, confidence and version at the bottom of every detail.
class MethodFooter extends StatelessWidget {
  const MethodFooter(this.method, {super.key, this.compact = false});
  final MethodNote method;

  /// Without its own heading and top space (inside a disclosure).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final small = SignalType.caption.copyWith(color: c.textSecondary, height: 1.5);
    return Padding(
      padding: EdgeInsets.only(top: compact ? 0 : Space.xxl, bottom: compact ? Space.lg : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact) const SectionLabel('How it\'s calculated', top: 0),
          Text(method.summary, style: SignalType.label.copyWith(color: c.text, height: 1.5)),
          const SizedBox(height: Space.md),
          _kv('Based on', method.citation, small, c),
          _kv('Confidence', method.confidence, small, c),
          _kv('Method', method.version, small, c),
        ],
      ),
    );
  }

  Widget _kv(String k, String v, TextStyle s, SignalColors c) => Padding(
    padding: const EdgeInsets.only(top: Space.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
          child: Text(k, style: s.copyWith(color: c.textTertiary)),
        ),
        Expanded(child: Text(v, style: s)),
      ],
    ),
  );
}

/// Signed delta like "+6" or "−3", coloured only when meaningful.
String signed(double v, {int decimals = 0}) {
  final s = v.abs().toStringAsFixed(decimals);
  if (v.abs() < 0.5 * (decimals == 0 ? 1 : 0.1)) return '±0';
  return v > 0 ? '+$s' : '−$s';
}

String hoursMinutes(double minutes) {
  final whole = minutes.round();
  final h = whole ~/ 60;
  final m = whole % 60;
  return '$h:${m.toString().padLeft(2, '0')}';
}

String hoursMinutesLong(double minutes) {
  // Rounded once, so 7 h 59.6 m reads "8 h 00 m", never "7 h 60 m".
  final total = minutes.round();
  final h = total ~/ 60;
  final m = total % 60;
  return h == 0 ? '$m min' : '$h h ${m.toString().padLeft(2, '0')} m';
}

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "Saturday 17 October".
String longDate(DateTime d) => '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';

/// The SAND orb, the brand's only image: silver sand on graphite
/// (docs/design/brand.md). [line] draws it as a line drawing in [color]
/// (default `textTertiary`), for empty and learning states.
class SandOrb extends StatelessWidget {
  const SandOrb({super.key, this.size = 20, this.line = false, this.color});
  final double size;
  final bool line;
  final Color? color;

  @override
  Widget build(BuildContext context) => line
      ? CustomPaint(size: Size.square(size), painter: OrbLinePainter(color ?? context.signal.textTertiary))
      : Image.asset('assets/brand/sand-orb.png', width: size, height: size, excludeFromSemantics: true);
}

/// The full mark: orb, wordmark and tagline, set in type so it stays sharp
/// at any size and takes the theme's colours.
class SandMark extends StatelessWidget {
  const SandMark({super.key, this.orb = 44, this.size = 30});
  final double orb;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Semantics(
      label: 'SAND, sleep activity nutrition data',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SandOrb(size: orb),
          SizedBox(height: size * 0.5),
          // Trailing letter spacing would push the word off centre; pad it back.
          Padding(
            padding: EdgeInsets.only(left: size * 0.4),
            child: Text('SAND', style: SignalType.wordmark(size).copyWith(color: c.text)),
          ),
          SizedBox(height: size * 0.36),
          Padding(
            padding: EdgeInsets.only(left: size * 0.3 * 0.18),
            child: Text(
              'SLEEP, ACTIVITY, NUTRITION, DATA',
              style: SignalType.tagline(size * 0.3).copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Marks a number as measured from the strap, next to preview ones.
class MeasuredTag extends StatelessWidget {
  const MeasuredTag({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Text('Measured', style: SignalType.overline.copyWith(color: c.positive));
  }
}

/// Marks a number as an estimate (a model, not a direct measurement).
class EstimateTag extends StatelessWidget {
  const EstimateTag({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return Text('Estimate', style: SignalType.overline.copyWith(color: c.textSecondary));
  }
}

/// A two- or three-way switch, e.g. Separate / Together.
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.index,
    required this.onChanged,
    this.expand = false,
  });
  final List<String> options;
  final int index;
  final ValueChanged<int> onChanged;

  /// Fill the width, options sharing it equally.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    Widget option(int i, String o) => Pressable(
        feel: Feel.choose,
      onTap: () => onChanged(i),
      child: AnimatedContainer(
        duration: Motion.quick,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: i == index ? c.surfaceRaised : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          o,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: SignalType.label.copyWith(color: i == index ? c.text : c.textSecondary),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20), boxShadow: c.cardShadows()),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [for (final (i, o) in options.indexed) expand ? Expanded(child: option(i, o)) : option(i, o)],
      ),
    );
  }
}

/// 12,345 with thousands separators.
String thousands(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}
