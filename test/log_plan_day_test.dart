import 'package:fitness_app/model/workout_model.dart';
import 'package:fitness_app/presentation/workout_logs/workout_log_screen.dart';
import 'package:fitness_app/presentation/workouts/providers/workout_provider.dart';
import 'package:fitness_app/services/workout_log_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

WorkoutModel _plan(String day, String name, int sets, int reps) => WorkoutModel(
      id: '$day$name',
      name: '[$day] $name',
      repNumber: reps,
      setNumber: sets,
      dateTime: DateTime(2026, 1, 1),
    );

Future<WorkoutProvider> _open(WidgetTester tester, {String? planDay}) async {
  tester.view.physicalSize = const Size(430, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final now = DateTime.now();
  final wp = WorkoutProvider()..setNowProviderForTesting(() => now);
  wp.setAllWorkoutsForTesting([
    _plan('Monday', 'Barbell Bench Press', 3, 8),
    _plan('Monday', 'Military Press', 3, 10),
    _plan('Monday', 'Cable Rope Pushdown', 2, 12),
    _plan('Thursday', 'Classic Barbell Squat', 4, 6),
  ]);
  await tester.pumpWidget(ChangeNotifierProvider<WorkoutProvider>.value(
    value: wp,
    child: ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (context, _) => MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              key: const Key('open_log'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => WorkoutLogScreen(planDay: planDay),
              )),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.byKey(const Key('open_log')));
  await tester.pumpAndSettle();
  return wp;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WorkoutLogService.clearLastLogCache();
  });

  testWidgets('plan days are offered, with "Something else" picked by default',
      (tester) async {
    await _open(tester);
    expect(find.text('Which workout was it?'), findsOneWidget);
    expect(find.byKey(const Key('log_plan_day_monday')), findsOneWidget);
    expect(find.byKey(const Key('log_plan_day_thursday')), findsOneWidget);
    expect(find.byKey(const Key('log_plan_day_other')), findsOneWidget);
    // Free form is showing.
    expect(find.byKey(const Key('quick_log_weight_input_0')), findsOneWidget);
  });

  testWidgets('picking a plan day fills in its exercises', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('log_plan_day_monday')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('log_plan_row_0')), findsOneWidget);
    expect(find.byKey(const Key('log_plan_row_2')), findsOneWidget);
    expect(find.text('Barbell Bench Press'), findsOneWidget);
    expect(find.text('3 sets'), findsNWidgets(2));
    expect(find.text('2 sets'), findsOneWidget);
    expect(find.text('Save Monday workout'), findsOneWidget);
    // Free form is hidden.
    expect(find.byKey(const Key('quick_log_weight_input_0')), findsNothing);
  });

  testWidgets('saving a plan day saves its ticked exercises and ticks the day off',
      (tester) async {
    final wp = await _open(tester, planDay: 'Monday');
    // Skipped the pushdowns.
    await tester.tap(find.byKey(const Key('log_plan_include_2')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('log_plan_weight_0')), '60');
    await tester.ensureVisible(find.byKey(const Key('log_save_button')));
    await tester.tap(find.byKey(const Key('log_save_button')));
    await tester.pumpAndSettle();

    final session = WorkoutLogService.localSessionsForTesting.first;
    expect(session.dayName, 'Monday');
    expect(session.exercises.map((e) => e.exerciseName).toList(),
        ['Barbell Bench Press', 'Military Press']);
    expect(session.exercises.first.sets, hasLength(3));
    expect(session.status, 'partial');
    expect(wp.finishedWourkouts.any((w) => w.name == 'Monday'), isTrue);
  });
}
