import 'package:flutter/material.dart';

import '../design/components.dart' show BackLink;
import '../design/sand_motion.dart' show SandDigits;
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../data/clock.dart';
import '../data/database.dart';
import '../data/gaps.dart';
import '../data/today_data.dart' show TodayScope;
import '../data/tonight.dart' show usualWake;
import 'gap_words.dart';
import '../design/charts.dart' show hhmm;
import '../design/sand_icons.dart';
import '../devices/whoop4_link.dart';
import '../devices/battery_life.dart';
import 'strap_entry_native.dart' show motionCapture, strapCardInput;
import 'strap_lead.dart';

/// One link for the whole app, so leaving this screen keeps the strap
/// connected.
final strapLink = Whoop4Link();

/// The Strap page (data-gaps-and-notifications.md §3.7): the same lead card
/// as You, then grouped rows. Connected: live heart rate, battery, history,
/// gaps, signal, motion. Remembered: last known battery and gaps. Not paired:
/// the straps nearby.
class StrapScreen extends StatefulWidget {
  const StrapScreen({super.key});

  @override
  State<StrapScreen> createState() => _StrapScreenState();
}

class _StrapScreenState extends State<StrapScreen> {
  bool _showLog = false;

  @override
  void initState() {
    super.initState();
    if (strapLink.phase == LinkPhase.idle && strapLink.found.isEmpty && strapLink.savedId == null) {
      strapLink.scan();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return ListenableBuilder(
      listenable: strapLink,
      builder: (context, _) {
        final l = strapLink;
        final live = l.phase == LinkPhase.live;
        final waiting = l.phase == LinkPhase.waiting;
        final busy = l.phase != LinkPhase.idle && !live && !waiting;
        final remembered = waiting || (l.savedId != null && l.phase == LinkPhase.idle);
        final hr = l.hr ?? l.hrsHr;
        return SandPage(
          title: 'Strap',
          tone: Tone.today,
          quietSky: true,
          leading: const BackLink('You'),
          children: [
            strapLeadCard(context, strapCardInput()!),

            if (live) ...[
              const SizedBox(height: Gap.s16),
              SandCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Heart rate now', style: SandType.subhead.copyWith(color: c.textSecondary)),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              SandDigits(hr == null ? '–' : '$hr', style: SandType.display.copyWith(color: c.heart)),
                              const SizedBox(width: Gap.s8),
                              Text('bpm', style: SandType.subhead.copyWith(color: c.textSecondary)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (hr != null) _Pulse(bpm: hr, color: c.heart),
                  ],
                ),
              ),
              const SandSectionTitle('Battery', top: Gap.s32),
              _BatteryGroup(link: l),
              const SandSectionTitle('History', top: Gap.s32),
              _HistoryGroup(link: l),
              const _GapsGroup(),
              const SandSectionTitle('Signal', top: Gap.s32),
              SandGroup(children: [
                SandRow(
                  title: 'Beat to beat',
                  value: l.rr.isEmpty ? '–' : '${l.rr.reversed.take(3).join(', ')} ms',
                ),
                SandRow(title: 'On your wrist', value: l.wearing == null ? '–' : (l.wearing! ? 'Yes' : 'No')),
                SandRow(
                  title: 'Frames',
                  value: '${l.framesOk}',
                  valueNote: l.framesBad == 0 ? 'all clean' : '${l.framesBad} bad',
                  noteColor: l.framesBad == 0 ? null : c.warning,
                ),
              ]),
              const SandSectionTitle('Motion during activity', top: Gap.s32),
              const _CaptureGroup(),
              const SizedBox(height: Gap.s32),
              SandButton('Disconnect', color: c.text, kind: SandButtonKind.tinted, height: 44, onTap: l.disconnect),
              const SizedBox(height: Gap.s8),
              SandButton('Forget this strap', color: c.warning, kind: SandButtonKind.text, height: 44, onTap: l.forget),
            ] else if (remembered) ...[
              const SizedBox(height: Gap.s12),
              Text(
                waiting
                    ? 'Remembered. It connects by itself whenever it is near your phone, even if you never open this page.'
                    : 'Remembered, but connecting by itself is paused.',
                style: SandType.footnote.copyWith(color: c.textSecondary),
              ),
              if (l.batteryPct != null) ...[
                const SandSectionTitle('Last known battery', top: Gap.s32),
                _BatteryGroup(link: l),
              ],
              const _GapsGroup(),
              const SizedBox(height: Gap.s32),
              if (!waiting) ...[
                SandButton('Connect now', color: c.sand, height: 44, feel: Feel.commit, onTap: () => l.resume()),
                const SizedBox(height: Gap.s8),
              ],
              SandButton('Forget this strap', color: c.warning, kind: SandButtonKind.text, height: 44, onTap: l.forget),
            ] else ...[
              if (l.stalePairing) ...[
                const SizedBox(height: Gap.s16),
                SandCard(
                  rim: c.warning,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('The strap is not accepting this iPhone yet', style: SandType.headline.copyWith(color: c.text)),
                      const SizedBox(height: Gap.s8),
                      Text(
                        'A strap only pairs with a new phone while it is in pairing mode.\n\n'
                        '1. Put the strap in pairing mode.\n'
                        '2. Come back here, tap the strap, and accept the Bluetooth Pairing Request.\n\n'
                        'Still refused? This iPhone may hold an old pairing: open Settings → Bluetooth, '
                        'tap ⓘ next to your WHOOP, tap Forget This Device, then repeat both steps. '
                        'Close the WHOOP app too, since it may still hold the strap.',
                        style: SandType.subhead.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
              SandSectionTitle(
                'Nearby straps',
                top: Gap.s32,
                link: l.scanning ? null : 'Scan again',
                onLink: l.scanning ? null : l.scan,
              ),
              SandGroup(children: [
                if (l.found.isEmpty)
                  SandRow(
                    title: l.scanning ? 'Looking for a WHOOP strap' : 'No WHOOP strap found yet',
                    subtitle: 'Keep it close and awake: tap it twice.',
                  ),
                for (final s in l.found.values)
                  SandRow(
                    leading: SandIconDot(SandIcons.strap, color: c.sand),
                    title: s.name,
                    subtitle: _signalWords(s.rssi),
                    value: busy ? '…' : 'Connect',
                    onTap: busy ? null : () => l.connect(s.device),
                  ),
              ]),
              const SizedBox(height: Gap.s12),
              Text(
                'A strap talks to one app at a time, so close the WHOOP app if it is open.',
                style: SandType.footnote.copyWith(color: c.textTertiary),
              ),
            ],

            SandSectionTitle(
              'Technical log',
              top: Gap.s48,
              link: _showLog ? 'Hide' : 'Show',
              onLink: () => setState(() => _showLog = !_showLog),
            ),
            if (_showLog)
              SandCard(
                child: Text(
                  l.log.reversed.take(40).join('\n'),
                  style: SandType.footnote.copyWith(color: c.textSecondary, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
          ],
        );
      },
    );
  }

  static String _signalWords(int rssi) => rssi >= -60 ? 'Close by' : (rssi >= -80 ? 'Nearby' : 'Far, bring it closer');
}

/// A small dot that beats at the live heart rate.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.bpm, required this.color});
  final int bpm;
  final Color color;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: _period);
  bool _running = false;

  /// The beat plays at the heart rate; under Reduce Motion the dot stands still at rest.
  void _sync() {
    final go = !Motion.still(context);
    if (go == _running) return;
    _running = go;
    if (go) {
      _a.repeat();
    } else {
      _a
        ..stop()
        ..value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  Duration get _period => Duration(milliseconds: (60000 / widget.bpm.clamp(30, 220)).round());

  @override
  void didUpdateWidget(_Pulse old) {
    super.didUpdateWidget(old);
    if (old.bpm != widget.bpm) {
      _a.duration = _period;
      if (_running) _a.repeat();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (context, _) {
      final t = Curves.easeOut.transform(1 - _a.value);
      return Container(
        width: 14 + 6 * t,
        height: 14 + 6 * t,
        margin: const EdgeInsets.only(bottom: 10, right: 4),
        decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withValues(alpha: 0.35 + 0.65 * t)),
      );
    },
  );
}



/// The battery beyond the lead card's ring and time left: the pack, when it
/// goes flat (ember when that is before the usual wake), the voltage.
class _BatteryGroup extends StatelessWidget {
  const _BatteryGroup({required this.link});
  final Whoop4Link link;

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final pct = link.batteryPct;
    final packOn = link.packAttached ?? (link.charging ?? false);
    final charging = packOn && (link.charging ?? false);
    final low = pct != null && pct < 15 && !charging;
    final pack = pct == null
        ? 'Waiting for the strap'
        : charging
            ? 'Charging'
            : packOn
                ? (pct >= 95 ? 'Full, pack on' : 'On, not charging')
                : (low ? 'Off, put it on' : 'Off');
    final left = link.batteryHoursLeft;
    final flat = _flatBy(context, left, charging);
    return SandGroup(children: [
      SandRow(title: 'Battery pack', value: pack, valueColor: low ? c.warning : null),
      if (!charging && pct != null && left == null)
        const SandRow(title: 'Time left', value: 'Learning', valueNote: 'needs 2 h off the charger'),
      if (!charging && left != null)
        SandRow(title: 'Time left', value: 'About ${batteryLeftText(left)}', valueNote: 'at the recent rate'),
      if (flat != null)
        SandRow(
          title: 'Flat by about',
          value: hhmm(flat.$1),
          valueColor: flat.$2 ? c.warning : null,
          valueNote: flat.$2 ? 'before you usually wake' : null,
          noteColor: c.warning,
        ),
      if (link.batteryMv != null) SandRow(title: 'Voltage', value: '${(link.batteryMv! / 1000).toStringAsFixed(2)} V'),
    ]);
  }

  /// When the battery runs out, and whether that is before the usual wake.
  static (DateTime, bool)? _flatBy(BuildContext context, double? left, bool charging) {
    if (left == null || charging) return null;
    final now = appNow();
    final empty = now.add(Duration(minutes: (left * 60).round()));
    final pic = context.dependOnInheritedWidgetOfExactType<TodayScope>()?.notifier?.picture;
    final wake = pic == null ? null : usualWake(pic.recent);
    var wakeAt = DateTime(now.year, now.month, now.day, wake?.hour ?? 7, wake?.minute ?? 0);
    if (!wakeAt.isAfter(now)) wakeAt = wakeAt.add(const Duration(days: 1));
    return (empty, empty.isBefore(wakeAt));
  }
}

/// Spec 44: whether SAND records the strap's 100 Hz motion during
/// activities, and what it is doing now.
class _CaptureGroup extends StatelessWidget {
  const _CaptureGroup();

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final m = motionCapture;
    if (m == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: m,
      builder: (context, _) {
        final since = m.since;
        return SandGroup(children: [
          SandRow(
            title: 'Record wrist motion',
            subtitle: 'While your heart rate says you are active, so SAND learns what each activity looks like. '
                'About 0.3 % battery an hour.',
            trailing: Padding(
              padding: const EdgeInsets.only(left: Gap.s12),
              child: Switch.adaptive(value: m.enabled, activeTrackColor: c.sand, onChanged: m.setEnabled),
            ),
          ),
          if (m.enabled)
            SandRow(
              title: 'Now',
              value: m.capturing ? 'Recording' : 'Waiting for activity',
              valueColor: m.capturing ? c.strain : null,
              valueNote: since == null ? null : '${appNow().difference(since).inMinutes} min, ${m.seconds} s saved',
            ),
          if (m.lastSummary != null) SandRow(title: 'Last', value: m.lastSummary!),
        ]);
      },
    );
  }
}

/// What has been downloaded from the strap and stored on this phone.
class _HistoryGroup extends StatelessWidget {
  const _HistoryGroup({required this.link});
  final Whoop4Link link;

  String _span(int seconds) {
    final h = seconds / 3600;
    return h < 48 ? '${h.toStringAsFixed(1)} h' : '${(h / 24).toStringAsFixed(1)} days';
  }

  String _ago(DateTime t) {
    final m = appNow().difference(t).inMinutes;
    return m < 1 ? 'just now' : (m < 60 ? '$m min ago' : '${m ~/ 60} h ago');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final db = AppScope.dbOf(context);
    return StreamBuilder(
      stream: db.watchStrapCoverage(),
      builder: (context, snap) {
        final cov = snap.data;
        final status = link.syncing
            ? 'Downloading… ${link.syncedRecords} s'
            : (link.syncError ?? (link.lastSyncAt == null ? 'Not yet' : 'Up to date'));
        return SandGroup(children: [
          SandRow(
            title: 'Download',
            value: status,
            valueColor: link.syncError != null ? c.warning : null,
            valueNote: link.syncing || link.syncError != null || link.lastSyncAt == null ? null : _ago(link.lastSyncAt!),
          ),
          SandRow(
            title: 'On this phone',
            value: cov == null || cov.count == 0 ? 'Nothing yet' : _span(cov.count),
            valueNote: cov?.first == null
                ? null
                : 'since ${_GapsGroupState._date(DateTime.fromMillisecondsSinceEpoch(cov!.first! * 1000))}',
          ),
          if (!link.syncing) SandRow(title: 'Download now', titleColor: c.sand, onTap: link.requestHistory),
        ]);
      },
    );
  }
}

/// §3.7 "Gaps": the last 14 days, one row per gap.
class _GapsGroup extends StatefulWidget {
  const _GapsGroup();

  @override
  State<_GapsGroup> createState() => _GapsGroupState();
}

class _GapsGroupState extends State<_GapsGroup> {
  List<StrapGap>? _gaps;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final now = appNow();
    AppScope.dbOf(context).gapsBetween(now.subtract(const Duration(days: 14)), now).then((g) {
      if (mounted) setState(() => _gaps = g);
    });
  }

  static const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static String _date(DateTime t) => '${_wd[t.weekday - 1]} ${t.day} ${_mon[t.month - 1]}';
  static String _day(DateTime t) => '${_date(t)} ${hhmm(t)}';

  @override
  Widget build(BuildContext context) {
    final gaps = [for (final g in _gaps ?? const <StrapGap>[]) if (g.cause != GapCause.notSynced) g].reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SandSectionTitle('Gaps', top: Gap.s32),
        SandGroup(children: [
          if (_gaps != null && gaps.isEmpty) const SandRow(title: 'No gaps in the last 14 days'),
          for (final g in gaps)
            SandRow(
              title: _span(g),
              subtitle: gapLabel(g) == 'off wrist' ? 'Off your wrist' : _capital(gapLabel(g)),
              value: spanLength(g.end.difference(g.start)),
            ),
        ]),
      ],
    );
  }

  static String _capital(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  static String _span(StrapGap g) {
    final sameDay = g.start.year == g.end.year && g.start.month == g.end.month && g.start.day == g.end.day;
    final to = sameDay || g.end.difference(g.start) < const Duration(hours: 24) ? hhmm(g.end) : _day(g.end);
    return '${_day(g.start)} → $to';
  }
}
