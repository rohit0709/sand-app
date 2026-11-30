import 'package:flutter/material.dart';

import '../../data/lift_units.dart';
import '../../design/components.dart' show Segmented;
import '../../design/sand_add.dart' show TagChips;
import '../../design/sand_ui.dart';
import '../../design/signal.dart';
import 'common.dart' show showSandSheet;

/// The free weights a sheet is about: from an exercise card only its own
/// kind shows; from You, all of them.
enum FreeWeight { bar, dumbbell, kettlebell }

/// The short line for what [kind] is set to: "lb · 2.5 lb plates",
/// "kg · 2 kg steps", "kg". With no kind, the bar's (the You row).
String liftUnitsValue(LiftUnits l, [FreeWeight kind = FreeWeight.bar]) => switch (kind) {
      FreeWeight.bar => '${l.label} · ${LiftUnits.number(l.plate)} ${l.label} plates',
      FreeWeight.dumbbell => '${l.label} · ${LiftUnits.number(l.dumbbell)} ${l.label} steps',
      FreeWeight.kettlebell => l.label,
    };

/// The weights sheet: kg or lb, and the steps your gym's plates and
/// dumbbells come in. Given [only], just that kind's choices. Changes apply
/// at once and stay until changed; sets already logged keep their weight.
Future<void> showLiftUnits(BuildContext context, {FreeWeight? only}) => showSandSheet<void>(context, (sheet) {
      final c = sheet.signal;
      bool shows(FreeWeight k) => only == null || only == k;
      return ValueListenableBuilder<LiftUnits>(
        valueListenable: liftUnits,
        builder: (_, l, _) {
          Widget steps(String title, String line, List<double> choices, double now, LiftUnits Function(double) pick) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: Gap.s24),
                  Text(title, style: SandType.headline.copyWith(color: c.text)),
                  const SizedBox(height: Gap.s4),
                  Text(line, style: SandType.footnote.copyWith(color: c.textSecondary)),
                  const SizedBox(height: Gap.s8),
                  Segmented(
                    expand: true,
                    options: [for (final v in choices) '${LiftUnits.number(v)} ${l.label}'],
                    index: choices.indexOf(now).clamp(0, choices.length - 1),
                    onChanged: (i) => saveLiftUnits(pick(choices[i])),
                  ),
                ],
              );
          final title = switch (only) {
            null => 'Weights',
            FreeWeight.bar => 'Plates',
            FreeWeight.dumbbell => 'Dumbbells',
            FreeWeight.kettlebell => 'Kettlebells',
          };
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: SandType.title.copyWith(color: c.text)),
              const SizedBox(height: Gap.s4),
              Text(
                  only == null
                      ? 'Machines are set on their own card. Sets you have logged keep their weight.'
                      : 'Stays as you set it. Sets you have logged keep their weight.',
                  style: SandType.footnote.copyWith(color: c.textSecondary)),
              const SizedBox(height: Gap.s16),
              Segmented(
                expand: true,
                options: const ['Kilograms', 'Pounds'],
                index: l.unit.index,
                onChanged: (i) => setWeightUnit(WeightUnit.values[i]),
              ),
              if (shows(FreeWeight.bar))
                steps('Smallest plate', 'The lightest plate you can put on a bar.', LiftUnits.plateChoices(l.unit), l.plate,
                    (v) => l.copyWith(plate: v)),
              if (shows(FreeWeight.dumbbell))
                steps('Dumbbells go up by', 'The gap between one pair and the next.', LiftUnits.dumbbellChoices(l.unit), l.dumbbell,
                    (v) => l.copyWith(dumbbell: v)),
              const SizedBox(height: Gap.s24),
              SandButton('Done', color: c.sand, onTap: () => Navigator.of(sheet).pop()),
            ],
          );
        },
      );
    });

/// One machine's stack, set from its card: the gap between plates and the
/// small add-on plate, if it has one. Kept for this machine here.
Future<void> showMachineStack(BuildContext context, {required MachineAt at, required String name}) => showSandSheet<void>(context, (sheet) {
      final c = sheet.signal;
      return ValueListenableBuilder<LiftUnits>(
        valueListenable: liftUnits,
        builder: (_, l, _) {
          final now = l.stackOf(at);
          String w(double v) => '${LiftUnits.number(v)} ${l.label}';
          final addOns = LiftUnits.addOnChoices(l.unit);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: SandType.title.copyWith(color: c.text)),
              const SizedBox(height: Gap.s4),
              Text('Set it once. SAND keeps it for this machine${at.place == null ? '' : ' at this gym'}; '
                  'the weight you have now stays.',
                  style: SandType.footnote.copyWith(color: c.textSecondary)),
              const SizedBox(height: Gap.s24),
              Text('Each plate on the stack', style: SandType.headline.copyWith(color: c.text)),
              const SizedBox(height: Gap.s8),
              TagChips(
                tags: [for (final v in LiftUnits.stackChoices(l.unit)) w(v)],
                selected: {w(now.step)},
                onToggle: (t) => saveStack(at, (step: LiftUnits.stackChoices(l.unit).firstWhere((v) => w(v) == t), addOn: now.addOn)),
              ),
              const SizedBox(height: Gap.s24),
              Text('Add-on plate', style: SandType.headline.copyWith(color: c.text)),
              const SizedBox(height: Gap.s4),
              Text('The small plate some stacks have on a peg or magnet.', style: SandType.footnote.copyWith(color: c.textSecondary)),
              const SizedBox(height: Gap.s8),
              Segmented(
                expand: true,
                options: [for (final v in addOns) v == 0 ? 'None' : w(v)],
                index: addOns.indexOf(now.addOn).clamp(0, addOns.length - 1),
                onChanged: (i) => saveStack(at, (step: now.step, addOn: addOns[i])),
              ),
              const SizedBox(height: Gap.s24),
              SandButton('Done', color: c.sand, onTap: () => Navigator.of(sheet).pop()),
            ],
          );
        },
      );
    });
