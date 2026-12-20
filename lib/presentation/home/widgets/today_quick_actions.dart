import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Today's quick actions: log anything in one tap.
///
/// Four round icon buttons in one row (not cards): Water, Meal, Weight and
/// Past workout. Starting a workout is the hero's job, so it isn't repeated.
class TodayQuickActions extends StatelessWidget {
  const TodayQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    SubscriptionProvider? sub;
    try {
      sub = Provider.of<SubscriptionProvider?>(context);
    } on ProviderNotFoundException {
      sub = null;
    }
    // Meal logging is Pro-only (PRODUCT_RULES.md): free users get the
    // nutrition screen with their calorie target instead of a locked form.
    final canLogMeals = sub == null || sub.isPremium;

    final actions = <_QuickAction>[
      _QuickAction(
        key: const Key('today_action_water'),
        icon: Icons.water_drop_rounded,
        label: 'Water',
        color: ColorManager.waterText,
        onTap: () => context.push(Routes.foodRoute),
      ),
      _QuickAction(
        key: const Key('today_action_meal'),
        icon: Icons.restaurant_rounded,
        label: 'Meal',
        color: ColorManager.calorieText,
        // Pro: straight to logging. Free: the Food screen (target, macros,
        // water); meal logging is Pro-only.
        onTap: () => context.push(
            canLogMeals ? Routes.mealsTodayRoute : Routes.foodRoute),
      ),
      _QuickAction(
        key: const Key('today_action_weight'),
        icon: Icons.monitor_weight_rounded,
        label: 'Weight',
        color: ColorManager.primaryText,
        onTap: () => context.push(Routes.changeWeightRoute),
      ),
      _QuickAction(
        key: const Key('today_action_past_workout'),
        icon: Icons.history_rounded,
        label: 'Past workout',
        color: ColorManager.textSecondary,
        onTap: () => context.push(Routes.workoutLogRoute),
      ),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      child: Row(
        children: [for (final a in actions) Expanded(child: a)],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 6.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tinted circle in the action's own colour (cyan water,
              // orange meal, blue weight, grey history).
              Container(
                width: 48.w,
                height: 48.w,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22.sp),
              ),
              SizedBox(height: 6.h),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ColorManager.textSecondary,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
