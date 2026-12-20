import 'package:fitness_app/data/plan_templates.dart';
import 'package:fitness_app/model/workout_model.dart';
import 'package:fitness_app/presentation/custom_workouts/day_workout_session_page.dart';
import 'package:fitness_app/services/progression_service.dart';
import 'package:fitness_app/services/workout_log_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child) => ScreenUtilInit(
      key: UniqueKey(),
      designSize: const Size(430, 932),
      minTextAdapt: true,
      builder: (context, _) => MaterialApp(home: child),
    );

void _viewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

WorkoutModel _model(String name, {int sets = 3, int reps = 8, String? planReps}) =>
    WorkoutModel(
      id: name,
      name: '[Monday] $name',
      repNumber: reps,
      setNumber: sets,
      dateTime: DateTime(2026, 12, 21),
      reps: planReps,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WorkoutLogService.clearLastLogCache();
  });

  group('reading the plan text', () {
    test('rep ranges', () {
      expect(PlanTemplates.parseRepRange('8-12 reps'), (min: 8, max: 12));
      expect(PlanTemplates.parseRepRange('8-12'), (min: 8, max: 12));
      expect(PlanTemplates.parseRepRange('5 reps'), (min: 5, max: 5));
      expect(PlanTemplates.parseRepRange('5'), (min: 5, max: 5));
      expect(PlanTemplates.parseRepRange('10 min'), isNull);
      expect(PlanTemplates.parseRepRange(null), isNull);
      expect(PlanTemplates.parseRepRange('as many as you can'), isNull);
    });

    test('minutes', () {
      expect(PlanTemplates.parseMinutes('10 min'), 10);
      expect(PlanTemplates.parseMinutes('8-12'), isNull);
      expect(PlanTemplates.parseMinutes(null), isNull);
    });
  });

  group('saved plan keeps its reps', () {
    test('toMap / fromMap round trip', () {
      final m = _model('Barbell Bench Press', planReps: '12-15');
      final back = WorkoutModel.fromMap(m.toMap());
      expect(back.reps, '12-15');
    });

    test('older plans without reps still load', () {
      final back = WorkoutModel.fromMap({
        'id': 'x',
        'name': '[Monday] Barbell Bench Press',
        'repNumber': 8,
        'setNumber': 3,
        'dateTime': '2026-12-21T00:00:00.000',
      });
      expect(back.reps, isNull);
      expect(back.toMap().containsKey('reps'), isFalse);
    });
  });

  group('target follows the plan', () {
    test('plan range replaces the default range', () {
      final rec = ProgressionService.calculateNextTarget(
        exerciseName: 'Barbell Bench Press',
        previousLog: null,
        planMinReps: 12,
        planMaxReps: 15,
      );
      expect(rec.targetMinReps, 12);
      expect(rec.targetMaxReps, 15);
      expect(rec.targetSummary, endsWith('× 12-15'));
    });

    test('a single number shows once ("× 5", not "× 5-5")', () {
      final rec = ProgressionService.calculateNextTarget(
        exerciseName: 'Classic Barbell Squat',
        previousLog: null,
        planMinReps: 5,
        planMaxReps: 5,
      );
      expect(rec.targetSummary, endsWith('× 5'));
    });

    test('no plan range keeps the defaults', () {
      final rec = ProgressionService.calculateNextTarget(
        exerciseName: 'Barbell Bench Press',
        previousLog: null,
      );
      expect(rec.targetMinReps, 6);
      expect(rec.targetMaxReps, 8);
    });
  });

  group('live workout', () {
    testWidgets('a strength plan shows its own reps in the workout',
        (tester) async {
      _viewport(tester);
      await tester.pumpWidget(_wrap(DayWorkoutSessionPage(
        dayName: 'Monday',
        workouts: [_model('Classic Barbell Squat', sets: 4, reps: 5, planReps: '5')],
      )));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('× 5'), findsWidgets);
      expect(find.textContaining('× 6-8'), findsNothing);
    });

    testWidgets('the cardio finisher is minutes with one tick', (tester) async {
      _viewport(tester);
      await tester.pumpWidget(_wrap(DayWorkoutSessionPage(
        dayName: 'Monday',
        workouts: [_model('Stationary Bike', sets: 1, reps: 10, planReps: '10 min')],
      )));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('session_timed_row_0')), findsOneWidget);
      expect(find.text('10 min'), findsOneWidget);
      // No weight, reps, target or add-set controls.
      expect(find.text('REPS'), findsNothing);
      expect(find.textContaining('Target:'), findsNothing);
      expect(find.byKey(const Key('session_add_set_0')), findsNothing);

      await tester.tap(find.byKey(const Key('session_timed_more_0')));
      await tester.pump();
      expect(find.text('11 min'), findsOneWidget);

      await tester.tap(find.byKey(const Key('session_timed_done_0')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('1/1'), findsWidgets);
    });

    testWidgets('older fat-loss plans (1 set of cardio, no reps text) are timed',
        (tester) async {
      _viewport(tester);
      await tester.pumpWidget(_wrap(DayWorkoutSessionPage(
        dayName: 'Monday',
        workouts: [_model('Stationary Bike', sets: 1, reps: 10)],
      )));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('session_timed_row_0')), findsOneWidget);
    });
  });
}
