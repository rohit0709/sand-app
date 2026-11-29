import 'dart:convert';

/// The last time this phone heard from the strap, and the strap's state then
/// (docs/design/data-gaps-and-notifications.md §1, "contact"). "Last heard",
/// not "last download ended": that is `Whoop4Link.lastSyncAt`.
class StrapContact {
  const StrapContact({required this.at, this.pct, this.charging, this.worn});

  final DateTime at;

  /// Battery, 0–100 %, when known then.
  final double? pct;
  final bool? charging;
  final bool? worn;

  String toJson() => jsonEncode({
        'at': at.millisecondsSinceEpoch,
        if (pct != null) 'pct': pct,
        if (charging != null) 'charging': charging,
        if (worn != null) 'worn': worn,
      });

  static StrapContact? fromJson(String? s) {
    if (s == null) return null;
    try {
      final j = jsonDecode(s) as Map<String, dynamic>;
      return StrapContact(
        at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
        pct: (j['pct'] as num?)?.toDouble(),
        charging: j['charging'] as bool?,
        worn: j['worn'] as bool?,
      );
    } catch (_) {
      return null;
    }
  }

  /// Same state as [o], ignoring the time.
  bool sameState(StrapContact o) => pct == o.pct && charging == o.charging && worn == o.worn;

  @override
  String toString() => 'StrapContact($at, $pct %, charging $charging, worn $worn)';
}

/// A stretch when the phone heard nothing from the strap (from the last
/// contact before it to the first one after), kept until the download after
/// it has been worked into the gaps record (devices/strap_gaps.dart).
class AwaySpan {
  AwaySpan(this.from, this.to, {this.pctBefore, this.hoursLeftBefore, this.charging = false, this.clockWrong = false});

  final DateTime from;
  final DateTime to;

  /// Battery and the time-left estimate at the last contact before it.
  final double? pctBefore;
  final double? hoursLeftBefore;

  /// The strap came back charging, or with its clock wrong (both evidence
  /// that it ran flat, §2.2).
  bool charging;
  bool clockWrong;

  /// Whether what the strap said before and after points to a flat battery.
  bool get flatEvidence {
    if (charging || clockWrong) return true;
    if (pctBefore != null && pctBefore! <= 20) return true;
    final h = hoursLeftBefore;
    return h != null && from.add(Duration(minutes: (h * 60).round())).isBefore(to);
  }

  Map<String, Object?> toMap() => {
        'from': from.millisecondsSinceEpoch,
        'to': to.millisecondsSinceEpoch,
        if (pctBefore != null) 'pct': pctBefore,
        if (hoursLeftBefore != null) 'left': hoursLeftBefore,
        if (charging) 'charging': true,
        if (clockWrong) 'clock': true,
      };

  static AwaySpan fromMap(Map<String, dynamic> m) => AwaySpan(
        DateTime.fromMillisecondsSinceEpoch(m['from'] as int),
        DateTime.fromMillisecondsSinceEpoch(m['to'] as int),
        pctBefore: (m['pct'] as num?)?.toDouble(),
        hoursLeftBefore: (m['left'] as num?)?.toDouble(),
        charging: m['charging'] == true,
        clockWrong: m['clock'] == true,
      );

  static String listToJson(List<AwaySpan> l) => jsonEncode([for (final a in l) a.toMap()]);

  static List<AwaySpan> listFromJson(String? s) {
    if (s == null) return [];
    try {
      return [for (final m in jsonDecode(s) as List) fromMap(m as Map<String, dynamic>)];
    } catch (_) {
      return [];
    }
  }
}
