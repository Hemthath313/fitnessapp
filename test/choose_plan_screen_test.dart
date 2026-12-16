import 'package:fitness_app/model/workout_model.dart';
import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/workouts/pages/choose_plan_screen.dart';
import 'package:fitness_app/presentation/workouts/providers/workout_provider.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSub extends ChangeNotifier implements SubscriptionProvider {
  _FakeSub({this.premium = false});
  final bool premium;
  @override
  bool get isPremium => premium;
  @override
  bool get isLoading => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app({
  required WorkoutProvider workout,
  required StatisticsProvider stats,
  bool premium = false,
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, __) => const Scaffold(body: Text('HOME'))),
      GoRoute(path: Routes.choosePlanRoute, builder: (_, __) => const ChoosePlanScreen()),
      GoRoute(
          path: Routes.workoutGeneratorRoute,
          builder: (_, __) => const Scaffold(body: Text('GENERATOR'))),
      GoRoute(
          path: Routes.transformationPlansRoute,
          builder: (_, __) => const Scaffold(body: Text('PROGRAMMES'))),
      GoRoute(
          path: Routes.premiumScreen,
          builder: (_, __) => const Scaffold(body: Text('PAYWALL'))),
      GoRoute(
          path: Routes.workoutSplitsRoute,
          builder: (_, __) => const Scaffold(body: Text('SPLITS'))),
    ],
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<WorkoutProvider>.value(value: workout),
      ChangeNotifierProvider<StatisticsProvider>.value(value: stats),
      ChangeNotifierProvider<SubscriptionProvider>.value(value: _FakeSub(premium: premium)),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void _viewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows the four ways to get a plan with Free/Pro badges', (tester) async {
    _viewport(tester);
    final workout = WorkoutProvider()..setAllWorkoutsForTesting(const []);
    await tester.pumpWidget(_app(workout: workout, stats: StatisticsProvider()));
    GoRouter.of(tester.element(find.text('HOME'))).push(Routes.choosePlanRoute);
    await tester.pumpAndSettle();

    expect(find.text('Choose your plan'), findsOneWidget);
    expect(find.text('Free starter plan'), findsOneWidget);
    expect(find.text('Build your own'), findsOneWidget);
    expect(find.text('A proven split'), findsOneWidget);
    expect(find.text('A guided programme'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('Pro'), findsNWidgets(3));
  });

  testWidgets('Pro members see no badges and go straight to splits', (tester) async {
    _viewport(tester);
    final workout = WorkoutProvider()..setAllWorkoutsForTesting(const []);
    await tester.pumpWidget(
        _app(workout: workout, stats: StatisticsProvider(), premium: true));
    GoRouter.of(tester.element(find.text('HOME'))).push(Routes.choosePlanRoute);
    await tester.pumpAndSettle();

    expect(find.text('Free'), findsNothing);
    expect(find.text('Pro'), findsNothing);
    await tester.tap(find.text('See splits'));
    await tester.pumpAndSettle();
    expect(find.text('SPLITS'), findsOneWidget);
  });

  testWidgets('starting the free plan over an existing plan asks first and replaces it',
      (tester) async {
    _viewport(tester);
    final now = DateTime(2026, 3, 18, 9);
    final workout = WorkoutProvider()
      ..setNowProviderForTesting(() => now)
      ..setAllWorkoutsForTesting([
        WorkoutModel(id: 't', name: '[Tuesday] Old Press', repNumber: 8, setNumber: 3, dateTime: now),
      ]);
    final stats = StatisticsProvider();
    await tester.pumpWidget(_app(workout: workout, stats: stats));
    GoRouter.of(tester.element(find.text('HOME'))).push(Routes.choosePlanRoute);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start free plan'));
    await tester.pumpAndSettle();
    expect(find.text('Replace your current plan?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('choose_plan_confirm_replace')));
    await tester.pumpAndSettle();

    expect(workout.groupedSplitWorkouts.keys.toSet(),
        equals({'Monday', 'Wednesday', 'Friday'}));
    expect(stats.scheduledDayNames, equals(['Monday', 'Wednesday', 'Friday']));
    expect(find.text('HOME'), findsOneWidget);
  });
}
