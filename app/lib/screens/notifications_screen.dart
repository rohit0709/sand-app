import 'package:flutter/material.dart';

import '../design/components.dart' show BackLink, SectionLabel, SignalPage;
import '../design/sand_ui.dart';
import '../design/signal.dart';
import '../devices/notifications.dart';
import '../devices/notify/notify_settings.dart';

/// You › Notifications: one switch for each notification SAND can send
/// (docs/design/data-gaps-and-notifications.md §4.4). A settings page, so
/// rows are right here. Turning one on asks for permission if SAND has not
/// asked yet.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.settings});

  /// For tests; loaded from SharedPreferences when null.
  final NotifySettings? settings;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

/// (id, title, the trigger in one line), grouped as the spec lists them.
const kNotificationGroups = <(String, List<(String, String, String)>)>[
  (
    'Strap',
    [
      ('N1', 'Charge before bed', 'When the battery will not last the night'),
      ('N2', 'Battery low', 'When the strap reaches 15 %'),
      ('N3', 'Probably flat', 'When the strap has probably run flat'),
      ('N4', 'Not seen', 'When the strap has not been heard for 6 h'),
      ('N6', 'Memory filling', 'When the strap holds more than it can keep'),
      ('N7', 'Off at bedtime', 'When the strap is off your wrist at bedtime'),
      ('N8', 'Download stalled', 'When a download from the strap gets stuck'),
      ('N12', 'Strap back', 'When the strap returns after 6 h or more'),
    ],
  ),
  (
    'Your day',
    [
      ('N9', 'Morning Reserve', 'Your Reserve, once the night is scored'),
      ('N10', 'Wind down', '30 min before your bedtime'),
      ('N11', 'Session reminders', '60 min before a planned session with a time'),
    ],
  ),
  (
    'Activity',
    [
      ('N15', 'Activity detected', 'When a detected activity ends and needs confirming'),
      ('N16', 'Session start prompt', 'When SAND sees you start a lift or BJJ'),
      ('N17', 'Today\'s room used', 'When today\'s Load reaches the room for today'),
      ('N14', 'Evening check', 'Activities still to confirm in the evening'),
    ],
  ),
];

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotifySettings? _settings;

  @override
  void initState() {
    super.initState();
    if (widget.settings != null) {
      _settings = widget.settings;
    } else {
      NotifySettings.load().then((s) {
        if (mounted) setState(() => _settings = s);
      });
    }
  }

  Future<void> _set(String id, bool on) async {
    final s = _settings!;
    await s.set(id, on);
    if (mounted) setState(() {});
    if (on) await SandNotifications.instance.requestPermission();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final s = _settings;
    return SignalPage(
      title: 'Notifications',
      leading: const BackLink('You'),
      children: [
        if (s != null)
          for (final (i, g) in kNotificationGroups.indexed) ...[
            SectionLabel(g.$1, top: i == 0 ? 0 : 32),
            SandGroup(
              children: [
                for (final (id, title, line) in g.$2)
                  SandRow(
                    title: title,
                    subtitle: line,
                    trailing: Switch.adaptive(
                      value: s.on(id),
                      activeTrackColor: c.sand,
                      onChanged: (v) => _set(id, v),
                    ),
                  ),
              ],
            ),
          ],
        const SectionLabel('Quiet hours'),
        Text('From your bedtime to your usual wake.', style: SandType.subhead.copyWith(color: c.textSecondary)),
        const SizedBox(height: Gap.s16),
        Text(
          '"SAND was closed" is always on while a strap is paired, because without it the strap stops syncing silently.',
          style: SandType.footnote.copyWith(color: c.textTertiary),
        ),
      ],
    );
  }
}
