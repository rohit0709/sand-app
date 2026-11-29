import 'package:metrics/metrics.dart';

import 'profile.dart';
import 'tank.dart';

/// What to eat today and what the day burns in all: burned so far plus resting
/// burn for the rest of the day, so the target rises as you move
/// (docs/metrics/60-nutrition-targets.md). Null without a body profile or
/// today's strap energy.
({double kcal, double proteinG, double dayBurn})? dayTargets(ProfileData p, TankToday? t, DateTime now) {
  final body = p.toBody(now);
  final energy = t?.day.energy;
  if (body == null || energy == null) return null;
  // The end of the calendar day the energy is for: the one you woke on.
  final woke = t?.wake ?? now;
  final midnight = DateTime(woke.year, woke.month, woke.day + 1);
  final bed = t?.reserve?.bedtime;
  final perSec = bmrKcalPerDay(body) / 86400;
  final awakeLeft = ((bed != null && bed.isBefore(midnight) ? bed : midnight).difference(now).inSeconds).clamp(0, 86400);
  final asleepLeft = (midnight.difference(now).inSeconds - awakeLeft).clamp(0, 86400);
  final dayBurn = energy.totalKcal + perSec * (awakeLeft * kAwakeRestFactor + asleepLeft * kSleepFactor);
  final targets = macroTargets(expenditureKcal: dayBurn, weightKg: body.weightKg, goal: p.goal);
  return (kcal: targets.kcal, proteinG: targets.proteinG, dayBurn: dayBurn);
}
