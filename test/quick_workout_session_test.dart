import 'package:fitness_app/presentation/custom_workouts/day_workout_session_page.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'Quick workout uses readable light/dark text, proper title, and Browse muscles link',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const DayWorkoutSessionPage(
            dayName: DayWorkoutSessionPage.quickWorkoutName,
            workouts: [],
          ),
        ),
        GoRoute(
          path: Routes.bodypartsPage,
          builder: (_, __) => const Scaffold(body: Text('BODY_PARTS_DEST')),
        ),
      ],
    );

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, __) => MaterialApp.router(
          routerConfig: router,
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(0.75),
            ),
            child: widget!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Title reads "Quick workout" (not "Quick workout Routine") in textPrimary.
    expect(find.text('Quick workout'), findsOneWidget);
    expect(find.text('Quick workout Routine'), findsNothing);
    final titleText = tester.widget<Text>(find.text('Quick workout'));
    expect(titleText.style?.color, ColorManager.textPrimary);

    // Add exercise sheet opens with readable textPrimary colors & Browse muscles.
    expect(find.text('Add exercise'), findsWidgets);
    expect(find.byKey(const Key('session_browse_muscles_button')), findsOneWidget);
    final firstOption =
        tester.widget<ListTile>(find.byKey(const Key('session_add_exercise_option_0')));
    expect((firstOption.title as Text).style?.color, ColorManager.textPrimary);

    // Selecting an exercise adds it and shows it with readable textPrimary.
    await tester.tap(find.byKey(const Key('session_add_exercise_option_0')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('session_exercise_card_0')), findsOneWidget);
    expect(find.byKey(const Key('session_empty_quick_hint')), findsNothing);
  });

  testWidgets('Empty quick workout shows guidance card and Browse muscles CTA',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const DayWorkoutSessionPage(
            dayName: DayWorkoutSessionPage.quickWorkoutName,
            workouts: [],
          ),
        ),
        GoRoute(
          path: Routes.bodypartsPage,
          builder: (_, __) => const Scaffold(body: Text('BODY_PARTS_DEST')),
        ),
      ],
    );

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, __) => MaterialApp.router(
          routerConfig: router,
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(0.75),
            ),
            child: widget!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Dismiss the sheet without picking an exercise.
    await tester.tap(find.byKey(const Key('session_add_exercise_close')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('session_empty_quick_hint')), findsOneWidget);
    expect(find.text('Build your session as you go'), findsOneWidget);
    await tester.tap(find.byKey(const Key('session_empty_browse_muscles_button')));
    await tester.pumpAndSettle();

    expect(find.text('BODY_PARTS_DEST'), findsOneWidget);
  });
}
