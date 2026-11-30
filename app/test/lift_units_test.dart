import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/data/lift_units.dart';

void main() {
  test('kg is the default and shows as stored', () {
    const l = LiftUnits();
    expect(l.words(62.5), '62.5 kg');
    expect(l.plates.last, 1.25);
    expect(l.dumbbells.take(3), [2.5, 5, 7.5]);
    expect(l.stackOf(const MachineAt('lat_pulldown')), (step: 5.0, addOn: 0.0));
  });

  test('pounds round-trip through kg', () {
    const l = LiftUnits(unit: WeightUnit.lb);
    expect(l.show(l.toKg(135)), 135);
    expect(l.words(l.toKg(45)), '45 lb');
    expect(l.plates.first, 45);
    expect(l.bars.first, 45);
    expect(l.dumbbells.take(3), [5, 10, 15]);
  });

  test('a set logged in the other unit reads cleanly', () {
    expect(const LiftUnits(unit: WeightUnit.lb).words(20), '44 lb');
    expect(const LiftUnits().words(45 * kKgPerLb), '20.5 kg');
  });

  test('steps follow the setting', () {
    const l = LiftUnits(plate: 2.5, dumbbell: 2);
    expect(l.plates.last, 2.5);
    expect(l.dumbbells.take(3), [2, 4, 6]);
  });

  test('a machine is kept per gym, cable stations stand for each other', () {
    const row = MachineAt('cable_row', place: 'p:1', cable: true);
    const pushdown = MachineAt('pushdown', place: 'p:1', cable: true);
    const rowElsewhere = MachineAt('cable_row', place: 'p:2', cable: true);
    const legPress = MachineAt('leg_press', place: 'p:1');
    final l = const LiftUnits().copyWith(stacks: {
      for (final k in row.keys) k: (step: 7.0, addOn: 2.5),
      'cable_row@p:2': (step: 4.5, addOn: 0.0),
    });
    expect(l.stackOf(row), (step: 7.0, addOn: 2.5));
    expect(l.stackOf(pushdown).step, 7);
    expect(l.stackOf(rowElsewhere).step, 4.5);
    expect(l.stackOf(legPress), l.usualStack);
  });
}
