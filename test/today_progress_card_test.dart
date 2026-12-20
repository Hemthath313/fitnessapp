import 'package:fitness_app/model/personal_record_model.dart';
import 'package:fitness_app/model/workout_log.dart';
import 'package:fitness_app/model/workout_session_model.dart';
import 'package:fitness_app/presentation/home/widgets/today_progress_card.dart';
import 'package:fitness_app/presentation/main/pages/main_page.dart';
import 'package:fitness_app/presentation/progress/progress_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 19, 14);

Widget _wrap(Widget child) => ScreenUtilInit(
      designSize: const Size(430, 932),
      minTextAdapt: true,
      builder: (context, _) =>
          MaterialApp(home: Scaffold(body: Column(children: [child]))),
    );

WorkoutSession _session(DateTime when, {double weight = 60}) => WorkoutSession(
      id: 's${when.day}',
      userId: 'u',
      workoutName: 'Monday Routine',
      dayName: 'Monday',
      startedAt: when,
      completedAt: when.add(const Duration(minutes: 45)),
      durationSeconds: 2700,
      totalVolume: 1000,
      exercises: [
        SessionExercise(
          exerciseName: 'Bench Press',
          order: 0,
          sets: [WorkoutSet(weight: weight, reps: 8, isCompleted: true)],
          isCompleted: true,
        ),
      ],
    );

void main() {
  group('facts', () {
    test('last workout says when, in plain words', () {
      final f = TodayProgressFacts.lastWorkout(
          [_session(DateTime(2026, 12, 18, 18))], _now)!;
      expect(f.label, 'Last workout');
      expect(f.value, 'Chest day');
      expect(f.detail, 'Yesterday');
      expect(TodayProgressFacts.lastWorkout([], _now), isNull);
    });

    test('best lift is the most recent personal best', () {
      final f = TodayProgressFacts.bestLift([
        PersonalRecord(
            exerciseName: 'Squat',
            weight: 100,
            reps: 5,
            estimated1RM: 116,
            achievedAt: DateTime(2026, 12, 1)),
        PersonalRecord(
            exerciseName: 'Bench Press',
            weight: 80,
            reps: 5,
            estimated1RM: 93,
            achievedAt: DateTime(2026, 12, 15)),
      ])!;
      expect(f.value, 'Bench Press');
      expect(f.detail, startsWith('80'));
      expect(f.detail, endsWith('× 5'));
      expect(TodayProgressFacts.bestLift([]), isNull);
    });

    test('weight shows the 30-day change, else the latest reading', () {
      final change = TodayProgressFacts.weight([
        TimedValue(DateTime(2026, 12, 1), 80),
        TimedValue(DateTime(2026, 12, 18), 78.8),
      ], _now)!;
      expect(change.value, startsWith('−1.2'));
      expect(change.detail, 'Last 30 days');

      final single =
          TodayProgressFacts.weight([TimedValue(DateTime(2026, 12, 18), 78)], _now)!;
      expect(single.detail, 'Latest');
      expect(TodayProgressFacts.weight([], _now), isNull);
    });
  });

  testWidgets('hidden before the first workout', (tester) async {
    await tester.pumpWidget(_wrap(TodayProgressCard(
      sessionsStream: Stream.value(const <WorkoutSession>[]),
      logsStream: Stream.value(const <WorkoutLog>[]),
      weightEntries: [TimedValue(DateTime(2026, 12, 18), 78)],
      now: _now,
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('today_progress_card')), findsNothing);
  });

  testWidgets('shows the facts it has and opens Progress on tap',
      (tester) async {
    await tester.pumpWidget(_wrap(TodayProgressCard(
      sessionsStream: Stream.value([
        _session(DateTime(2026, 12, 10, 18), weight: 60),
        _session(DateTime(2026, 12, 19, 9), weight: 65),
      ]),
      logsStream: Stream.value(const <WorkoutLog>[]),
      weightEntries: const [],
      now: _now,
    )));
    await tester.pumpAndSettle();

    expect(find.text('Your progress'), findsOneWidget);
    expect(find.byKey(const Key('today_progress_last')), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.byKey(const Key('today_progress_best')), findsOneWidget);
    // No weight readings: no weight column.
    expect(find.byKey(const Key('today_progress_weight')), findsNothing);

    await tester.tap(find.byKey(const Key('today_progress_card')));
    expect(MainPage.tabRequest.value, MainPage.progressTab);
    MainPage.tabRequest.value = null;
  });
}
