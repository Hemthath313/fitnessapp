import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:fitness_app/utils/router/router.dart';

import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/custom_workouts/day_workout_session_page.dart';

class QuickActionsWidget extends StatelessWidget {
  const QuickActionsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    // Water logging lives on the Today's Snapshot water card, so it is not
    // repeated here.
    // Meal logging is Pro-only (PRODUCT_RULES.md): free users get an honest
    // "Nutrition" tile (the hub's info and estimator) instead of "Log meal".
    SubscriptionProvider? sub;
    try {
      sub = Provider.of<SubscriptionProvider?>(context);
    } on ProviderNotFoundException {
      sub = null;
    }
    final canLogMeals = sub == null || sub.isPremium;

    return Selector<StatisticsProvider, bool>(
      selector: (_, stats) => stats.hasWorkoutToday,
      builder: (context, workoutDoneToday, _) {
        final List<Map<String, dynamic>> actions = [
          {
            'icon': Icons.play_arrow_rounded,
            'label': 'Start workout',
            'isPrimary': true,
            'isCompleted': false,
            'accent': ColorManager.primary,
            'accentText': ColorManager.primaryText,
            // Live, from scratch: rest timer, tick sets, add exercises.
            'onTap': () => DayWorkoutSessionPage.startQuickWorkout(context),
          },
          {
            'icon': Icons.restaurant_menu_rounded,
            'label': canLogMeals ? 'Log meal' : 'Nutrition',
            'alias': 'Diet plans',
            'isCompleted': false,
            'accent': ColorManager.calorie,
            'accentText': ColorManager.calorieText,
            // Pro: one place for food ("Meals today" shows the programme
            // or goal plan itself). Free: the Nutrition Hub.
            'onTap': () => context.push(
                canLogMeals ? Routes.mealsTodayRoute : Routes.dietRoute),
          },
          {
            'icon': Icons.fitness_center_rounded,
            'label': 'Log past workout',
            'isCompleted': workoutDoneToday,
            'accent': ColorManager.primary,
            'accentText': ColorManager.primaryText,
            // The form: today or an earlier date, several exercises.
            'onTap': () => context.push(Routes.workoutLogRoute),
          },
          {
            'icon': Icons.auto_awesome_rounded,
            'label': 'Workout plans',
            'alias': 'Routine builder',
            'isCompleted': false,
            'accent': ColorManager.success,
            'accentText': ColorManager.successText,
            // Starter, builder, splits and programmes in one place.
            'onTap': () => context.push(Routes.choosePlanRoute),
          },
        ];

        return Padding(
          padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 6.h),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) SizedBox(width: 8.w),
                  Expanded(child: _buildActionTile(context, actions[i])),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  /// One quick-action tile: high-contrast monochrome CTA for Start workout, soft borderless cards for others.
  Widget _buildActionTile(BuildContext context, Map<String, dynamic> act) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isPrimary = act['isPrimary'] as bool? ?? false;
    final bool isCompleted = act['isCompleted'] as bool? ?? false;
    final String? alias = act['alias'] as String?;
    final String label = act['label'] as String;
    final Color accent = act['accent'] as Color? ?? ColorManager.primary;
    final Color accentText = act['accentText'] as Color? ?? ColorManager.primaryText;
    final radius = BorderRadius.circular(AppRadius.tile.r);
    final Color primaryFg = ColorManager.onMint;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            // Flat fills only: the action colour for Start, a card for the rest.
            color: isPrimary ? ColorManager.primary : ColorManager.surface,
            boxShadow: isPrimary
                ? (isDark ? const [] : ColorManager.cardShadow)
                : ColorManager.cardShadow,
          ),
          child: InkWell(
            onTap: act['onTap'] as VoidCallback,
            borderRadius: radius,
            child: Container(
              constraints: BoxConstraints(minHeight: 70.h),
              padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 4.w),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 34.w,
                            height: 34.w,
                            decoration: BoxDecoration(
                              color: isPrimary
                                  ? (isDark
                                      ? Colors.black.withValues(alpha: 0.08)
                                      : Colors.white.withValues(alpha: 0.14))
                                  : accent.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isCompleted
                                    ? ColorManager.success
                                    : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              act['icon'] as IconData,
                              color: isPrimary ? primaryFg : accentText,
                              size: isPrimary ? 20.sp : 18.sp,
                            ),
                          ),
                          if (isCompleted)
                            Positioned(
                              top: -2,
                              right: -2,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: ColorManager.success,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 9.sp,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isPrimary ? primaryFg : ColorManager.textPrimary,
                          fontSize: 11.sp,
                          height: 1.15,
                          fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (alias != null)
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0.0,
                        child: Center(
                          child: Text(
                            alias,
                            style: TextStyle(fontSize: 12.sp),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
