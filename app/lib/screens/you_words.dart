import '../data/gaps.dart';
import '../design/sand_gaps.dart' show gapTime;

// The Strap card's words, copied from docs/design/you-page.md §4. Pure:
// the page passes in what the link knows, tests check the words. They match
// the Strap page and Today's header line (data-gaps-and-notifications.md §3.7).

/// What the strap link knows, for the Strap card.
class StrapCardInput {
  const StrapCardInput({
    required this.model,
    this.paired = true,
    this.connected = false,
    this.searching = false,
    this.pct,
    this.charging = false,
    this.worn,
    this.syncing = false,
    this.hoursLeft,
    this.lastSyncAt,
    this.contact,
  });

  /// "WHOOP 4.0" or "WHOOP 5.0".
  final String model;
  final bool paired;
  final bool connected;

  /// Not connected but trying: connecting, or remembered and waiting.
  final bool searching;
  final double? pct;
  final bool charging;

  /// On the wrist now; null when unknown.
  final bool? worn;
  final bool syncing;
  final double? hoursLeft;
  final DateTime? lastSyncAt;
  final StrapContact? contact;
}

/// How the ring is coloured.
enum StrapTone { sand, warning, grey }

/// The rim asks for something: [sand] to pair, [ember] when the strap is
/// probably flat.
enum StrapRim { none, sand, ember }

class StrapCardWords {
  const StrapCardWords({
    required this.title,
    required this.line1,
    this.line2,
    this.fraction,
    this.tone = StrapTone.sand,
    this.dashed = false,
    this.sweep = false,
    this.bolt = false,
    this.progress = false,
    this.rim = StrapRim.none,
    this.action,
  });

  final String title;
  final String line1;
  final String? line2;

  /// The ring's fill, 0–1; null for the empty track.
  final double? fraction;
  final StrapTone tone;
  final bool dashed;
  final bool sweep;

  /// A bolt in the ring (charging).
  final bool bolt;

  /// An indeterminate bar under the lines (downloading, until Y5).
  final bool progress;
  final StrapRim rim;

  /// The button under the words.
  final String? action;
}

/// "2 d 6 h", "5 h", "less than 1 h".
String timeLeft(double hours) {
  if (hours < 1) return 'less than 1 h';
  final h = hours.round();
  if (h < 24) return '$h h';
  return '${h ~/ 24} d ${h % 24} h';
}

/// §4: the card for [i] at [now]. Where two states apply, the top row of the
/// table wins, except that a charging strap is never "off your wrist".
StrapCardWords strapCardWords(StrapCardInput i, {required DateTime now}) {
  if (!i.paired) {
    return const StrapCardWords(
      title: 'Strap',
      line1: 'No strap yet',
      line2: 'SAND reads a WHOOP 4.0 or 5.0 directly.',
      dashed: true,
      rim: StrapRim.sand,
      action: 'Pair your strap',
    );
  }
  final pct = i.pct;
  final fraction = pct == null ? null : pct / 100;
  final left = i.hoursLeft;

  if (i.connected) {
    final synced = i.lastSyncAt == null ? '' : ' · synced ${gapTime(i.lastSyncAt!, now: now)}';
    final leftLine = left == null ? null : 'About ${timeLeft(left)} left';
    if (i.charging) {
      return StrapCardWords(
        title: i.model,
        line1: pct == null ? 'Charging' : 'Charging · ${pct.round()} %',
        fraction: fraction,
        bolt: true,
      );
    }
    if (i.worn == false) {
      return StrapCardWords(title: i.model, line1: 'Off your wrist$synced', line2: leftLine, fraction: fraction);
    }
    if (i.syncing) {
      return StrapCardWords(title: i.model, line1: 'Downloading', fraction: fraction, progress: true);
    }
    if (pct != null && pct < 15) {
      return StrapCardWords(
        title: i.model,
        line1: '${pct.round()} %${left == null ? '' : ' · about ${timeLeft(left)} left'}',
        line2: 'Charge it before bed.',
        fraction: fraction,
        tone: StrapTone.warning,
      );
    }
    return StrapCardWords(
      title: i.model,
      line1: '${i.worn == true ? 'On your wrist' : 'Connected'}$synced',
      line2: leftLine,
      fraction: fraction,
    );
  }

  final c = i.contact;
  if (c != null) {
    final flat = probablyFlatAt(c, left);
    if (flat != null && now.isAfter(flat)) {
      final p = c.pct == null ? '' : ' at ${c.pct!.round()} %';
      return StrapCardWords(
        title: i.model,
        line1: 'Last seen$p · ${gapTime(c.at, now: now)}',
        line2: 'Probably flat. Put the battery pack on; it reconnects by itself.',
        fraction: 0,
        tone: StrapTone.grey,
        rim: StrapRim.ember,
      );
    }
  }
  final away = c != null && now.difference(c.at) >= kNotSeenAfter;
  if (i.searching && !away) {
    return StrapCardWords(
      title: i.model,
      line1: 'Looking for your strap',
      line2: 'Keep it close and awake: tap it twice.',
      sweep: true,
    );
  }
  return StrapCardWords(
    title: i.model,
    line1: c == null ? 'Not connected' : 'Last seen ${gapTime(c.at, now: now)}',
    line2: 'It keeps recording while it\'s on your wrist. Bring your phone near it.',
    fraction: c?.pct == null ? null : c!.pct! / 100,
    tone: StrapTone.grey,
  );
}
