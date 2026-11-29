import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:metrics/metrics.dart' show Sex;

import '../data/profile.dart';
import '../design/components.dart' show BackLink, Segmented;
import '../design/sand_ui.dart';
import '../design/signal.dart';

/// Sex, birth year, height and weight: what calorie equations need.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _initial = TextEditingController(text: profile.value.initial ?? '');
  late final _year = TextEditingController(text: profile.value.birthYear?.toString() ?? '');
  late final _height = TextEditingController(text: _fmt(profile.value.heightCm));
  late final _weight = TextEditingController(text: _fmt(profile.value.weightKg));

  static String _fmt(double? v) => v == null ? '' : (v == v.roundToDouble() ? v.round().toString() : v.toString());

  @override
  void dispose() {
    _initial.dispose();
    _year.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  String? _yearErr, _heightErr, _weightErr;

  void _save() {
    final now = DateTime.now().year;
    final y = int.tryParse(_year.text);
    final h = double.tryParse(_height.text.replaceAll(',', '.'));
    final w = double.tryParse(_weight.text.replaceAll(',', '.'));
    final yOk = y != null && y >= 1920 && y <= now - 10;
    final hOk = h != null && h >= 100 && h <= 230;
    final wOk = w != null && w >= 30 && w <= 250;
    setState(() {
      _yearErr = _year.text.isEmpty || yOk ? null : 'Enter a year from 1920 to ${now - 10}';
      _heightErr = _height.text.isEmpty || hOk ? null : 'Enter a height from 100 to 230 cm';
      _weightErr = _weight.text.isEmpty || wOk ? null : 'Enter a weight from 30 to 250 kg';
    });
    saveProfile(ProfileData(
      sex: profile.value.sex,
      goal: profile.value.goal,
      initial: _initial.text.trim().toUpperCase(),
      birthYear: yOk ? y : null,
      heightCm: hOk ? h : null,
      weightKg: wOk ? w : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    return ValueListenableBuilder<ProfileData>(
      valueListenable: profile,
      builder: (context, p, _) => SandPage(
        title: 'Body',
        tone: Tone.today,
        quietSky: true,
        leading: const BackLink(),
        children: [
          Text(
            'Used only for calories: resting energy (Mifflin–St Jeor) and energy from heart rate (Keytel). '
            'Stays on this phone.',
            style: SandType.subhead.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: Gap.s24),
          SandGroup(children: [
            _Field(label: 'Initial', note: 'Shown in the ring on Today', unit: '', controller: _initial, onChanged: _save, text: true, maxLength: 1),
          ]),
          const SandSectionTitle('Sex', top: Gap.s32),
          Segmented(
            expand: true,
            options: const ['Male', 'Female'],
            index: p.sex == null ? -1 : Sex.values.indexOf(p.sex!),
            onChanged: (i) => saveProfile(p.copyWith(sex: Sex.values[i])),
          ),
          const SandSectionTitle('Measurements', top: Gap.s32),
          SandGroup(children: [
            _Field(label: 'Birth year', unit: '', controller: _year, onChanged: _save, decimals: false, maxLength: 4, error: _yearErr),
            _Field(label: 'Height', unit: 'cm', controller: _height, onChanged: _save, error: _heightErr),
            _Field(label: 'Weight', unit: 'kg', controller: _weight, onChanged: _save, error: _weightErr),
          ]),
          const SizedBox(height: Gap.s16),
          Text(
            p.complete ? 'Complete. Calories are now calculated.' : 'Calories appear once all four are filled in.',
            style: SandType.footnote.copyWith(color: p.complete ? c.positive : c.textTertiary),
          ),
        ],
      ),
    );
  }
}

/// One row of the group: the label (and a note or the error under it), the
/// value typed on the right, its unit. SAND has no field of its own yet, so
/// the value is a `TextField` in the Sand type and colours.
class _Field extends StatefulWidget {
  const _Field({required this.label, required this.unit, required this.controller, required this.onChanged, this.decimals = true, this.maxLength, this.error, this.note, this.text = false});
  final String label;
  final String unit;
  final TextEditingController controller;
  final VoidCallback onChanged;
  final bool decimals;
  final int? maxLength;
  final String? error;
  final String? note;
  final bool text;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  final focus = FocusNode();

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final controller = widget.controller, onChanged = widget.onChanged;
    final decimals = widget.decimals, maxLength = widget.maxLength, error = widget.error;
    final under = error ?? widget.note;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => focus.requestFocus(),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.s8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.label, style: SandType.body.copyWith(color: c.text)),
                    if (under != null)
                      Text(under, style: SandType.footnote.copyWith(color: error != null ? c.warning : c.textSecondary)),
                  ],
                ),
              ),
              SizedBox(
                width: 96,
                child: TextField(
                  controller: controller,
                  focusNode: focus,
                  onChanged: (_) => onChanged(),
                  textAlign: TextAlign.right,
                  keyboardType: widget.text ? TextInputType.text : TextInputType.numberWithOptions(decimal: decimals),
                  textCapitalization: widget.text ? TextCapitalization.characters : TextCapitalization.none,
                  inputFormatters: [
                    if (!widget.text) FilteringTextInputFormatter.allow(RegExp(decimals ? r'[0-9.,]' : r'[0-9]')),
                    if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
                  ],
                  style: SandType.body.copyWith(color: c.text),
                  cursorColor: c.sand,
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: Gap.s8),
                    border: InputBorder.none,
                    hintText: '–',
                    hintStyle: SandType.body.copyWith(color: c.textTertiary),
                  ),
                ),
              ),
              SizedBox(
                width: 28,
                child: Text(widget.unit, textAlign: TextAlign.right, style: SandType.subhead.copyWith(color: c.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
