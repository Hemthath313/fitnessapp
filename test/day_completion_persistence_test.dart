import 'package:fitness_app/presentation/workouts/providers/workout_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Wednesday 16 Dec 2026, 10:00.
  final wednesday = DateTime(2026, 12, 16, 10);
  final monday = DateTime(2026, 12, 14, 18);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('a finished day stays done after the app restarts', () async {
    final before = WorkoutProvider()..setNowProviderForTesting(() => monday);
    before.markWorkoutDayCompleted('Monday', completedAt: monday);
    await settle();
    expect(before.isDayWorkoutCompletedThisWeek('Monday'), isTrue);

    // A fresh provider is what the app has after a restart.
    final after = WorkoutProvider()..setNowProviderForTesting(() => wednesday);
    expect(after.isDayWorkoutCompletedThisWeek('Monday'), isFalse);
    await after.restoreDayCompletions();
    expect(after.isDayWorkoutCompletedThisWeek('Monday'), isTrue);
    expect(after.isDayWorkoutCompletedThisWeek('Wednesday'), isFalse);
  });

  test('finished sessions mark their day as done', () async {
    final wp = WorkoutProvider()..setNowProviderForTesting(() => wednesday);
    await wp.restoreDayCompletions(sessions: [(dayName: 'Monday', at: monday)]);
    expect(wp.isDayWorkoutCompletedThisWeek('Monday'), isTrue);
  });

  test('restoring twice does not add the same day twice', () async {
    final wp = WorkoutProvider()..setNowProviderForTesting(() => wednesday);
    await wp.restoreDayCompletions(sessions: [(dayName: 'Monday', at: monday)]);
    await wp.restoreDayCompletions(sessions: [(dayName: 'Monday', at: monday)]);
    expect(
      wp.finishedWourkouts.where((w) => w.name == 'Monday').length,
      1,
    );
  });

  test('marks older than two weeks are dropped', () async {
    final wp = WorkoutProvider()..setNowProviderForTesting(() => wednesday);
    await wp.restoreDayCompletions(
        sessions: [(dayName: 'Monday', at: monday.subtract(const Duration(days: 21)))]);
    expect(wp.finishedWourkouts, isEmpty);
  });
}
