import 'package:fitness_app/presentation/auth/pages/plan_ready_screen.dart';
import 'package:fitness_app/presentation/auth/pages/profile_setup_flow.dart';
import 'package:fitness_app/utils/managers/string_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/utils/units.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void _viewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _app(ProfileSetupFlow flow, {required void Function(PlanReadyArgs) onPlan}) {
  final router = GoRouter(
    initialLocation: '/setup',
    routes: [
      GoRoute(path: '/setup', builder: (_, __) => flow),
      GoRoute(
        path: Routes.planReadyRoute,
        builder: (_, state) {
          onPlan(state.extra as PlanReadyArgs);
          return const Scaffold(body: Text('PLAN_READY'));
        },
      ),
    ],
  );
  return ScreenUtilInit(
    designSize: const Size(430, 932),
    minTextAdapt: true,
    builder: (context, _) => MaterialApp.router(routerConfig: router),
  );
}

Future<void> _continue(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('profile_setup_continue')));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() => Units.setForTesting(false));

  testWidgets('walks the 7 steps and saves the same values as before',
      (tester) async {
    _viewport(tester);
    ProfileAnswers? saved;
    PlanReadyArgs? plan;
    await tester.pumpWidget(_app(
      ProfileSetupFlow(onSave: (a) async => saved = a),
      onPlan: (p) => plan = p,
    ));
    await tester.pump(const Duration(milliseconds: 500));

    // 1. Name: Continue waits for a first name.
    expect(find.text('1 of 7'), findsOneWidget);
    expect(find.text("What's your name?"), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile_setup_continue')));
    await tester.pump();
    expect(find.text('1 of 7'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile_setup_name')), 'Asha');
    await tester.pump();
    await _continue(tester);

    // 2. Gender: picking moves on by itself.
    expect(find.text('2 of 7'), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile_setup_gender_female')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 500));

    // 3. Age (default 25), 4. Height (170 cm), 5. Weight (70 kg).
    expect(find.text('3 of 7'), findsOneWidget);
    await _continue(tester);
    expect(find.text('4 of 7'), findsOneWidget);
    expect(find.byKey(const Key('profile_setup_height_figure')), findsOneWidget);
    expect(find.text('170'), findsWidgets);
    await _continue(tester);
    expect(find.text('5 of 7'), findsOneWidget);
    await _continue(tester);

    // 6. Goal (moves on by itself), 7. Activity.
    expect(find.text('6 of 7'), findsOneWidget);
    await tester.tap(find.byKey(Key('profile_setup_goal_${StringsManager.lose}')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('7 of 7'), findsOneWidget);
    expect(find.text('Build my plan'), findsOneWidget);
    await tester.tap(find.byKey(
        Key('profile_setup_activity_${StringsManager.activityModerateHint}')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('profile_setup_continue')));
    await tester.pump();
    expect(find.byKey(const Key('profile_setup_building')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.name, 'Asha');
    expect(saved!.gender, StringsManager.genderWomanHint); // "Female"
    expect(saved!.age, 25);
    expect(saved!.heightCm, 170);
    expect(saved!.weightKg, 70);
    expect(saved!.goal, StringsManager.lose); // "LOSE"
    expect(saved!.activity, StringsManager.activityModerateHint); // "MODERATE"
    expect(find.text('PLAN_READY'), findsOneWidget);
    expect(plan!.goal, StringsManager.lose);
  });

  testWidgets('a failed save stays on the last step with a message',
      (tester) async {
    _viewport(tester);
    var planOpened = false;
    await tester.pumpWidget(_app(
      ProfileSetupFlow(onSave: (_) async => throw Exception('offline')),
      onPlan: (_) => planOpened = true,
    ));
    await tester.pump(const Duration(milliseconds: 500));

    await tester.enterText(find.byKey(const Key('profile_setup_name')), 'Ravi');
    await tester.pump();
    await _continue(tester);
    await tester.tap(find.byKey(const Key('profile_setup_gender_male')));
    await tester.pump(const Duration(milliseconds: 800));
    await _continue(tester); // age
    await _continue(tester); // height
    await _continue(tester); // weight
    await tester.tap(find.byKey(Key('profile_setup_goal_${StringsManager.gain}')));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.byKey(
        Key('profile_setup_activity_${StringsManager.activityLowHint}')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('profile_setup_continue')));
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 400));

    expect(planOpened, isFalse);
    expect(find.textContaining("Couldn't save your details"), findsOneWidget);
    expect(find.text('7 of 7'), findsOneWidget);
  });

  testWidgets('back goes to the previous step', (tester) async {
    _viewport(tester);
    await tester.pumpWidget(_app(
      ProfileSetupFlow(onSave: (_) async {}),
      onPlan: (_) {},
    ));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byKey(const Key('profile_setup_name')), 'Asha');
    await tester.pump();
    await _continue(tester);
    expect(find.text('2 of 7'), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile_setup_back')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('1 of 7'), findsOneWidget);
  });
}
