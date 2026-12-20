import 'package:fitness_app/presentation/consumption/providers/consumption_provider.dart';
import 'package:fitness_app/presentation/diet_nutrition/diet_plan_screen.dart';
import 'package:fitness_app/presentation/diet_nutrition/goal_meal_plan_store.dart';
import 'package:fitness_app/presentation/diet_nutrition/meals_today_screen.dart';
import 'package:fitness_app/presentation/diet_nutrition/nutrition_targets.dart';
import 'package:fitness_app/presentation/diet_nutrition/widgets/todays_food_log_card.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/models/transformation_meal_plan_model.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/presentation/widgets/icon_badge.dart';
import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// "Meals today" on the Food screen: the one place to log food.
///
/// Today's plan meals (the programme's day, or the goal plan) with a tick
/// each, then anything else logged by hand ("Other food") and "Add food".
/// Every tick and entry counts toward the calories card above.
///
/// Meal tracking is Pro-only: free users see one row that explains it.
class TodaysMealsSection extends StatefulWidget {
  const TodaysMealsSection({super.key});

  @override
  State<TodaysMealsSection> createState() => _TodaysMealsSectionState();
}

class _TodaysMealsSectionState extends State<TodaysMealsSection> {
  List<Map<String, dynamic>> _goalMeals = const [];
  DietPlanConfig? _goalPlan;
  String? _loadedFor; // goal the meals were loaded for
  bool _loading = false;
  bool _busy = false;
  final Map<String, bool> _optimisticTicks = {};
  final Set<String> _busyKeys = {};
  final Set<String> _open = {};

  static T? _maybe<T>(BuildContext context, {bool listen = true}) {
    try {
      return Provider.of<T?>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshLog());
  }

  /// Latest food log and plan ticks (they can change on other screens).
  Future<void> _refreshLog() async {
    final consumption = _maybe<ConsumptionProvider>(context, listen: false);
    if (consumption == null) return;
    try {
      await consumption.fetchAndSetMeals();
      await consumption.getConsumedCalories();
    } catch (e) {
      debugPrint('Meals today: refresh failed: $e');
    }
  }

  Future<void> _loadGoalPlan(String goal) async {
    final plan = GoalMealPlanStore.configForGoal(goal);
    _loadedFor = goal;
    if (plan == null) {
      setState(() {
        _goalPlan = null;
        _goalMeals = const [];
      });
      return;
    }
    setState(() => _loading = true);
    final meals = await GoalMealPlanStore.loadToday(plan);
    if (!mounted) return;
    setState(() {
      _goalPlan = plan;
      _goalMeals = meals;
      _loading = false;
    });
  }

  Future<void> _toggleGoalMeal(int i) async {
    if (_busy) return;
    final home = _maybe<HomeProvider>(context, listen: false);
    final consumption = _maybe<ConsumptionProvider>(context, listen: false);
    final targets = NutritionTargets.forUser(
        context, home?.userData ?? const <String, dynamic>{});
    final was = _goalMeals[i]['isCompleted'] == true;
    Haptics.light();
    setState(() {
      _busy = true;
      _goalMeals[i]['isCompleted'] = !was;
    });
    try {
      await GoalMealPlanStore.saveToday(_goalMeals, targets);
      await consumption?.getConsumedCalories();
    } catch (e) {
      debugPrint('Meals today: could not save tick: $e');
      if (mounted) {
        setState(() => _goalMeals[i]['isCompleted'] = was);
        _sorry();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleProgrammeMeal(TransformationProvider tp,
      ConsumptionProvider consumption, TransformationMeal meal, int day,
      bool done) async {
    final key = 'day_${day}_meal_${meal.id}';
    if (_busyKeys.contains(key)) return;
    Haptics.light();
    setState(() {
      _optimisticTicks[key] = !done;
      _busyKeys.add(key);
    });
    try {
      if (done) {
        await tp.unlogMealToday(
            consumption: consumption, meal: meal, dayNumber: day);
      } else {
        await tp.logMealToConsumptionTracker(
            context: context, meal: meal, dayNumber: day);
      }
    } catch (e) {
      debugPrint('Meals today: could not log programme meal: $e');
      if (mounted) _sorry();
    } finally {
      if (mounted) {
        setState(() {
          _optimisticTicks.remove(key);
          _busyKeys.remove(key);
        });
      }
    }
  }

  void _sorry() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
          content: Text("Couldn't save that. Check your connection and try again.")));
  }

  @override
  Widget build(BuildContext context) {
    final sub = _maybe<SubscriptionProvider>(context);
    final isPro = sub == null || sub.isPremium;
    if (!isPro) return _locked();

    final home = _maybe<HomeProvider>(context);
    final tp = _maybe<TransformationProvider>(context);
    final consumption = _maybe<ConsumptionProvider>(context);
    final goal = (home?.userData['goal'] ?? '').toString();
    // Option A: unified meal tracking — every user uses the single goal plan
    // (Bulking / Cutting / Maintain) + manual food log.
    const bool programme = false;

    // Goal plan loads once per goal (and again if the goal changes).
    if (!programme && _loadedFor != goal && !_loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _loadedFor != goal) _loadGoalPlan(goal);
      });
    }

    final planInfo = TodaysMealPlan.resolve(
      hasActiveProgramme: programme,
      programmeTitle: tp?.activeTransformation?.planTitle,
      goal: goal,
    );

    final List<Widget> rows = [];
    if (programme && consumption != null) {
      final t = tp!;
      final day = t.activeTransformation!.currentDay;
      final plan = t.getMealPlanForDay(day);
      for (final meal in plan?.meals ?? const <TransformationMeal>[]) {
        final key = 'day_${day}_meal_${meal.id}';
        final done = _optimisticTicks[key] ??
            (t.isMealLoggedToday(key) ||
                consumption.todaysMeals.any((m) =>
                    m.title ==
                    TransformationProvider.loggedMealTitle(meal.name)));
        rows.add(_mealRow(
          id: key,
          name: meal.name,
          kcal: meal.totalCalories.round(),
          foods: [
            for (final f in meal.foods)
              '${f.name} · ${_qty(f.quantity)} ${f.unit}',
          ],
          done: done,
          onTick: () =>
              _toggleProgrammeMeal(t, consumption, meal, day, done),
        ));
      }
    } else if (_goalPlan != null) {
      for (var i = 0; i < _goalMeals.length; i++) {
        final m = _goalMeals[i];
        rows.add(_mealRow(
          id: 'goal_$i',
          name: (m['name'] ?? '').toString(),
          kcal: (m['calories'] as num?)?.round() ?? 0,
          foods: [for (final f in (m['foods'] as List? ?? const [])) '$f'],
          done: m['isCompleted'] == true,
          onTick: () => _toggleGoalMeal(i),
        ));
      }
    }

    final hasPlan = programme || _goalPlan != null;
    return Column(
      key: const Key('food_meals_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Meals today',
                style: TextStyle(
                  color: ColorManager.textSecondary,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (hasPlan && planInfo.route != null)
              InkWell(
                key: const Key('food_meals_full_plan'),
                onTap: () async {
                  await context.push(planInfo.route!);
                  // Swaps or added meals there show here too.
                  if (mounted) setState(() => _loadedFor = null);
                },
                borderRadius: BorderRadius.circular(6.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Full plan',
                          style: TextStyle(
                              color: ColorManager.primaryText,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600)),
                      Icon(Icons.chevron_right_rounded,
                          size: 16.sp, color: ColorManager.primaryText),
                    ],
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: 8.h),
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(12.w, 6.h, 12.w, 6.h),
          decoration: BoxDecoration(
            color: ColorManager.surface,
            boxShadow: ColorManager.cardShadow,
            borderRadius: BorderRadius.circular(AppRadius.card.r),
            border: Border.all(color: ColorManager.divider),
          ),
          child: _loading
              ? Padding(
                  padding: EdgeInsets.symmetric(vertical: 20.h),
                  child: const Center(child: CircularProgressIndicator()),
                )
              : rows.isEmpty
                  ? _noPlan(planInfo)
                  : Column(
                      children: [
                        for (var i = 0; i < rows.length; i++) ...[
                          if (i > 0)
                            Divider(height: 1, color: ColorManager.divider),
                          rows[i],
                        ],
                      ],
                    ),
        ),
        SizedBox(height: 12.h),
        // Anything else eaten today, plus "Add food".
        const TodaysFoodLogCard(
          title: 'Other food',
          addLabel: 'Add food',
          hideProgrammeMeals: true,
        ),
      ],
    );
  }

  static String _qty(double q) =>
      q == q.roundToDouble() ? q.toStringAsFixed(0) : q.toStringAsFixed(1);

  Widget _mealRow({
    required String id,
    required String name,
    required int kcal,
    required List<String> foods,
    required bool done,
    required VoidCallback onTick,
  }) {
    final open = _open.contains(id);
    return InkWell(
      key: Key('food_meal_$id'),
      onTap: foods.isEmpty
          ? null
          : () => setState(() => open ? _open.remove(id) : _open.add(id)),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                InkWell(
                  key: Key('food_meal_tick_$id'),
                  onTap: _busy ? null : onTick,
                  customBorder: const CircleBorder(),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 28.w,
                    height: 28.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? ColorManager.success : Colors.transparent,
                      border: Border.all(
                        color: done ? ColorManager.success : ColorManager.textTertiary,
                        width: 1.5,
                      ),
                    ),
                    child: done
                        ? Icon(Icons.check_rounded, size: 18.sp, color: Colors.white)
                        : null,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          color: done
                              ? ColorManager.textSecondary
                              : ColorManager.textPrimary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (foods.isNotEmpty && !open)
                        Text(
                          foods.length == 1
                              ? foods.first
                              : '${foods.first} +${foods.length - 1} more',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: ColorManager.textTertiary, fontSize: 12.sp),
                        ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  '$kcal kcal',
                  style: TextStyle(
                    color: ColorManager.textSecondary,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.topCenter,
              child: open
                  ? Padding(
                      padding: EdgeInsets.only(left: 40.w, top: 6.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final f in foods)
                            Padding(
                              padding: EdgeInsets.only(bottom: 3.h),
                              child: Text('• $f',
                                  style: TextStyle(
                                      color: ColorManager.textSecondary,
                                      fontSize: 12.sp)),
                            ),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noPlan(TodaysMealPlan info) {
    return Padding(
      key: const Key('food_meals_no_plan'),
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Row(
        children: [
          const IconBadge(icon: Icons.restaurant_menu_rounded, size: 36),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'Set your goal to get a daily meal plan you can tick off.',
              style: TextStyle(color: ColorManager.textSecondary, fontSize: 13.sp),
            ),
          ),
          if (info.route != null)
            TextButton(
              onPressed: () => context.push(info.route!),
              child: Text('Set goal',
                  style: TextStyle(
                      color: ColorManager.primaryText,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  /// Free users: one quiet row, no locked form.
  Widget _locked() {
    return Material(
      key: const Key('food_meals_locked'),
      color: ColorManager.surface,
      borderRadius: BorderRadius.circular(AppRadius.card.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        onTap: () => context.push(Routes.premiumScreen),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              IconBadge(
                  icon: Icons.restaurant_menu_rounded,
                  color: ColorManager.calorieText,
                  size: 40),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Track your meals',
                        style: TextStyle(
                            color: ColorManager.textPrimary,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600)),
                    SizedBox(height: 2.h),
                    Text('Tick off your meal plan and log food with Pro',
                        style: TextStyle(
                            color: ColorManager.textTertiary, fontSize: 12.sp)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: ColorManager.textTertiary, size: 20.sp),
            ],
          ),
        ),
      ),
    );
  }
}
