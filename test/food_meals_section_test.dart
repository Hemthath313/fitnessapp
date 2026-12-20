import 'package:fitness_app/model/meal_model.dart';
import 'package:fitness_app/presentation/consumption/providers/consumption_provider.dart';
import 'package:fitness_app/presentation/diet_nutrition/diet_plan_screen.dart';
import 'package:fitness_app/presentation/diet_nutrition/goal_meal_plan_store.dart';
import 'package:fitness_app/presentation/diet_nutrition/widgets/todays_meals_section.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Sub extends SubscriptionProvider {
  _Sub(this._pro) : super(autoInitialize: false);
  final bool _pro;
  @override
  bool get isPremium => _pro;
}

Widget _wrap({
  required HomeProvider home,
  required ConsumptionProvider consumption,
  bool pro = true,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<HomeProvider>.value(value: home),
      ChangeNotifierProvider<ConsumptionProvider>.value(value: consumption),
      ChangeNotifierProvider<SubscriptionProvider?>.value(value: _Sub(pro)),
      ChangeNotifierProvider<TransformationProvider?>.value(
          value: TransformationProvider(autoLoad: false)),
    ],
    child: ScreenUtilInit(
      designSize: const Size(430, 932),
      builder: (context, _) => const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: TodaysMealsSection()),
        ),
      ),
    ),
  );
}

void _viewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GoalMealPlanStore.recordForTesting = null;
  });
  tearDown(() => GoalMealPlanStore.recordForTesting = null);

  test('goal decides the plan', () {
    expect(GoalMealPlanStore.configForGoal('GAIN'), DietPlanConfig.bulking);
    expect(GoalMealPlanStore.configForGoal('lose'), DietPlanConfig.cutting);
    expect(GoalMealPlanStore.configForGoal('MAINTAIN'), DietPlanConfig.maintain);
    expect(GoalMealPlanStore.configForGoal(''), isNull);
  });

  test('eaten totals come from ticked meals only', () {
    final e = GoalMealPlanStore.eaten([
      {'calories': 700, 'protein': 25, 'carbs': 100, 'fats': 20, 'isCompleted': true},
      {'calories': 300, 'protein': 10, 'carbs': 40, 'fats': 8, 'isCompleted': false},
    ]);
    expect(e.calories, 700);
    expect(e.protein, 25);
  });

  testWidgets(
      'Food shows today\'s plan meals with ticks, saved ticks restored, '
      'and other food below', (tester) async {
    _viewport(tester);
    GoalMealPlanStore.recordForTesting =
        (_) => {'completedMeals': ['Breakfast']};
    final home = HomeProvider()..userData['goal'] = 'GAIN';
    final consumption = ConsumptionProvider()
      ..setMealsForTesting([
        MealModel(
          id: 'm1',
          title: 'Protein bar',
          calories: 220,
          amount: 1,
          proteins: 20,
          fats: 8,
          carbs: 22,
          dateTime: DateTime.now(),
        ),
      ]);

    await tester.pumpWidget(_wrap(home: home, consumption: consumption));
    await tester.pumpAndSettle();

    expect(find.text('Meals today'), findsOneWidget);
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    // Breakfast was ticked earlier today: shown ticked.
    final tick = find.descendant(
        of: find.byKey(const Key('food_meal_tick_goal_0')),
        matching: find.byIcon(Icons.check_rounded));
    expect(tick, findsOneWidget);

    // Tap Lunch's tick: it becomes ticked.
    final lunchIndex = 2; // Breakfast, Mid-Morning Snack, Lunch, ...
    await tester.tap(find.byKey(Key('food_meal_tick_goal_$lunchIndex')));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byKey(Key('food_meal_tick_goal_$lunchIndex')),
            matching: find.byIcon(Icons.check_rounded)),
        findsOneWidget);

    // Other food logged by hand, with "Add food".
    expect(find.text('Other food'), findsOneWidget);
    expect(find.text('Protein bar'), findsOneWidget);
    expect(find.text('Add food'), findsOneWidget);
    expect(find.byKey(const Key('food_meals_full_plan')), findsOneWidget);
  });

  testWidgets('tapping a meal shows what is in it', (tester) async {
    _viewport(tester);
    final home = HomeProvider()..userData['goal'] = 'GAIN';
    await tester.pumpWidget(
        _wrap(home: home, consumption: ConsumptionProvider()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Peanut Butter'), findsNothing);
    await tester.tap(find.byKey(const Key('food_meal_goal_0')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Peanut Butter'), findsOneWidget);
  });

  testWidgets('no goal: asks to set one, other food still works',
      (tester) async {
    _viewport(tester);
    await tester.pumpWidget(
        _wrap(home: HomeProvider(), consumption: ConsumptionProvider()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('food_meals_no_plan')), findsOneWidget);
    expect(find.text('Add food'), findsOneWidget);
  });

  testWidgets('free users see one quiet row, no logging', (tester) async {
    _viewport(tester);
    final home = HomeProvider()..userData['goal'] = 'GAIN';
    await tester.pumpWidget(
        _wrap(home: home, consumption: ConsumptionProvider(), pro: false));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('food_meals_locked')), findsOneWidget);
    expect(find.text('Breakfast'), findsNothing);
    expect(find.text('Add food'), findsNothing);
  });
}
