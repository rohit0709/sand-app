import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  final t0 = DateTime(2026, 10, 31, 8);

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

  Future<void> start(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues(prefs);
    await loadProfile();
    await followWeightLog(db);
    await settle();
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    appNow = () => t0;
    bodyWeightSettle = const Duration(milliseconds: 10);
  });
  tearDown(() async {
    await unfollowWeightLog();
    await db.close();
    appNow = DateTime.now;
    profile.value = const ProfileData();
  });

  test("the profile's one weight starts the log, unchanged and marked carried, once", () async {
    await start({'profile.weightKg': 76.4, 'profile.heightCm': 180.0});
    final rows = await db.weightsSince(DateTime(2000));
    expect(rows.single.kg, 76.4);
    expect(rows.single.carried, isTrue);
    expect(profile.value.weightKg, 76.4);
    expect(profile.value.heightCm, 180);

    await followWeightLog(db);
    await settle();
    expect(await db.weightsSince(DateTime(2000)), hasLength(1), reason: 'the next start adds nothing');
  });

  test('no weight anywhere: nothing goes in the log', () async {
    await start({});
    expect(await db.latestWeight(), isNull);
    expect(profile.value.weightKg, isNull);
  });

  test('a new entry becomes the profile weight; deleting it goes back, also on disk', () async {
    await start({'profile.weightKg': 76.4, 'profile.goal': NutritionGoal.lose.name});
    final id = await db.saveWeight(t0.add(const Duration(hours: 1)), 76.2);
    await settle();
    expect(profile.value.weightKg, 76.2);
    expect(profile.value.goal, NutritionGoal.lose);
    await db.deleteWeight(id);
    await settle();
    expect(profile.value.weightKg, 76.4);
    expect((await SharedPreferences.getInstance()).getDouble('profile.weightKg'), 76.4);
  });

  test('undoing the only weight empties the profile weight again', () async {
    await start({});
    final id = await db.saveWeight(t0, 76.2);
    await settle();
    expect(profile.value.weightKg, 76.2);
    await db.deleteWeight(id);
    await settle();
    expect(profile.value.weightKg, isNull);
    expect((await SharedPreferences.getInstance()).getDouble('profile.weightKg'), isNull);
  });

  test('typing in Body logs the settled weight once, not each keystroke', () async {
    await start({'profile.weightKg': 75.0});
    for (final kg in [76.0, 76.4]) {
      await saveProfile(profile.value.copyWith(weightKg: kg));
    }
    await settle();
    final rows = await db.weightsSince(DateTime(2000));
    expect(rows.map((r) => r.kg), [75, 76.4]);
    expect(rows.last.carried, isFalse);
  });

  test('typing back to the logged weight logs nothing', () async {
    await start({'profile.weightKg': 75.0});
    await saveProfile(profile.value.copyWith(weightKg: 75.5));
    await saveProfile(profile.value.copyWith(weightKg: 75));
    await settle();
    expect(await db.weightsSince(DateTime(2000)), hasLength(1));
  });

  test('a Body edit the phone closed on goes in the log at the next start', () async {
    await start({'profile.weightKg': 75.0});
    await db.saveWeight(t0, 75);
    await unfollowWeightLog();
    await start({'profile.weightKg': 74.0});
    expect((await db.latestWeight())!.kg, 74);
    expect((await db.latestWeight())!.carried, isFalse);
  });

  test('a database with a log and no saved weight fills the profile', () async {
    await db.saveWeight(t0, 80);
    await start({});
    expect(profile.value.weightKg, 80);
  });

  test('the initial is saved, kept by other saves, and an empty string removes it', () async {
    SharedPreferences.setMockInitialValues({});
    await saveProfile(const ProfileData().copyWith(initial: 'R'));
    await loadProfile();
    expect(profile.value.initial, 'R');
    await saveProfile(profile.value.copyWith(goal: NutritionGoal.lose));
    await loadProfile();
    expect(profile.value.initial, 'R');
    await saveProfile(profile.value.copyWith(initial: ''));
    expect(profile.value.initial, isNull);
    await loadProfile();
    expect(profile.value.initial, isNull);
  });
}
