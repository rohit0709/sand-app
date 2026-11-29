import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:store/store.dart';

import '../data/clock.dart';
import '../data/profile.dart';
import '../design/sand_add.dart';
import '../design/sand_icons.dart';
import '../design/sand_ui.dart';
import '../design/signal.dart';

/// Weight's range, as Body's field.
const _lowest = 30.0, _highest = 250.0;

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "0.3 kg down on the month": [kg] against the weigh-in nearest 30 days ago
/// (from 20 to 40 days back); null with no such entry. A carried row is not a
/// weigh-in.
String? monthLine(double kg, List<WeightRow> log, DateTime now) {
  WeightRow? best;
  var bestOff = 1 << 30;
  for (final w in log) {
    if (w.carried) continue;
    final age = now.difference(DateTime.fromMillisecondsSinceEpoch(w.atUtc * 1000)).inHours / 24;
    if (age < 20 || age > 40) continue;
    final off = ((age - 30).abs() * 100).round();
    if (off < bestOff) {
      best = w;
      bestOff = off;
    }
  }
  if (best == null) return null;
  final d = ((kg - best.kg) * 10).round() / 10;
  if (d == 0) return 'level on the month';
  return '${d.abs().toStringAsFixed(1)} kg ${d < 0 ? 'down' : 'up'} on the month';
}

/// The Weight page of the + sheet (add-sheet.md §5.3): the last number, a
/// ruler, − and +, Save. The keypad opens only on a long-press of the number.
class AddWeightPage extends StatefulWidget {
  const AddWeightPage({super.key, required this.db, required this.onBack, required this.onSaved});
  final AppDatabase db;
  final VoidCallback onBack;

  /// Called with the new entry's id and weight once it is saved.
  final void Function(int id, double kg) onSaved;

  @override
  State<AddWeightPage> createState() => _AddWeightPageState();
}

class _AddWeightPageState extends State<AddWeightPage> {
  double _kg = profile.value.weightKg ?? 70;
  WeightRow? _last;
  List<WeightRow> _log = const [];
  bool _typing = false;
  String? _error;
  bool _saving = false;
  final _field = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = appNow();
    final log = await widget.db.weightsSince(now.subtract(const Duration(days: 45)));
    final last = await widget.db.latestWeight();
    if (!mounted) return;
    setState(() {
      _log = log;
      _last = last;
      if (last != null) _kg = last.kg;
    });
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _nudge(int tenths) => setState(() => _kg = (((_kg * 10).round() + tenths) / 10).clamp(_lowest, _highest));

  Future<void> _save() async {
    if (_saving) return;
    _saving = true;
    final id = await widget.db.saveWeight(appNow(), _kg);
    Feel.commit();
    widget.onSaved(id, _kg);
  }

  void _typed() {
    final x = double.tryParse(_field.text.replaceAll(',', '.'));
    if (x == null || x < _lowest || x > _highest) {
      Feel.warn();
      setState(() => _error = 'Enter a weight from 30 to 250 kg');
      return;
    }
    setState(() {
      _kg = (x * 10).round() / 10;
      _typing = false;
      _error = null;
    });
  }

  String get _foot {
    final last = _last;
    final month = monthLine(_kg, _log, appNow());
    if (last == null) return 'Your first weigh-in';
    final day = last.carried ? '' : ' on ${_days[DateTime.fromMillisecondsSinceEpoch(last.atUtc * 1000).weekday - 1]}';
    return ['Last ${last.kg.toStringAsFixed(1)} kg$day', ?month].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    Widget step(IconData icon, String label, int by) => Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: SandPress(
            onTap: () => _nudge(by),
            feel: Feel.choose,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: c.surfaceRaised, shape: BoxShape.circle),
              child: SandIcon(icon, size: 20, color: c.textSecondary),
            ),
          ),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Semantics(
              button: true,
              label: 'Back',
              child: SandPress(
                onTap: widget.onBack,
                child: SizedBox(width: 44, height: 44, child: SandIcon(SandIcons.back, size: 22, color: c.textSecondary)),
              ),
            ),
            Text('Weight', style: SandType.title.copyWith(color: c.text)),
          ],
        ),
        const SizedBox(height: Gap.s16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            step(SandIcons.remove, 'Down 0.1 kg', -1),
            const SizedBox(width: Gap.s16),
            Expanded(
              child: _typing
                  ? Column(
                      children: [
                        TextField(
                          controller: _field,
                          autofocus: true,
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                          style: SandType.largeTitle.copyWith(color: c.text),
                          decoration: InputDecoration(suffixText: 'kg', border: InputBorder.none, hintText: _kg.toStringAsFixed(1)),
                          onSubmitted: (_) => _typed(),
                        ),
                        if (_error != null) Text(_error!, style: SandType.footnote.copyWith(color: c.warning)),
                      ],
                    )
                  : Semantics(
                      label: 'Weight ${_kg.toStringAsFixed(1)} kg. Long press to type.',
                      excludeSemantics: true,
                      onLongPress: () => setState(() => _typing = true),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onLongPress: () {
                          Feel.choose();
                          _field.text = _kg.toStringAsFixed(1);
                          setState(() => _typing = true);
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(_kg.toStringAsFixed(1), style: SandType.display.copyWith(color: c.text)),
                            const SizedBox(width: Gap.s4),
                            Text('kg', style: SandType.title.copyWith(color: c.textSecondary)),
                          ],
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: Gap.s16),
            step(SandIcons.add, 'Up 0.1 kg', 1),
          ],
        ),
        const SizedBox(height: Gap.s8),
        WeightRuler(kg: _kg, min: _lowest, max: _highest, onChanged: (v) => setState(() => _kg = v)),
        const SizedBox(height: Gap.s8),
        Center(child: Text(_foot, style: SandType.footnote.copyWith(color: c.textSecondary))),
        const SizedBox(height: Gap.s16),
        SandButton(_typing ? 'Set' : 'Save', color: c.recovery, onTap: _typing ? _typed : _save),
      ],
    );
  }
}
