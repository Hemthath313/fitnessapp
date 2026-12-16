import 'package:fitness_app/presentation/diet_nutrition/meals_today_screen.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TodaysMealPlan.resolve', () {
    test('an active programme wins over the goal plan', () {
      final plan = TodaysMealPlan.resolve(
        hasActiveProgramme: true,
        programmeTitle: '60-Day Fat Loss',
        goal: 'GAIN',
      );
      expect(plan.route, Routes.transformationNutritionRoute);
      expect(plan.subtitle, contains('60-Day Fat Loss'));
    });

    test('goal plans', () {
      expect(TodaysMealPlan.resolve(hasActiveProgramme: false, goal: 'GAIN').route,
          Routes.bulkingDietRoute);
      expect(TodaysMealPlan.resolve(hasActiveProgramme: false, goal: 'lose').route,
          Routes.cuttingDietRoute);
      expect(TodaysMealPlan.resolve(hasActiveProgramme: false, goal: 'MAINTAIN').route,
          Routes.maintainDietRoute);
    });

    test('no goal asks the user to set one', () {
      final plan = TodaysMealPlan.resolve(hasActiveProgramme: false, goal: null);
      expect(plan.title, 'No meal plan yet');
      expect(plan.route, Routes.editProfileRoute);
    });
  });
}
