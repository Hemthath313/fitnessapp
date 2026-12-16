import 'dart:async';

import 'package:fitness_app/presentation/consumption/providers/consumption_provider.dart';
import 'package:fitness_app/presentation/diet_nutrition/nutrition_targets.dart';
import 'package:fitness_app/presentation/diet_nutrition/widgets/pro_feature_gate.dart';
import 'package:fitness_app/presentation/diet_nutrition/widgets/todays_food_log_card.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/utils/managers/app_font.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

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

  /// A guided programme's day-by-day plan wins; otherwise the plan for the
  /// user's goal (GAIN / LOSE / MAINTAIN).
  static TodaysMealPlan resolve({
    required bool hasActiveProgramme,
    String? programmeTitle,
    String? goal,
  }) {
    if (hasActiveProgramme) {
      return TodaysMealPlan(
        title: "Today's programme meals",
        subtitle: (programmeTitle == null || programmeTitle.isEmpty)
            ? 'Your day-by-day meal plan, with swaps and portions.'
            : '$programmeTitle: your day-by-day meals, with swaps and portions.',
        route: Routes.transformationNutritionRoute,
      );
    }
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
          subtitle: 'Set your goal in Edit Profile to get a meal plan.',
          route: Routes.editProfileRoute,
        );
    }
  }
}

/// "Meals today": the one place for food. Today's total against the target,
/// today's meal plan (programme or goal plan) and today's food log with one
/// "Log a meal" form. Every meal button in the app opens this screen.
///
/// Product rule: meal logging and tracking is Pro-only, so it is gated.
class MealsTodayScreen extends StatefulWidget {
  const MealsTodayScreen({super.key});

  @override
  State<MealsTodayScreen> createState() => _MealsTodayScreenState();
}

class _MealsTodayScreenState extends State<MealsTodayScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_refresh()));
  }

  /// Pulls the latest log and plan ticks (they can change on other screens).
  Future<void> _refresh() async {
    final consumption = _maybe<ConsumptionProvider>(context);
    if (consumption == null) return;
    try {
      await consumption.fetchAndSetMeals();
      await consumption.getConsumedCalories();
    } catch (e) {
      debugPrint('Meals today: refresh failed: $e');
    }
  }

  static T? _maybe<T>(BuildContext context, {bool listen = false}) {
    try {
      return Provider.of<T?>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProFeatureGate(
      child: Scaffold(
        backgroundColor: ColorManager.background,
        appBar: AppBar(
          backgroundColor: ColorManager.background,
          elevation: 0,
          iconTheme: IconThemeData(color: ColorManager.textPrimary),
          title: Text(
            'Meals today',
            style: TextStyle(
              color: ColorManager.textPrimary,
              fontSize: AppType.headline,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: const [
              _TotalsCard(),
              SizedBox(height: 12),
              _PlanCard(),
              SizedBox(height: 12),
              TodaysFoodLogCard(),
            ],
          ),
        ),
      ),
    );
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
      color: ColorManager.surface,
      boxShadow: ColorManager.cardShadow,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(color: ColorManager.divider),
    );

/// Today's calories against the target: plan meals ticked off plus meals
/// logged by hand (the same number as the Home calorie ring).
class _TotalsCard extends StatelessWidget {
  const _TotalsCard();

  @override
  Widget build(BuildContext context) {
    final consumption = _MealsTodayScreenState._maybe<ConsumptionProvider>(
        context,
        listen: true);
    final home = _MealsTodayScreenState._maybe<HomeProvider>(context, listen: true);
    final eaten = consumption?.consumedCalories ?? 0;
    final logged = consumption?.manualCaloriesToday.round() ?? 0;
    final fromPlan = (eaten - logged).clamp(0, eaten);

    int target = 0;
    if (home != null) {
      try {
        target = NutritionTargets.forUser(context, home.userData).calories;
      } catch (_) {
        target = 0;
      }
    }
    final progress = target > 0 ? (eaten / target).clamp(0.0, 1.0) : 0.0;
    final left = target - eaten;

    return Container(
      key: const Key('meals_today_totals'),
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            target > 0 ? '$eaten / $target kcal' : '$eaten kcal',
            style: TextStyle(
              color: ColorManager.textPrimary,
              fontSize: AppType.display,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            target <= 0
                ? 'Set up your profile to see a daily target.'
                : left >= 0
                    ? '$left kcal left today'
                    : '${-left} kcal over today\'s target',
            style: TextStyle(color: ColorManager.textSecondary, fontSize: AppType.small),
          ),
          if (target > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: ColorManager.divider,
                color: left >= 0 ? ColorManager.primary : ColorManager.warning,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'From your plan: $fromPlan kcal  ·  Logged: $logged kcal',
            key: const Key('meals_today_breakdown'),
            style: TextStyle(color: ColorManager.textTertiary, fontSize: AppType.caption),
          ),
        ],
      ),
    );
  }
}

/// Today's meal plan: the programme's day plan or the goal plan.
class _PlanCard extends StatelessWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context) {
    final transformation = _MealsTodayScreenState._maybe<TransformationProvider>(
        context,
        listen: true);
    final home = _MealsTodayScreenState._maybe<HomeProvider>(context, listen: true);
    final plan = TodaysMealPlan.resolve(
      hasActiveProgramme: transformation?.hasActiveTransformation ?? false,
      programmeTitle: transformation?.activeTransformation?.planTitle,
      goal: home?.userData['goal']?.toString(),
    );
    final route = plan.route;

    return Container(
      key: const Key('meals_today_plan'),
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Icon(Icons.restaurant_menu_rounded, color: ColorManager.primaryText),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.title,
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: AppType.bodyLarge,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  plan.subtitle,
                  style: TextStyle(color: ColorManager.textSecondary, fontSize: AppType.small),
                ),
              ],
            ),
          ),
          if (route != null)
            TextButton(
              key: const Key('meals_today_open_plan'),
              onPressed: () => context.push(route).then((_) {
                // Ticks made on the plan screen change today's total.
                if (!context.mounted) return;
                final consumption =
                    _MealsTodayScreenState._maybe<ConsumptionProvider>(context);
                unawaited(consumption?.getConsumedCalories());
              }),
              child: Text(route == Routes.editProfileRoute ? 'Set goal' : 'Open'),
            ),
        ],
      ),
    );
  }
}

/// Entry card into [MealsTodayScreen] for screens that talk about food
/// (Nutrition Hub). Pro only, like meal logging itself.
class MealsTodayEntryCard extends StatelessWidget {
  const MealsTodayEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const Key('meals_today_entry_card'),
      borderRadius: BorderRadius.circular(AppRadius.card),
      onTap: () => context.push(Routes.mealsTodayRoute),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Icon(Icons.restaurant_rounded, color: ColorManager.primaryText),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Meals today',
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontSize: AppType.bodyLarge,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Log food, tick off your plan and see today's total.",
                    style: TextStyle(color: ColorManager.textSecondary, fontSize: AppType.small),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: ColorManager.textTertiary),
          ],
        ),
      ),
    );
  }
}
