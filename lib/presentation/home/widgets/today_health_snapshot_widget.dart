import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/presentation/consumption/providers/consumption_provider.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/utils/app_feedback.dart';
import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/presentation/home/widgets/fitness_data_widget.dart';
import 'package:fitness_app/utils/managers/app_font.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/presentation/widgets/icon_badge.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Compact Today's Health Snapshot for Option A (Focused Daily Companion).
///
/// Combines:
/// 1. Calories consumed vs valid calorie target (never BMR).
/// 2. Water consumed vs user's configured dynamic water goal.
class TodayHealthSnapshotWidget extends StatefulWidget {
  const TodayHealthSnapshotWidget({super.key});

  @override
  State<TodayHealthSnapshotWidget> createState() =>
      _TodayHealthSnapshotWidgetState();
}

class _TodayHealthSnapshotWidgetState extends State<TodayHealthSnapshotWidget> {
  late Future<Map<String, dynamic>> _userDataFuture;

  @override
  void initState() {
    super.initState();
    final homeProvider = Provider.of<HomeProvider>(context, listen: false);
    // Only hit Firestore when nothing is cached yet (the app bar does the
    // same); every edit screen refreshes the shared user data itself.
    _userDataFuture = homeProvider.userData.isNotEmpty
        ? Future<Map<String, dynamic>>.value(homeProvider.userData)
        : homeProvider.fetchUserData();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ConsumptionProvider>(
      builder: (context, consumptionProvider, _) {
        return FutureBuilder<Map<String, dynamic>>(
          future: _userDataFuture,
          builder: (context, snapshot) {
            final homeProvider =
                Provider.of<HomeProvider>(context, listen: false);
            final cachedData = homeProvider.userData;
            final effectiveData =
                (snapshot.hasData && snapshot.data!.isNotEmpty)
                    ? snapshot.data!
                    : (cachedData.isNotEmpty ? cachedData : <String, dynamic>{});

            final calorieInfo = FitnessDataWidget.resolveCalorieGoal(
              context: context,
              userData: effectiveData,
            );
            final hasTarget = calorieInfo.hasValidTarget;
            final targetCalories = calorieInfo.targetCalories ?? 0.0;
            final consumedCalories = consumptionProvider.consumedCalories;
            final caloriePercent = (hasTarget && targetCalories > 0
                    ? (consumedCalories / targetCalories)
                    : 0.0)
                .clamp(0.0, 1.0);

            final waterGoal = FitnessDataWidget.resolveWaterGoal(
              context: context,
              consumptionProvider: consumptionProvider,
              userData: effectiveData,
            );
            final consumedWater = consumptionProvider.waterADay;
            final waterPercent = (waterGoal > 0 ? (consumedWater / waterGoal) : 0.0)
                .clamp(0.0, 1.0);

            SubscriptionProvider? sub;
            try {
              sub = Provider.of<SubscriptionProvider?>(context);
            } on ProviderNotFoundException {
              sub = null;
            }
            // Meal logging is Pro-only, so free users only ever have a
            // target, never "eaten" calories: show the target, no lock.
            final canLogMeals = sub == null || sub.isPremium;
            final fmt = NumberFormat.decimalPattern();

            // Two tappable tiles, one number each: nothing is said twice.
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _Tile(
                        key: const Key('snapshot_water_card'),
                        label: 'Water',
                        icon: Icons.water_drop_rounded,
                        accent: ColorManager.waterText,
                        value: consumedWater.toStringAsFixed(1),
                        suffix: ' / ${waterGoal.toStringAsFixed(1)} L',
                        percent: waterPercent,
                        onTap: () => context.push(Routes.foodRoute),
                        trailing: _QuickWaterButton(
                          waterGoal: waterGoal,
                          provider: consumptionProvider,
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: _Tile(
                        key: const Key('snapshot_calorie_card'),
                        label: 'Calories',
                        icon: Icons.local_fire_department_rounded,
                        accent: ColorManager.calorieText,
                        value: !hasTarget
                            ? '—'
                            : (canLogMeals
                                ? fmt.format(consumedCalories)
                                : fmt.format(targetCalories.round())),
                        suffix: !hasTarget
                            ? ' Set a goal'
                            : (canLogMeals
                                ? ' / ${fmt.format(targetCalories.round())} kcal'
                                : ' kcal target'),
                        suffixColor:
                            hasTarget ? null : ColorManager.warningText,
                        // Free users have a target only: no bar to fill.
                        percent: hasTarget && canLogMeals ? caloriePercent : null,
                        // Both tiles open the Food screen (calories,
                        // macros, water and the meal tools in one place).
                        onTap: () => context.push(Routes.foodRoute),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// A small tappable tile: label, one big number with its target beside it,
/// and a thin bar in the metric's colour.
class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.label,
    required this.icon,
    required this.accent,
    required this.value,
    required this.suffix,
    required this.onTap,
    this.percent,
    this.suffixColor,
    this.trailing,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final String value;
  final String suffix;
  final Color? suffixColor;
  final double? percent;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.tile.r);
    return Material(
      color: ColorManager.surface,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14.w, 12.h, 10.w, 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  IconBadge(icon: icon, color: accent, size: 26),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
              SizedBox(height: 6.h),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      fontFamily: AppFonts.displayFamily,
                      color: ColorManager.textPrimary,
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w700,
                    ),
                    children: [
                      TextSpan(
                        text: suffix,
                        style: TextStyle(
                          color: suffixColor ?? ColorManager.textTertiary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (percent != null) ...[
                SizedBox(height: 8.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4.r),
                  child: LinearProgressIndicator(
                    value: percent!.clamp(0.0, 1.0),
                    minHeight: 4.h,
                    color: accent,
                    backgroundColor: ColorManager.divider,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One-tap "+0.25 L" on the water card, with an Undo in the confirmation.
class _QuickWaterButton extends StatefulWidget {
  const _QuickWaterButton({required this.waterGoal, required this.provider});

  final double waterGoal;
  final ConsumptionProvider provider;

  @override
  State<_QuickWaterButton> createState() => _QuickWaterButtonState();
}

class _QuickWaterButtonState extends State<_QuickWaterButton> {
  static const double _amount = 0.25; // liters
  bool _busy = false;

  Future<void> _add() async {
    if (_busy) return;
    setState(() => _busy = true);
    Haptics.light();
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await widget.provider.addWater(
        amount: _amount,
        dateTime: DateTime.now(),
        goalLiters: widget.waterGoal,
      );
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Added 0.25 L of water',
              style: TextStyle(color: ColorManager.textPrimary)),
          backgroundColor: ColorManager.surfaceLight,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Undo',
            textColor: ColorManager.primaryText,
            onPressed: () =>
                widget.provider.undoLastWater(goalLiters: widget.waterGoal),
          ),
        ));
    } catch (_) {
      if (mounted) AppFeedback.error(context, "Couldn't add water. Try again.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add 0.25 liters of water',
      child: InkWell(
        key: const Key('snapshot_quick_water_button'),
        onTap: _add,
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: ColorManager.water.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: _busy
              ? SizedBox(
                  width: 14.w,
                  height: 14.w,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: ColorManager.waterText),
                )
              : Text(
                  '+0.25 L',
                  style: TextStyle(
                    color: ColorManager.waterText,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }
}
