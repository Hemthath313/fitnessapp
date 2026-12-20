import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/data/exercise_data.dart';
import 'package:fitness_app/data/transformation_plans_data.dart';
import 'package:fitness_app/model/transformation_plan_model.dart';
import 'package:fitness_app/presentation/home/widgets/gradient_hero_card.dart'
    show HeroImages, heroToneColor;
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/utils/transformation_equipment_adapter.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/services/home_widget_sync.dart';
import 'package:fitness_app/utils/workout_focus.dart';
import 'package:fitness_app/presentation/main/pages/main_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

void _launchTransformationWorkout({
  required BuildContext context,
  required TransformationDayBlueprint day,
  required int dayNumber,
  required String planTitle,
  required String planId,
  required TransformationProvider provider,
}) {
  final activeState = provider.activeTransformation;
  final adaptedExerciseNames =
      TransformationEquipmentAdapter.adaptExercisesForEnvironment(
    exerciseNames: day.exerciseNames,
    workoutLocation: activeState?.workoutLocation,
    availableEquipment: activeState?.availableEquipment ?? const [],
    injuries: activeState?.injuries,
  );

  final resolvedExercises = <dynamic>[];
  for (final name in adaptedExerciseNames) {
    final catalogEx = ExerciseData.findByName(name);
    if (catalogEx != null) {
      resolvedExercises.add(catalogEx);
    } else {
      resolvedExercises.add({
        'name': name,
        'setNumber': day.targetSets,
        'repNumber': 10,
      });
    }
  }

  context.push(
    Routes.dayWorkoutSessionRoute,
    extra: {
      'dayName': '$planTitle • Day $dayNumber',
      'title': plainWorkoutTitle(day.muscleGroup ?? 'Day $dayNumber workout'),
      'workouts': resolvedExercises,
      'planId': planId,
      'planDay': dayNumber,
    },
  );
}

  /// Priority 1 Hero Card: Active Transformation Programme
class TransformationHeroCard extends StatelessWidget {
  const TransformationHeroCard({super.key, required this.transformationProvider});

  final TransformationProvider transformationProvider;
  @override
  Widget build(BuildContext context) {
    final active = transformationProvider.activeTransformation;
    if (active == null) return const SizedBox.shrink();

    final subscriptionProvider = Provider.of<SubscriptionProvider?>(context);
    final bool isPremium = subscriptionProvider?.isPremium ?? false;

    final blueprint = transformationProvider.activeBlueprint ??
        TransformationPlansData.getById(active.planId);

    final int currentDay = active.currentDay;
    final int totalDays = active.totalDays;
    final int currentWeek = active.currentWeekNumber;

    final todayBlueprint = transformationProvider.currentDayBlueprint ??
        blueprint?.getDayBlueprint(currentDay);
    final bool isRestDay = todayBlueprint?.isRestDay ?? false;
    final bool isActiveRecovery = todayBlueprint?.dayType == 'active_recovery';
    final bool isTodayCompleted =
        transformationProvider.isDayCompleted(currentDay);
    final bool isFinalDay = currentDay == totalDays;
    final double progress = active.completionPercentage;

    // ── What the card says (kept short: 5 pieces of information) ──
    final String sessionTitle;
    if (isRestDay) {
      sessionTitle =
          isActiveRecovery ? 'Active recovery and mobility' : 'Rest and muscle repair';
    } else {
      final muscle = todayBlueprint?.muscleGroup;
      sessionTitle = muscle != null && muscle.isNotEmpty
          ? plainWorkoutTitle(muscle)
          : 'Day $currentDay workout';
    }

    // Home-screen widget mirrors today's programme day.
    HomeWidgetSync.pushAfterFrame(isRestDay && !isTodayCompleted
        ? HomeWidgetToday.restDay(title: sessionTitle)
        : HomeWidgetToday.workout(
            title: sessionTitle,
            exercises: todayBlueprint?.exerciseNames.length ?? 0,
            minutes: isRestDay ? null : active.workoutDurationMinutes,
            done: isTodayCompleted,
          ));

    final String statusLabel = isTodayCompleted
        ? 'DAY $currentDay DONE'
        : (isActiveRecovery
            ? 'DAY $currentDay • ACTIVE RECOVERY'
            : (isRestDay
                ? 'DAY $currentDay • REST DAY'
                : 'DAY $currentDay OF $totalDays'));

    final Color statusColor = isTodayCompleted
        ? ColorManager.successText
        : (isRestDay ? ColorManager.infoText : ColorManager.primaryText);

    // Meta line: when done, point at tomorrow instead of repeating today.
    String metaLine;
    if (isTodayCompleted && !isFinalDay) {
      final nextBp = blueprint?.getDayBlueprint(currentDay + 1);
      final nextName = nextBp == null
          ? 'Day ${currentDay + 1}'
          : (nextBp.isRestDay
              ? 'Rest day'
              : plainWorkoutTitle(nextBp.muscleGroup ?? 'Day ${currentDay + 1}'));
      metaLine = 'Up next tomorrow · $nextName';
    } else if (isRestDay) {
      metaLine = isActiveRecovery
          ? 'Week $currentWeek · Light mobility, ~20 min'
          : 'Week $currentWeek · Recovery builds muscle';
    } else {
      final exCount = todayBlueprint?.exerciseNames.length ?? 0;
      final minutes = active.workoutDurationMinutes;
      metaLine = 'Week $currentWeek · $exCount exercises · ~$minutes min';
    }

    final bool useHeroGradient = !isTodayCompleted && !isRestDay;
    // Dark mode: the programme's deep tone with light text. Light mode: a
    // soft tint of the tone with dark text (no heavy dark block on white).
    final bool onDeep = useHeroGradient && ColorManager.isDark;
    final Color heroTone = heroToneColor(HeroImages.toneForPlan(active.planId));
    final Color heroBackground =
        ColorManager.isDark ? heroTone : ColorManager.softTone(heroTone);
    // The programme's athlete photo on the right, on workout days.
    final String? photo =
        useHeroGradient ? HeroImages.photoForPlan(active.planId) : null;
    // Keeps text clear of the photo.
    Widget beside(Widget child) => photo == null
        ? child
        : Padding(padding: EdgeInsets.only(right: 118.w), child: child);

    // This week's workout days (rest days excluded) and how many are done.
    final int weekStart = ((currentDay - 1) ~/ 7) * 7 + 1;
    final List<int> weekWorkoutDays = [
      for (var d = weekStart; d < weekStart + 7 && d <= totalDays; d++)
        if (!(blueprint?.getDayBlueprint(d)?.isRestDay ?? false)) d,
    ];
    final int weekDone =
        weekWorkoutDays.where(transformationProvider.isDayCompleted).length;

    // Result of today's workout, saved when the session finished.
    final Map<String, int>? todaySummary =
        isTodayCompleted ? active.completedDaySummaries[currentDay] : null;

    void startToday() {
      if (!isPremium) {
        context.push(Routes.premiumScreen);
        return;
      }
      if (todayBlueprint != null) {
        _launchTransformationWorkout(
          context: context,
          day: todayBlueprint,
          dayNumber: currentDay,
          planTitle: blueprint?.title ?? active.planTitle,
          planId: active.planId,
          provider: transformationProvider,
        );
      } else {
        context.push(Routes.transformationRoadmapRoute);
      }
    }

    // On the blue hero gradient text is always light; on the plain card it
    // follows the theme.
    final Color titleColor =
        onDeep ? Colors.white : ColorManager.textPrimary;
    final Color mutedColor =
        onDeep ? Colors.white70 : ColorManager.textSecondary;

    Widget cta;
    if (isFinalDay && isTodayCompleted) {
      cta = SizedBox(
        width: double.infinity,
        height: 40.h,
        child: ElevatedButton.icon(
          onPressed: () => context.push(Routes.transformationCompletionRoute),
          icon: Icon(Icons.emoji_events_rounded,
              size: 16.sp, color: ColorManager.inkOnLight),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'View programme graduation',
              style: TextStyle(
                color: ColorManager.inkOnLight,
                fontSize: 12.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: ColorManager.premium,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.button.r),
            ),
          ),
        ),
      );
    } else if (isTodayCompleted) {
      // Done for today: the repeat option is a quiet link, not a big button.
      cta = Center(
        child: TextButton.icon(
          key: const Key('transformation_repeat_today_link'),
          onPressed: startToday,
          icon: Icon(Icons.refresh_rounded,
              size: 16.sp, color: ColorManager.textSecondary),
          label: Text(
            "Repeat today's workout",
            style: TextStyle(
              color: ColorManager.textSecondary,
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    } else if (isRestDay && !isActiveRecovery) {
      cta = SizedBox(
        width: double.infinity,
        height: 40.h,
        child: OutlinedButton.icon(
          onPressed: () => context.push(Routes.transformationRoadmapRoute),
          icon: Icon(Icons.map_rounded, size: 16.sp, color: ColorManager.infoText),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'View programme roadmap',
              style: TextStyle(
                color: ColorManager.infoText,
                fontSize: 12.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: ColorManager.divider),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.button.r),
            ),
          ),
        ),
      );
    } else {
      final Color fill = ColorManager.primary;
      final Color ink =
          ColorManager.onMint;
      cta = SizedBox(
        width: double.infinity,
        height: 40.h,
        child: ElevatedButton.icon(
          onPressed: startToday,
          icon: Icon(
            isActiveRecovery
                ? Icons.self_improvement_rounded
                : (!isPremium
                    ? Icons.lock_outline_rounded
                    : Icons.play_arrow_rounded),
            size: 18.sp,
            color: ink,
          ),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            // Free users: say plainly that this opens Pro.
            child: Text(
              !isPremium
                  ? (isActiveRecovery
                      ? 'Unlock active recovery with Pro'
                      : 'Unlock day $currentDay with Pro')
                  : (isActiveRecovery
                      ? 'Start active recovery'
                      : 'Start day $currentDay workout'),
              style: TextStyle(
                color: ink,
                fontSize: 12.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: fill,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.button.r),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          // The running programme's own tone (flat): deep in dark mode, a
          // soft tint in light mode.
          color: useHeroGradient ? heroBackground : ColorManager.surface,
          borderRadius: BorderRadius.circular(24.r),
          border: useHeroGradient
              ? null
              : Border.all(color: ColorManager.divider, width: 1),
          boxShadow: ColorManager.cardShadow,
        ),
        child: Stack(
          children: [
            if (photo != null)
              _HeroPhoto(
                asset: photo,
                background: heroBackground,
                // Stops above the button (and the free-workout link).
                bottom: 50.h +
                    ((!isPremium && !isTodayCompleted) ? 30.h : 0),
              ),
            Padding(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Plan name + roadmap link
            Row(
              children: [
                Expanded(
                  child: Text(
                    blueprint?.title ?? active.planTitle,
                    style: TextStyle(color: mutedColor, fontSize: 12.sp),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  onTap: () => context.push(Routes.transformationRoadmapRoute),
                  borderRadius: BorderRadius.circular(6.r),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Your plan',
                          style: TextStyle(
                            color: onDeep
                                ? Colors.white
                                : ColorManager.primaryText,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16.sp,
                          color: onDeep
                              ? Colors.white
                              : ColorManager.primaryText,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),

            // 2. Day status
            beside(Row(
              children: [
                if (isTodayCompleted) ...[
                  Icon(Icons.check_circle_rounded,
                      size: 14.sp, color: ColorManager.successText),
                  SizedBox(width: 5.w),
                ],
                Flexible(
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      color: onDeep ? Colors.white : statusColor,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            )),
            SizedBox(height: 4.h),

            // 3. Today's workout (two lines when the photo takes the right)
            beside(Text(
              sessionTitle,
              style: TextStyle(
                color: titleColor,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                height: 1.18,
              ),
              maxLines: photo == null ? 1 : 2,
              overflow: TextOverflow.ellipsis,
            )),
            SizedBox(height: 4.h),

            // 4. One meta line
            beside(Text(
              metaLine,
              key: const Key('transformation_meta_line'),
              style: TextStyle(color: mutedColor, fontSize: 12.sp),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )),
            SizedBox(height: 10.h),

            // Workout result (only once today is done and a summary exists).
            if (todaySummary != null) ...[
              Row(
                key: const Key('transformation_done_summary'),
                children: [
                  _SummaryStat(value: '${todaySummary['sets'] ?? 0}', label: 'sets'),
                  SizedBox(width: 8.w),
                  _SummaryStat(value: '${todaySummary['minutes'] ?? 0}m', label: 'time'),
                  SizedBox(width: 8.w),
                  _SummaryStat(
                    value: '${todaySummary['prs'] ?? 0}',
                    label: (todaySummary['prs'] ?? 0) == 1 ? 'new PR' : 'new PRs',
                    highlight: (todaySummary['prs'] ?? 0) > 0,
                  ),
                ],
              ),
              SizedBox(height: 14.h),
            ],

            // 5. This week's progress: one segment per workout day.
            if (weekWorkoutDays.isNotEmpty) ...[
              beside(Row(
                key: const Key('transformation_week_segments'),
                children: [
                  for (var i = 0; i < weekWorkoutDays.length; i++) ...[
                    if (i > 0) SizedBox(width: 4.w),
                    Expanded(
                      child: Container(
                        height: 5.h,
                        decoration: BoxDecoration(
                          color: transformationProvider
                                  .isDayCompleted(weekWorkoutDays[i])
                              ? (onDeep
                                  ? Colors.white
                                  : ColorManager.primary)
                              : (onDeep
                                  ? Colors.white24
                                  : ColorManager.divider),
                          borderRadius: BorderRadius.circular(3.r),
                        ),
                      ),
                    ),
                  ],
                ],
              )),
              SizedBox(height: 6.h),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$weekDone of ${weekWorkoutDays.length} workouts this week',
                    style: TextStyle(color: mutedColor, fontSize: 12.sp),
                  ),
                ),
                Text(
                  '${(progress * 100).toStringAsFixed(0)}% done',
                  style: TextStyle(color: mutedColor, fontSize: 12.sp),
                ),
              ],
            ),
            SizedBox(height: 10.h),

            cta,
            // Free users always have something to do today: their own weekly
            // plan or a quick workout, both free, on the Train tab.
            if (!isPremium && !isTodayCompleted && !(isRestDay && !isActiveRecovery))
              Center(
                child: TextButton(
                  key: const Key('hero_free_workout_link'),
                  onPressed: () =>
                      MainPage.tabRequest.value = MainPage.trainTab,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 4.h),
                  ),
                  child: Text(
                    'Do a free workout instead',
                    style: TextStyle(
                      color: onDeep ? Colors.white70 : ColorManager.textSecondary,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Athlete cut-out on the right of the Today programme card, with a soft
/// blue glow behind it (dark mode) and fades into the card on the left and
/// bottom so the text and button next to it stay readable.
class _HeroPhoto extends StatelessWidget {
  const _HeroPhoto({
    required this.asset,
    required this.background,
    required this.bottom,
  });

  final String asset;
  final Color background;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final clear = background.withValues(alpha: 0);
    return Positioned(
      key: const Key('transformation_hero_photo'),
      right: -6.w,
      top: 6.h,
      bottom: bottom,
      width: 168.w,
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (ColorManager.isDark)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.15, -0.25),
                    radius: 0.75,
                    colors: [
                      ColorManager.primary.withValues(alpha: 0.32),
                      ColorManager.primary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            Image.asset(
              asset,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              // Decode small: the card shows it about 170 px wide.
              cacheWidth: 520,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: const Alignment(-0.25, 0),
                  colors: [background, clear],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: const Alignment(0, 0.35),
                  colors: [background, clear],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small stat tile on the finished-day card (e.g. "15 sets").
class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.value,
    required this.label,
    this.highlight = false,
  });

  final String value;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: ColorManager.surfaceDark,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                color: highlight ? ColorManager.warningText : ColorManager.textPrimary,
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(color: ColorManager.textSecondary, fontSize: 12.sp),
            ),
          ],
        ),
      ),
    );
  }
}
