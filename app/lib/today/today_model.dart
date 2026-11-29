import 'package:flutter/foundation.dart';


/// A value compared with the user's own normal range.
@immutable
class Baselined {
  const Baselined({
    required this.value,
    required this.normalLow,
    required this.normalHigh,
    required this.history,
  });

  final double value;
  final double normalLow;
  final double normalHigh;

  /// Last 30 days, oldest first. Null = no data that day.
  final List<double?> history;

  double get normalMid => (normalLow + normalHigh) / 2;
  double get deltaFromNormal => value - normalMid;
  bool get aboveNormal => value > normalHigh;
  bool get belowNormal => value < normalLow;
}

enum Effect { raises, lowers, neutral }

/// One input that moved a score, with its own reading.
@immutable
class Contributor {
  const Contributor({
    required this.name,
    required this.reading,
    required this.effect,
    required this.weight,
    required this.explanation,
  });

  final String name;

  /// What was measured, e.g. "61 ms".
  final String reading;
  final Effect effect;

  /// 0–1, how much it moved the score, for the bar length.
  final double weight;
  final String explanation;
}

@immutable
class MethodNote {
  const MethodNote({
    required this.summary,
    required this.citation,
    required this.confidence,
    required this.version,
  });

  final String summary;
  final String citation;
  final String confidence;
  final String version;
}


enum LedgerKind { added, spent, planned }

/// One entry in the Reserve ledger: something that added to or spent Reserve.
@immutable
class LedgerEntry {
  const LedgerEntry({
    required this.label,
    required this.detail,
    required this.start,
    required this.end,
    required this.amount,
    required this.kind,
  });

  final String label;
  final String detail;
  final DateTime start;
  final DateTime end;

  /// Signed change in Reserve points.
  final double amount;
  final LedgerKind kind;
}

/// A point on the Reserve day line.
@immutable
class ReservePoint {
  const ReservePoint(this.time, this.value);
  final DateTime time;
  final double value;
}

@immutable
class ReserveToday {
  const ReserveToday({
    required this.yesterdayEnd,
    required this.wake,
    required this.wakeValue,
    required this.nowValue,
    required this.bedtime,
    required this.bedtimeValue,
    required this.past,
    required this.forecast,
    required this.ledger,
    required this.method,
    this.tomorrow,
    this.extraSleepHours = 0,
    this.measured = false,
  });

  /// Reserve when you fell asleep last night.
  final double yesterdayEnd;
  final DateTime wake;

  /// Reserve on waking: the measured morning level.
  final double wakeValue;
  final double nowValue;
  final DateTime bedtime;

  /// Projected Reserve at bedtime if the plan is followed.
  final double bedtimeValue;
  final List<ReservePoint> past;
  final List<ReservePoint> forecast;
  final List<LedgerEntry> ledger;
  final MethodNote method;

  /// Tomorrow morning's level: expected, and the range half of past mornings
  /// landed in. Null in the preview.
  final ({double expected, double low, double high})? tomorrow;

  /// Extra sleep tonight (0–1 h) to be back to your usual tomorrow.
  final double extraSleepHours;

  /// True when built from the strap, not sample values.
  final bool measured;
}






