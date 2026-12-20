import 'package:fitness_app/utils/router/router.dart';

// "Meals today" used to be its own screen. It now lives on the Food screen
// (lib/presentation/diet_nutrition/widgets/todays_meals_section.dart), the
// one place to log food; Routes.mealsTodayRoute opens the Food screen.
// What is left here decides which meal plan applies today.

/// Which meal plan applies to the user today.
class TodaysMealPlan {
  const TodaysMealPlan({
    required this.title,
    required this.subtitle,
    this.route,
  });

  final String title;
  final String subtitle;

  /// Screen that shows the plan; null when no plan can be shown yet.
  final String? route;

  /// Option A: unified meal tracking — every user (including active programme
  /// users) uses the single goal-based meal plan (GAIN / LOSE / MAINTAIN).
  static TodaysMealPlan resolve({
    required bool hasActiveProgramme,
    String? programmeTitle,
    String? goal,
  }) {
    switch ((goal ?? '').toUpperCase()) {
      case 'GAIN':
        return const TodaysMealPlan(
          title: 'Bulking meal plan',
          subtitle: 'Tick off meals as you eat them.',
          route: Routes.bulkingDietRoute,
        );
      case 'LOSE':
        return const TodaysMealPlan(
          title: 'Cutting meal plan',
          subtitle: 'Tick off meals as you eat them.',
          route: Routes.cuttingDietRoute,
        );
      case 'MAINTAIN':
        return const TodaysMealPlan(
          title: 'Maintenance meal plan',
          subtitle: 'Tick off meals as you eat them.',
          route: Routes.maintainDietRoute,
        );
      default:
        return const TodaysMealPlan(
          title: 'No meal plan yet',
          subtitle: 'Set your goal in edit profile to get a meal plan.',
          route: Routes.editProfileRoute,
        );
    }
  }
}
