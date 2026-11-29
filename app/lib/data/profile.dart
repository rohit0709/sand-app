import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:metrics/metrics.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart' show AppDatabase, WeightRow;

import 'clock.dart';

/// The user's body, for calories (Mifflin–St Jeor, Keytel). Stored on this
/// phone only. Null fields mean not entered yet.
class ProfileData {
  const ProfileData({this.sex, this.birthYear, this.heightCm, this.weightKg, this.goal = NutritionGoal.maintain, this.initial});
  final Sex? sex;
  final int? birthYear;
  final double? heightCm;
  final double? weightKg;

  /// What the nutrition targets aim for.
  final NutritionGoal goal;

  /// The letter in Today's ring. Saving an empty string removes it.
  final String? initial;

  bool get complete => sex != null && birthYear != null && heightCm != null && weightKg != null;

  /// For the metrics, once complete.
  BodyProfile? toBody(DateTime now) => complete
      ? BodyProfile(sex: sex!, age: (now.year - birthYear!).toDouble(), heightCm: heightCm!, weightKg: weightKg!)
      : null;

  ProfileData copyWith({Sex? sex, int? birthYear, double? heightCm, double? weightKg, NutritionGoal? goal, String? initial}) => ProfileData(
        sex: sex ?? this.sex,
        birthYear: birthYear ?? this.birthYear,
        heightCm: heightCm ?? this.heightCm,
        weightKg: weightKg ?? this.weightKg,
        goal: goal ?? this.goal,
        initial: initial ?? this.initial,
      );

  /// A copy with a field back to null, which copyWith cannot do.
  ProfileData _without({bool weight = false, bool initial = false}) => ProfileData(
        sex: sex,
        birthYear: birthYear,
        heightCm: heightCm,
        weightKg: weight ? null : weightKg,
        goal: goal,
        initial: initial ? null : this.initial,
      );
}

/// Shared across the app; screens listen to it.
final profile = ValueNotifier<ProfileData>(const ProfileData());

const _kSex = 'profile.sex', _kYear = 'profile.birthYear', _kHeight = 'profile.heightCm', _kWeight = 'profile.weightKg', _kGoal = 'profile.goal', _kInitial = 'profile.initial';

Future<void> loadProfile() async {
  try {
    final p = await SharedPreferences.getInstance();
    final sex = p.getString(_kSex);
    profile.value = ProfileData(
      sex: sex == null ? null : Sex.values.firstWhere((s) => s.name == sex, orElse: () => Sex.male),
      birthYear: p.getInt(_kYear),
      heightCm: p.getDouble(_kHeight),
      weightKg: p.getDouble(_kWeight),
      goal: NutritionGoal.values.firstWhere((g) => g.name == p.getString(_kGoal), orElse: () => NutritionGoal.maintain),
      initial: p.getString(_kInitial),
    );
  } catch (_) {
    // No storage (tests): stay empty.
  }
}

Future<void> saveProfile(ProfileData d) async {
  final weighed = d.weightKg != null && d.weightKg != profile.value.weightKg;
  profile.value = d.initial == '' ? d._without(initial: true) : d;
  final p = await SharedPreferences.getInstance();
  if (d.sex != null) await p.setString(_kSex, d.sex!.name);
  if (d.birthYear != null) await p.setInt(_kYear, d.birthYear!);
  if (d.heightCm != null) await p.setDouble(_kHeight, d.heightCm!);
  if (d.weightKg != null) await p.setDouble(_kWeight, d.weightKg!);
  await p.setString(_kGoal, d.goal.name);
  if (d.initial == '') {
    await p.remove(_kInitial);
  } else if (d.initial != null) {
    await p.setString(_kInitial, d.initial!);
  }
  if (weighed && _weightLog != null) {
    final at = appNow();
    _bodyWeight?.cancel();
    _bodyWeight = Timer(bodyWeightSettle, () => _logBodyWeight(at));
  }
}

// ---- the weight log behind the profile ---------------------------------------

/// Body saves on every keystroke: a weight goes into the log once it has stood
/// this long, so typing 76.4 does not log 76 first.
@visibleForTesting
Duration bodyWeightSettle = const Duration(seconds: 3);

AppDatabase? _weightLog;
StreamSubscription<WeightRow?>? _latestWeight;
Timer? _bodyWeight;

/// Makes the profile's weight the weight log's latest entry, from now on (Y4).
/// Run once, after [loadProfile]. A weight the log does not have yet goes in
/// first: the first time, the one value the profile held, marked carried
/// because nobody knows when it was weighed; later, a Body edit the phone
/// closed on before it settled.
Future<void> followWeightLog(AppDatabase db) async {
  await unfollowWeightLog();
  _weightLog = db;
  final kg = profile.value.weightKg, latest = await db.latestWeight();
  if (kg != null && kg != latest?.kg) await db.saveWeight(appNow(), kg, carried: latest == null);
  _latestWeight = db.watchLatestWeight().listen(_followLatest);
}

Future<void> unfollowWeightLog() async {
  _bodyWeight?.cancel();
  await _latestWeight?.cancel();
  _latestWeight = null;
  _weightLog = null;
}

Future<void> _followLatest(WeightRow? latest) async {
  final kg = latest?.kg;
  if (kg == profile.value.weightKg) return;
  profile.value = kg == null ? profile.value._without(weight: true) : profile.value.copyWith(weightKg: kg);
  final p = await SharedPreferences.getInstance();
  kg == null ? await p.remove(_kWeight) : await p.setDouble(_kWeight, kg);
}

Future<void> _logBodyWeight(DateTime at) async {
  final kg = profile.value.weightKg, log = _weightLog;
  if (kg == null || log == null) return;
  if ((await log.latestWeight())?.kg != kg) await log.saveWeight(at, kg);
}
