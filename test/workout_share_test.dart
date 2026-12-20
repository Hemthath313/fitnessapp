import 'dart:typed_data';

import 'package:fitness_app/model/personal_record_model.dart';
import 'package:fitness_app/model/workout_log.dart';
import 'package:fitness_app/model/workout_session_model.dart';
import 'package:fitness_app/presentation/custom_workouts/widgets/workout_reward_view.dart';
import 'package:fitness_app/presentation/custom_workouts/widgets/workout_share.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => ScreenUtilInit(
      designSize: const Size(430, 932),
      minTextAdapt: true,
      builder: (context, _) => MaterialApp(home: child),
    );

WorkoutSession _session() => WorkoutSession(
      id: 's1',
      userId: 'u',
      workoutName: 'Monday Routine',
      dayName: 'Monday',
      startedAt: DateTime(2026, 11, 2, 18),
      completedAt: DateTime(2026, 11, 2, 18, 45),
      durationSeconds: 2700,
      totalVolume: 1000,
      exercises: [
        SessionExercise(
          exerciseName: 'Bench Press',
          order: 0,
          sets: [
            WorkoutSet(weight: 60, reps: 8, isCompleted: true),
            WorkoutSet(weight: 60, reps: 8, isCompleted: true),
          ],
          isCompleted: true,
        ),
      ],
    );

final _pr = PersonalRecord(
  exerciseName: 'Bench Press',
  weight: 60,
  reps: 8,
  estimated1RM: 76,
  achievedAt: DateTime(2026, 11, 2),
);

void _viewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  tearDown(() => WorkoutShareSheet.debugShare = null);

  test('share data is built from the saved session', () {
    final data = WorkoutShareData.fromSession(_session(),
        streak: 5, newPRs: [_pr, _pr]);
    expect(data.title, 'Chest day');
    expect(data.minutes, 45);
    expect(data.sets, 2);
    expect(data.exercises, 1);
    expect(data.bestLift, startsWith('Bench Press 60'));
    expect(data.extraBests, 1);
    expect(data.caption(withLink: false),
        'Finished Chest day in 45 min 💪 · 5-day streak 🔥\nTracked with Gym Buddy');
    expect(data.caption(), contains('play.google.com'));
  });

  testWidgets('Share on the reward screen opens a preview and shares a picture',
      (tester) async {
    _viewport(tester);
    Uint8List? png;
    String? text;
    WorkoutShareSheet.debugShare = (bytes, caption) async {
      png = bytes;
      text = caption;
    };

    await tester.pumpWidget(_wrap(WorkoutRewardView(
      session: _session(),
      dayName: 'Monday',
      playHaptic: false,
      reminderCard: const SizedBox.shrink(),
      onDone: () {},
      data: WorkoutRewardData(streakBefore: 4, streakAfter: 5, newPRs: [_pr]),
    )));
    await tester.pumpAndSettle();

    expect(find.text('You finished every set on Monday.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reward_share_button')));
    await tester.pumpAndSettle();

    expect(find.text('Share your workout'), findsOneWidget);
    expect(find.byKey(const Key('share_card_title')), findsOneWidget);
    expect(find.text('Chest day'), findsOneWidget);
    expect(find.text('5-day streak'), findsOneWidget);
    expect(find.byKey(const Key('share_card_best')), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('share_sheet_button')));
      for (var i = 0; i < 40 && text == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();

    expect(text, startsWith('Finished Chest day in 45 min'));
    expect(png, isNotNull);
    expect(png!.isNotEmpty, isTrue);
    // The sheet closes after sharing.
    expect(find.text('Share your workout'), findsNothing);
  });

  testWidgets('the card hides the best-lift and streak rows when empty',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: WorkoutShareCard(
          data: WorkoutShareData(
            title: 'Leg day',
            date: DateTime(2026, 12, 19),
            minutes: 30,
            sets: 12,
            exercises: 4,
          ),
        ),
      ),
    ));
    expect(find.text('Leg day'), findsOneWidget);
    expect(find.text('Exercises'), findsOneWidget); // no volume → exercises
    expect(find.byKey(const Key('share_card_best')), findsNothing);
    expect(find.byKey(const Key('share_card_streak')), findsNothing);
  });
}
