import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/presentation/banner_ads/banner_ad_service.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_widgets.dart';
import 'package:fitness_app/utils/managers/asset_manager.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/presentation/custom_workouts/day_workout_session_page.dart';
import 'package:fitness_app/utils/managers/app_font.dart';
import 'package:fitness_app/presentation/workouts/widgets/train_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

class WorkoutTabPage extends StatefulWidget {
  const WorkoutTabPage({super.key});

  static const List<Map<String, dynamic>> exerciseLibraryCategories = [
    {
      'label': 'Chest',
      'icon': Icons.fitness_center_rounded,
      'image': ImageManager.anatomyChest,
      'route': Routes.chestExerciseRoute,
    },
    {
      'label': 'Back',
      'icon': Icons.rowing_rounded,
      'image': ImageManager.anatomyBack,
      'route': Routes.backRoute,
    },
    {
      'label': 'Legs',
      'icon': Icons.directions_run_rounded,
      'image': ImageManager.anatomyLegs,
      'route': Routes.legsRoute,
    },
    {
      'label': 'Shoulders',
      'icon': Icons.accessibility_new_rounded,
      'image': ImageManager.anatomyShoulders,
      'route': Routes.shouldersRoute,
    },
    {
      'label': 'Biceps',
      'icon': Icons.sports_mma_rounded,
      'image': ImageManager.anatomyBiceps,
      'route': Routes.bicepsRoute,
    },
    {
      'label': 'Triceps',
      'icon': Icons.sports_gymnastics_rounded,
      'image': ImageManager.anatomyTriceps,
      'route': Routes.tricepsRoute,
    },
    {
      'label': 'Abs',
      'icon': Icons.table_rows_rounded,
      'image': ImageManager.anatomyAbs,
      'route': Routes.absRoute,
    },
    {
      'label': 'Cardio',
      'icon': Icons.directions_bike_rounded,
      'image': ImageManager.anatomyCardio,
      'route': Routes.cardioRoute,
    },
  ];

  @override
  State<WorkoutTabPage> createState() => _WorkoutTabPageState();
}

class _WorkoutTabPageState extends State<WorkoutTabPage> {
  final List<Map<String, dynamic>> _categories =
      WorkoutTabPage.exerciseLibraryCategories;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: true,
        // Train: everything for doing workouts in one scroll. Rows for
        // lists, a grid for the library, chips for tools; the only solid
        // action-colour button is today's Start in "This week".
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Change / edit / reset plan live in the week's ⋯ menu.
              Text(
                'TRAIN',
                style: TextStyle(
                  fontFamily: AppFonts.displayFamily,
                  color: ColorManager.textPrimary,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
              SizedBox(height: 16.h),
              // Today's workout comes first.
              const TrainWeekPlan(),
              SizedBox(height: 12.h),
              // Two quiet ways to train off-plan, under the plan.
              Row(
                children: [
                  Expanded(
                    child: _QuietButton(
                      key: const Key('workouts_start_workout_button'),
                      icon: Icons.add_rounded,
                      label: 'Empty workout',
                      onTap: () =>
                          DayWorkoutSessionPage.startQuickWorkout(context),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _QuietButton(
                      key: const Key('workouts_log_past_button'),
                      icon: Icons.history_rounded,
                      label: 'Log past workout',
                      onTap: () => context.push(Routes.workoutLogRoute),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 28.h),

              // Exercise library: every body part at once.
              TrainSectionLabel(
                'Exercise library',
                trailing: TextButton(
                  onPressed: () => context.push(Routes.bodypartsPage),
                  child: Text(
                    'See all',
                    style: TextStyle(
                      color: ColorManager.primaryText,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 8.h),
              _LibraryGrid(categories: _categories),
              SizedBox(height: 24.h),

              PremiumAwareBannerAd(
                pageName: 'workouts',
                framed: true,
                margin: EdgeInsets.only(bottom: 24.h),
              ),

              const TrainProgrammes(),
              SizedBox(height: 24.h),
              const TrainTools(),
              SizedBox(height: 96.h), // Space above the bottom bar
            ],
          ),
        ),
      ),
    );
  }
}

/// Outlined, quiet button (secondary action).
class _QuietButton extends StatelessWidget {
  const _QuietButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18.sp),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: ColorManager.textPrimary,
        side: BorderSide(color: ColorManager.divider, width: 1.5),
        minimumSize: Size.fromHeight(40.h),
        padding: EdgeInsets.symmetric(horizontal: 8.w),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button.r),
        ),
      ),
    );
  }
}

/// All eight body parts in a 4 × 2 grid (no sideways scrolling).
class _LibraryGrid extends StatelessWidget {
  const _LibraryGrid({required this.categories});

  final List<Map<String, dynamic>> categories;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      key: const Key('workouts_exercise_library_strip'),
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      mainAxisSpacing: 8.w,
      crossAxisSpacing: 8.w,
      childAspectRatio: 0.95,
      children: categories.map((cat) {
        final imageAsset = cat['image'] as String?;
        final radius = BorderRadius.circular(AppRadius.tile.r);
        return Material(
          color: ColorManager.surface,
          borderRadius: radius,
          child: InkWell(
            onTap: () => context.push(cat['route'] as String),
            borderRadius: radius,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (imageAsset != null)
                  Image.asset(
                    imageAsset,
                    width: 34.w,
                    height: 34.w,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      cat['icon'] as IconData,
                      color: ColorManager.primaryText,
                      size: 24.sp,
                    ),
                  )
                else
                  Icon(cat['icon'] as IconData,
                      color: ColorManager.primaryText, size: 24.sp),
                SizedBox(height: 6.h),
                Text(
                  cat['label'] as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Programmes, challenges, recovery and diet: the old Explore tab, plus the
/// Six-Pack and Exercise of the week that used to crowd the Home shelf.
class MoreWaysToTrain extends StatelessWidget {
  const MoreWaysToTrain({super.key});

  Future<void> _openSplits(BuildContext context) async {
    final sub = maybeSubscription(context, listen: false);
    // Pro, or a running 24-hour trial earned with a rewarded ad.
    if ((sub?.isPremium ?? false) || await ProPlansTrial.isActive()) {
      if (context.mounted) context.push(Routes.workoutSplitsRoute);
      return;
    }
    if (!context.mounted) return;
    // Weekly ad trial when available, otherwise the paywall.
    if (await ProPlansTrial.offer(context) && context.mounted) {
      context.push(Routes.workoutSplitsRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPro = maybeSubscription(context)?.isPremium ?? false;
    return Column(
      children: [
        _TrainTile(
          key: const Key('workouts_more_splits'),
          image: ImageManager.dumbels,
          title: 'Workout splits',
          subtitle: 'Push/Pull/Legs, Bro split, Upper/Lower, Full body',
          proLocked: !isPro,
          onTap: () => _openSplits(context),
        ),
        _TrainTile(
          key: const Key('workouts_more_sixpack'),
          image: ImageManager.absWorkout,
          title: '30-day six-pack challenge',
          subtitle: 'A short core workout every day for 30 days',
          onTap: () => context.push(Routes.sixPackChallengeRoute),
        ),
        _TrainTile(
          key: const Key('workouts_more_exercise_week'),
          image: ImageManager.strengthWorkout,
          title: 'Exercise of the week',
          subtitle: 'One exercise explained step by step, new every week',
          onTap: () => context.push(Routes.exerciseOfTheWeekRoute),
        ),
        _TrainTile(
          key: const Key('workouts_more_recovery'),
          image: ImageManager.postWorkout,
          title: 'Pain relief & mobility',
          subtitle: 'Stretches for back, neck, knees and more',
          onTap: () => context.push(Routes.recoveryRoute),
        ),
        _TrainTile(
          key: const Key('workouts_more_diet'),
          image: ImageManager.dietAndNutrition,
          title: 'Diet & nutrition',
          subtitle: 'Calories, macros and diet plans for your goal',
          onTap: () => context.push(Routes.dietRoute),
        ),
      ],
    );
  }
}

class _TrainTile extends StatelessWidget {
  const _TrainTile({
    super.key,
    required this.image,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.proLocked = false,
  });

  final String image;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool proLocked;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Material(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.tile.r),
          child: Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.tile.r),
              border: Border.all(color: ColorManager.divider),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10.r),
                  child: Image.asset(
                    image,
                    width: 56.w,
                    height: 56.w,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => SizedBox(
                      width: 56.w,
                      height: 56.w,
                      child: Icon(Icons.fitness_center_rounded,
                          color: ColorManager.primaryText),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: TextStyle(
                                color: ColorManager.textPrimary,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (proLocked) ...[
                            SizedBox(width: 6.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 6.w, vertical: 2.h),
                              decoration: BoxDecoration(
                                color: ColorManager.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                'PRO',
                                style: TextStyle(
                                  color: ColorManager.primaryText,
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: ColorManager.textTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
