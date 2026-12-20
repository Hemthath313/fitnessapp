import 'package:fitness_app/presentation/consumption/providers/consumption_provider.dart';
import 'package:fitness_app/presentation/diet_nutrition/nutrition_targets.dart';
import 'package:fitness_app/presentation/diet_nutrition/widgets/todays_meals_section.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/home/widgets/fitness_data_widget.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/presentation/workouts/widgets/train_sections.dart';
import 'package:fitness_app/utils/app_feedback.dart';
import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/utils/managers/app_font.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/presentation/widgets/icon_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Food: the one place to log what you eat and drink today.
///
/// Calories (eaten vs target for Pro, the target and macros for everyone),
/// "Meals today" (tick off today's plan meals, log any other food), water
/// with one-tap amounts, then rows to the guide (meal plan, estimator,
/// protein foods). Meal logging stays Pro-only (PRODUCT_RULES.md); free
/// users see one quiet row instead of a locked form.
class FoodScreen extends StatelessWidget {
  const FoodScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final home = Provider.of<HomeProvider>(context);
    final consumption = Provider.of<ConsumptionProvider>(context);
    SubscriptionProvider? sub;
    try {
      sub = Provider.of<SubscriptionProvider?>(context);
    } on ProviderNotFoundException {
      sub = null;
    }
    final isPro = sub?.isPremium ?? false;
    final userData = home.userData;
    final calorieInfo = FitnessDataWidget.resolveCalorieGoal(
        context: context, userData: userData);
    final hasTarget = calorieInfo.hasValidTarget;
    final target = (calorieInfo.targetCalories ?? 0).round();

    String? programmeTitle;
    try {
      final tp = Provider.of<TransformationProvider?>(context);
      programmeTitle = tp?.activeBlueprint?.title;
    } on ProviderNotFoundException {
      programmeTitle = null;
    }
    if (consumption.ignoreLegacyPlanCalories) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          consumption.setIgnoreLegacyPlanCalories(false);
        }
      });
    }

    final eaten = consumption.effectiveConsumedCalories(
      hasActiveProgramme: false,
    );
    final macros = hasTarget ? NutritionTargets.forUser(context, userData) : null;

    // Name the programme when the target comes from one.
    String source = calorieInfo.sourceDescription;
    if (source == 'Programme target' &&
        programmeTitle != null &&
        programmeTitle.isNotEmpty) {
      source =
          'From your ${programmeTitle[0].toLowerCase()}${programmeTitle.substring(1)}';
    }

    final waterGoal = FitnessDataWidget.resolveWaterGoal(
        context: context, consumptionProvider: consumption, userData: userData);
    final water = consumption.waterADay;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: ColorManager.textPrimary),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 32.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'FOOD',
                style: TextStyle(
                  fontFamily: AppFonts.displayFamily,
                  color: ColorManager.textPrimary,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
              SizedBox(height: 16.h),

              // 1. Calories: a card with a ring and the macro split.
              _CalorieCard(
                key: const Key('food_calories'),
                hasTarget: hasTarget,
                isPro: isPro,
                target: target,
                eaten: eaten.round(),
                eatenProtein: consumption.manualProteinToday.round(),
                eatenCarbs: consumption.manualCarbsToday.round(),
                eatenFats: consumption.manualFatsToday.round(),
                macros: macros,
                source: source,
                goal: (userData['goal'] ?? '').toString(),
              ),
              SizedBox(height: 20.h),

              // 2. Meals today: plan meals to tick, other food, add food.
              const TodaysMealsSection(),
              SizedBox(height: 20.h),

              // 3. Water: progress and one-tap amounts in one card.
              _WaterCard(
                key: const Key('food_water'),
                water: water,
                goal: waterGoal,
                provider: consumption,
              ),
              SizedBox(height: 24.h),

              // 4. The guide (nothing to log there), as rows.
              const TrainSectionLabel('Guides and tools'),
              SizedBox(height: 4.h),
              TrainRow(
                key: const Key('food_guide_row'),
                leading: const IconBadge(icon: Icons.menu_book_rounded),
                title: 'Meal plan and nutrition guide',
                subtitle: 'Your plan, calorie estimator and tips',
                trailing: _chevron(),
                onTap: () => context.push(Routes.dietRoute),
              ),
              TrainRow(
                key: const Key('food_pdf_guides_row'),
                leading: IconBadge(
                    icon: Icons.picture_as_pdf_rounded,
                    color: ColorManager.primaryText),
                title: 'My Plan Blueprint',
                subtitle: 'Custom diet & workout PDF built from your stats',
                trailing: _chevron(),
                onTap: () => context.push(Routes.proPdfGuidesRoute),
              ),
              TrainRow(
                key: const Key('food_protein_row'),
                leading: const IconBadge(icon: Icons.set_meal_rounded),
                title: 'Protein foods',
                subtitle: 'How much protein common foods have',
                trailing: _chevron(),
                onTap: () => context.push(Routes.proteinChartRoute),
              ),
              TrainRow(
                key: const Key('food_water_row'),
                leading: IconBadge(icon: Icons.water_drop_rounded, color: ColorManager.waterText),
                title: 'Water goal and history',
                subtitle: 'Change your daily goal, undo an entry',
                trailing: _chevron(),
                onTap: () => context.push(Routes.addWaterRoute),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _chevron() => Icon(Icons.chevron_right_rounded,
      color: ColorManager.textTertiary, size: 20.sp);
}

/// Calories card: a ring on the left, the macro split on the right.
///
/// Pro users log meals, so the ring shows eaten against the target and the
/// centre shows what is left. Free users see the target, and the ring shows
/// how the calories split into protein, carbs and fat.
class _CalorieCard extends StatelessWidget {
  const _CalorieCard({
    super.key,
    required this.hasTarget,
    required this.isPro,
    required this.target,
    required this.eaten,
    this.eatenProtein = 0,
    this.eatenCarbs = 0,
    this.eatenFats = 0,
    required this.macros,
    required this.source,
    required this.goal,
  });

  final bool hasTarget;
  final bool isPro;
  final int target;
  final int eaten;
  final int eatenProtein;
  final int eatenCarbs;
  final int eatenFats;
  final NutritionTargetSet? macros;
  final String source;
  final String goal;

  static String? _goalLabel(String goal) {
    final g = goal.toLowerCase();
    if (g.contains('gain') || g.contains('bulk')) return 'Gain weight';
    if (g.contains('lose') || g.contains('cut')) return 'Lose weight';
    if (g.contains('maintain')) return 'Keep weight';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.decimalPattern();
    final goalLabel = _goalLabel(goal);
    final m = macros;

    final String subtitle;
    if (!hasTarget) {
      subtitle = 'No target yet';
    } else if (isPro) {
      subtitle = '${fmt.format(eaten)} of ${fmt.format(target)} kcal eaten';
    } else {
      subtitle = source;
    }

    // Ring centre.
    final String centreValue;
    final String centreLabel;
    if (!hasTarget) {
      centreValue = '—';
      centreLabel = 'kcal';
    } else if (isPro) {
      final left = target - eaten;
      centreValue = fmt.format(left.abs());
      centreLabel = left >= 0 ? 'kcal left' : 'kcal over';
    } else {
      centreValue = fmt.format(target);
      centreLabel = 'kcal a day';
    }

    final proteinKcal = (m?.protein ?? 0) * 4;
    final carbsKcal = (m?.carbs ?? 0) * 4;
    final fatKcal = (m?.fats ?? 0) * 9;
    final totalKcal = proteinKcal + carbsKcal + fatKcal;
    double share(int k) => totalKcal > 0 ? k / totalKcal : 0;

    final proteinColor = ColorManager.primaryText;
    final carbsColor = ColorManager.warningText;
    final fatColor = ColorManager.successText;

    final Widget ring;
    if (hasTarget && isPro) {
      ring = _Ring(
        segments: [
          _RingSegment(
            target > 0 ? (eaten / target).clamp(0.0, 1.0) : 0,
            eaten > target ? ColorManager.errorText : ColorManager.calorieText,
          ),
        ],
      );
    } else if (hasTarget && totalKcal > 0) {
      ring = _Ring(
        segments: [
          _RingSegment(share(proteinKcal), proteinColor),
          _RingSegment(share(carbsKcal), carbsColor),
          _RingSegment(share(fatKcal), fatColor),
        ],
        gaps: true,
      );
    } else {
      ring = const _Ring(segments: []);
    }

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: Icons.local_fire_department_rounded,
                color: ColorManager.calorieText,
                size: 32,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Calories',
                      style: TextStyle(
                        color: ColorManager.textPrimary,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
                    ),
                  ],
                ),
              ),
              if (goalLabel != null && hasTarget)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: ColorManager.calorie.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    goalLabel,
                    style: TextStyle(
                      color: ColorManager.calorieText,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              SizedBox(
                width: 104.w,
                height: 104.w,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(child: ring),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14.w),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              centreValue,
                              key: const Key('food_calories_value'),
                              style: TextStyle(
                                fontFamily: AppFonts.displayFamily,
                                color: ColorManager.textPrimary,
                                fontSize: 20.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            centreLabel,
                            style: TextStyle(
                              color: ColorManager.textTertiary,
                              fontSize: 11.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 18.w),
              Expanded(
                child: m == null
                    ? Text(
                        'Set your goal to get a daily calorie and protein target.',
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                          height: 1.35,
                        ),
                      )
                    : Column(
                        children: [
                          _MacroRow(
                            label: 'Protein',
                            grams: m.protein,
                            eatenGrams: isPro ? eatenProtein : null,
                            share: share(proteinKcal),
                            color: proteinColor,
                          ),
                          SizedBox(height: 14.h),
                          _MacroRow(
                            label: 'Carbs',
                            grams: m.carbs,
                            eatenGrams: isPro ? eatenCarbs : null,
                            share: share(carbsKcal),
                            color: carbsColor,
                          ),
                          SizedBox(height: 14.h),
                          _MacroRow(
                            label: 'Fat',
                            grams: m.fats,
                            eatenGrams: isPro ? eatenFats : null,
                            share: share(fatKcal),
                            color: fatColor,
                          ),
                        ],
                      ),
              ),
            ],
          ),
          // Logging happens in "Meals today" right below this card.
          if (!hasTarget) ...[
            SizedBox(height: 8.h),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('food_set_goal_button'),
                onPressed: () => context.push(Routes.dietRoute),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  'Set my goal',
                  style: TextStyle(
                    color: ColorManager.primaryText,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One macro: dot, name, grams and its share of the day's calories.
///
/// No bar here: a half-filled bar reads as "half eaten", which this is not.
/// The ring beside it already shows the split.
class _MacroRow extends StatelessWidget {
  const _MacroRow({
    required this.label,
    required this.grams,
    this.eatenGrams,
    required this.share,
    required this.color,
  });

  final String label;
  final int grams;
  final int? eatenGrams;
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final valueText =
        eatenGrams != null ? '$eatenGrams / $grams g' : '$grams g';
    return Row(
      children: [
        Container(
          width: 8.w,
          height: 8.w,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: ColorManager.textSecondary, fontSize: 13.sp),
          ),
        ),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              valueText,
              style: TextStyle(
                color: ColorManager.textPrimary,
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        SizedBox(
          width: 38.w,
          child: Text(
            '${(share * 100).round()}%',
            textAlign: TextAlign.end,
            style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
          ),
        ),
      ],
    );
  }
}

class _RingSegment {
  const _RingSegment(this.fraction, this.color);
  final double fraction;
  final Color color;
}

/// A round track with one or more coloured arcs.
class _Ring extends StatelessWidget {
  const _Ring({required this.segments, this.gaps = false});

  final List<_RingSegment> segments;
  final bool gaps;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _RingPainter(
        segments: segments,
        track: ColorManager.divider,
        stroke: 9.w,
        gaps: gaps,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.segments,
    required this.track,
    required this.stroke,
    required this.gaps,
  });

  final List<_RingSegment> segments;
  final Color track;
  final double stroke;
  final bool gaps;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, 6.283185307179586, false, base);

    const full = 6.283185307179586;
    final gap = gaps && segments.length > 1 ? 0.08 : 0.0;
    var start = -full / 4;
    for (final seg in segments) {
      final sweep = full * seg.fraction.clamp(0.0, 1.0);
      if (sweep <= 0) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = gaps ? StrokeCap.butt : StrokeCap.round
        ..color = seg.color;
      canvas.drawArc(rect, start + gap / 2, (sweep - gap).clamp(0.0, full), false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.segments != segments || old.track != track || old.stroke != stroke;
}

/// Water card: how much today, a bar to the goal, then one-tap amounts.
class _WaterCard extends StatelessWidget {
  const _WaterCard({
    super.key,
    required this.water,
    required this.goal,
    required this.provider,
  });

  final double water;
  final double goal;
  final ConsumptionProvider provider;

  @override
  Widget build(BuildContext context) {
    final percent = goal > 0 ? (water / goal).clamp(0.0, 1.0) : 0.0;
    final left = goal - water;
    final status = goal <= 0
        ? 'Set a daily goal'
        : (left <= 0.001
            ? 'Goal reached, nice work'
            : '${left.toStringAsFixed(1)} L to go today');

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: Icons.water_drop_rounded,
                color: ColorManager.waterText,
                size: 32,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Water',
                      style: TextStyle(
                        color: ColorManager.textPrimary,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
                    ),
                  ],
                ),
              ),
              Text.rich(
                TextSpan(
                  text: water.toStringAsFixed(1),
                  style: TextStyle(
                    fontFamily: AppFonts.displayFamily,
                    color: ColorManager.textPrimary,
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w700,
                  ),
                  children: [
                    TextSpan(
                      text: ' / ${goal.toStringAsFixed(1)} L',
                      style: TextStyle(
                        color: ColorManager.textTertiary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(4.r),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 8.h,
              color: ColorManager.waterText,
              backgroundColor: ColorManager.divider,
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              for (final amount in const [0.25, 0.5, 1.0]) ...[
                Expanded(
                  child: _WaterChip(
                    amount: amount,
                    goal: goal,
                    provider: provider,
                  ),
                ),
                if (amount != 1.0) SizedBox(width: 8.w),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// One-tap water amount with an Undo in the confirmation.
class _WaterChip extends StatefulWidget {
  const _WaterChip({
    required this.amount,
    required this.goal,
    required this.provider,
  });

  final double amount;
  final double goal;
  final ConsumptionProvider provider;

  @override
  State<_WaterChip> createState() => _WaterChipState();
}

class _WaterChipState extends State<_WaterChip> {
  bool _busy = false;

  String get _label =>
      '+${widget.amount == widget.amount.roundToDouble() ? widget.amount.toStringAsFixed(0) : widget.amount.toString()} L';

  Future<void> _add() async {
    if (_busy) return;
    setState(() => _busy = true);
    Haptics.light();
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await widget.provider.addWater(
        amount: widget.amount,
        dateTime: DateTime.now(),
        goalLiters: widget.goal,
      );
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Added ${_label.substring(1)} of water',
              style: TextStyle(color: ColorManager.textPrimary)),
          backgroundColor: ColorManager.surfaceLight,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Undo',
            textColor: ColorManager.primaryText,
            onPressed: () =>
                widget.provider.undoLastWater(goalLiters: widget.goal),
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
    final radius = BorderRadius.circular(AppRadius.button.r);
    return Material(
      color: ColorManager.surfaceDark,
      borderRadius: radius,
      child: InkWell(
        onTap: _add,
        borderRadius: radius,
        child: Container(
          height: 40.h,
          alignment: Alignment.center,
          child: _busy
              ? SizedBox(
                  width: 16.w,
                  height: 16.w,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: ColorManager.waterText),
                )
              : Text(
                  _label,
                  style: TextStyle(
                    color: ColorManager.waterText,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}
