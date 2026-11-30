import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pounds to kilograms, exactly.
const kKgPerLb = 0.45359237;

enum WeightUnit {
  kg('kg'),
  lb('lb');

  const WeightUnit(this.label);
  final String label;
}

/// Where a machine is: the exercise on it, the saved place it is at (null
/// when not known), and whether it is a cable station. Cable stations are
/// shared by many exercises, so one set for any cable exercise at a place
/// stands for the others there until they get their own.
@immutable
class MachineAt {
  const MachineAt(this.exerciseId, {this.place, this.cable = false});
  final String exerciseId;
  final String? place;
  final bool cable;

  /// Lookup keys, most specific first.
  List<String> get keys => [
        if (place != null) '$exerciseId@$place',
        if (place != null && cable) 'cable@$place',
        exerciseId,
      ];
}

/// One machine's stack: the gap between plates and the small add-on plate it
/// has, if any (0 for none). In the weights unit.
typedef MachineStack = ({double step, double addOn});

/// How lifts are weighed on the logging screen: the unit and the steps your
/// gym's plates and dumbbells come in, plus each machine's own stack. Sets
/// are always stored in kg; this only changes what is shown and offered.
/// Steps are in [unit].
@immutable
class LiftUnits {
  const LiftUnits({this.unit = WeightUnit.kg, double? plate, double? dumbbell, this.stacks = const {}})
      : plate = plate ?? (unit == WeightUnit.kg ? 1.25 : 2.5),
        dumbbell = dumbbell ?? (unit == WeightUnit.kg ? 2.5 : 5);

  final WeightUnit unit;

  /// The smallest plate on the rack.
  final double plate;

  /// The gap between dumbbells.
  final double dumbbell;

  /// Each machine's stack, by [MachineAt.keys].
  final Map<String, MachineStack> stacks;

  /// The choices, smallest first.
  static List<double> plateChoices(WeightUnit u) => u == WeightUnit.kg ? const [0.5, 1.25, 2.5] : const [1.25, 2.5, 5];
  static List<double> dumbbellChoices(WeightUnit u) => u == WeightUnit.kg ? const [1, 2, 2.5] : const [2.5, 5];
  static List<double> stackChoices(WeightUnit u) =>
      u == WeightUnit.kg ? const [1, 2.5, 4.5, 5, 7, 10] : const [2.5, 5, 7.5, 10, 12.5, 15, 20];
  static List<double> addOnChoices(WeightUnit u) => u == WeightUnit.kg ? const [0, 1.25, 2.5] : const [0, 2.5, 5];

  bool get isKg => unit == WeightUnit.kg;
  String get label => unit.label;

  /// A machine nobody has set up: the usual stack.
  MachineStack get usualStack => (step: isKg ? 5 : 10, addOn: 0);

  /// [m]'s stack: its own here, else a cable station's here, else its own
  /// anywhere, else the usual one.
  MachineStack stackOf(MachineAt m) {
    for (final k in m.keys) {
      final s = stacks[k];
      if (s != null) return s;
    }
    return usualStack;
  }

  /// [kg] in this unit, to the hundredth: exact enough to match a picker.
  double show(double kg) => _r(isKg ? kg : kg / kKgPerLb);

  /// A value in this unit, back to kg for storing.
  double toKg(double v) => isKg ? v : v * kKgPerLb;

  /// "62.5", "135": [kg] in this unit for reading, to the nearest 0.25 kg or
  /// 0.5 lb, so a set logged in the other unit reads cleanly (20 kg → "44").
  String text(double kg) {
    final grain = isKg ? 0.25 : 0.5;
    return number((show(kg) / grain).round() * grain);
  }

  /// "62.5 kg", "135 lb".
  String words(double kg) => '${text(kg)} $label';

  /// Plates on the rack, largest first, down to [plate].
  List<double> get plates => [
        for (final p in isKg ? const <double>[25, 20, 15, 10, 5, 2.5, 1.25, 0.5] : const <double>[45, 35, 25, 10, 5, 2.5, 1.25])
          if (p >= plate - 1e-9) p,
      ];

  /// Bars, the usual one first: tapping the bar steps through them.
  List<double> get bars => isKg ? const [20, 15, 10] : const [45, 35, 25];

  /// The usual bar for an exercise, in this unit.
  double defaultBar({required bool ez}) => isKg ? (ez ? 10 : 20) : (ez ? 25 : 45);

  /// Dumbbells, per hand, every [dumbbell] up to 80 kg or 175 lb.
  List<double> get dumbbells => ladder(dumbbell, isKg ? 80 : 175);

  /// Kettlebells as they are sold.
  List<double> get kettlebells => isKg
      ? const [4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 32, 36, 40, 48]
      : const [5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 53, 62, 70, 80, 88, 97, 106];

  /// The top of a machine's stack.
  double get stackMax => isKg ? 150 : 330;

  LiftUnits copyWith({WeightUnit? unit, double? plate, double? dumbbell, Map<String, MachineStack>? stacks}) => LiftUnits(
        unit: unit ?? this.unit,
        plate: plate ?? this.plate,
        dumbbell: dumbbell ?? this.dumbbell,
        stacks: stacks ?? this.stacks,
      );

  @override
  bool operator ==(Object other) =>
      other is LiftUnits && other.unit == unit && other.plate == plate && other.dumbbell == dumbbell && mapEquals(other.stacks, stacks);

  @override
  int get hashCode => Object.hash(unit, plate, dumbbell, stacks.length);

  /// [step], 2×[step] … up to [max].
  static List<double> ladder(double step, double max) => [
        for (var i = 1; i * step <= max + 1e-9; i++) _r(i * step),
      ];

  static double _r(double v) => double.parse(v.toStringAsFixed(2));

  /// "25", "2.5", "1.25".
  static String number(double v) {
    final s = _r(v).toString();
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }
}

/// Shared across the app; the logging screen listens to it.
final liftUnits = ValueNotifier<LiftUnits>(const LiftUnits());

/// Pounds where gyms weigh in pounds (the phone's region), else kilograms.
WeightUnit regionUnit() {
  final country = PlatformDispatcher.instance.locale.countryCode;
  return const {'US', 'LR', 'MM'}.contains(country) ? WeightUnit.lb : WeightUnit.kg;
}

const _kUnit = 'lift.unit';
String _key(WeightUnit u, String what) => 'lift.${u.name}.$what';

/// Everything is kept per unit, so switching back finds it as it was.
LiftUnits _read(SharedPreferences p, WeightUnit u) {
  double? pick(String what, List<double> ok) {
    final v = p.getDouble(_key(u, what));
    return v != null && ok.contains(v) ? v : null;
  }

  final stacks = <String, MachineStack>{};
  try {
    final raw = jsonDecode(p.getString(_key(u, 'machines')) ?? '{}') as Map<String, dynamic>;
    for (final e in raw.entries) {
      final m = e.value as Map<String, dynamic>;
      final step = (m['step'] as num).toDouble(), addOn = (m['addOn'] as num? ?? 0).toDouble();
      if (LiftUnits.stackChoices(u).contains(step) && LiftUnits.addOnChoices(u).contains(addOn)) {
        stacks[e.key] = (step: step, addOn: addOn);
      }
    }
  } catch (_) {}
  return LiftUnits(
    unit: u,
    plate: pick('plate', LiftUnits.plateChoices(u)),
    dumbbell: pick('dumbbell', LiftUnits.dumbbellChoices(u)),
    stacks: stacks,
  );
}

Future<void> loadLiftUnits() async {
  try {
    final p = await SharedPreferences.getInstance();
    final saved = p.getString(_kUnit);
    final u = saved == null ? regionUnit() : WeightUnit.values.firstWhere((u) => u.name == saved, orElse: () => WeightUnit.kg);
    liftUnits.value = _read(p, u);
  } catch (_) {
    // No storage (tests): stay on kg.
  }
}

/// Switches unit, bringing back that unit's own steps and machines.
Future<void> setWeightUnit(WeightUnit u) async {
  if (u == liftUnits.value.unit) return;
  try {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kUnit, u.name);
    liftUnits.value = _read(p, u);
  } catch (_) {
    liftUnits.value = LiftUnits(unit: u);
  }
}

Future<void> saveLiftUnits(LiftUnits l) async {
  liftUnits.value = l;
  try {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kUnit, l.unit.name);
    await p.setDouble(_key(l.unit, 'plate'), l.plate);
    await p.setDouble(_key(l.unit, 'dumbbell'), l.dumbbell);
    await p.setString(_key(l.unit, 'machines'), jsonEncode({
      for (final e in l.stacks.entries) e.key: {'step': e.value.step, 'addOn': e.value.addOn},
    }));
  } catch (_) {}
}

/// Remembers [s] for the machine [m]: under every one of its keys, so the
/// same exercise elsewhere and other cable exercises here start from it.
/// More specific keys already set for others are left alone.
Future<void> saveStack(MachineAt m, MachineStack s) {
  final l = liftUnits.value;
  return saveLiftUnits(l.copyWith(stacks: {...l.stacks, for (final k in m.keys) k: s}));
}
