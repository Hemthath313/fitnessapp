import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/presentation/banner_ads/banner_ad_service.dart';
import 'package:fitness_app/presentation/journal/widgets/weekly_schedule_widget.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_widgets.dart';
import 'package:fitness_app/utils/managers/asset_manager.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/presentation/custom_workouts/day_workout_session_page.dart';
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
      backgroundColor: ColorManager.background,
      body: SafeArea(
        bottom: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title (Home already greets the user by name).
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 12.h),
              child: Text(
                'Workouts',
                style: TextStyle(
                  color: ColorManager.textPrimary,
                  fontSize: 24.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // One main action: start a live workout. Logging after the fact
            // is a quiet secondary link, so only one blue button competes.
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: ElevatedButton.icon(
                key: const Key('workouts_start_workout_button'),
                onPressed: () => DayWorkoutSessionPage.startQuickWorkout(context),
                icon: Icon(Icons.play_arrow_rounded, size: 22.sp, color: ColorManager.onMint),
                label: Text('Start workout',
                    style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorManager.primary,
                  foregroundColor: ColorManager.onMint,
                  elevation: 0,
                  minimumSize: Size.fromHeight(50.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button.r),
                  ),
                ),
              ),
            ),
            Center(
              child: TextButton(
                key: const Key('workouts_log_past_button'),
                onPressed: () => context.push(Routes.workoutLogRoute),
                child: Text.rich(
                  TextSpan(
                    text: 'or ',
                    style: TextStyle(color: ColorManager.textSecondary, fontSize: 13.sp),
                    children: [
                      TextSpan(
                        text: 'log a past workout',
                        style: TextStyle(
                          color: ColorManager.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: 4.h),

            // One scroll, no hidden sub-tabs: plan, exercise library, then
            // everything that used to sit behind "Explore".
            Expanded(child: _WorkoutsBody(categories: _categories)),
          ],
        ),
      ),
    );
  }
}

class _WorkoutsBody extends StatelessWidget {
  final List<Map<String, dynamic>> categories;
  const _WorkoutsBody({required this.categories});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 8.h),
          // My plan for the week.
          const WeeklyScheduleWidget(),
          SizedBox(height: 28.h),

          // Exercise Library Categories
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Exercise Library',
                style: TextStyle(
                  color: ColorManager.textPrimary,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              GestureDetector(
                onTap: () => context.push(Routes.bodypartsPage),
                child: Text(
                  'See all',
                  style: TextStyle(
                    color: ColorManager.primaryText,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),

          SizedBox(
            height: 96.h,
            child: ListView.separated(
              key: const Key('workouts_exercise_library_strip'),
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: categories.length,
              separatorBuilder: (_, __) => SizedBox(width: 10.w),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final imageAsset = cat['image'] as String?;
                return InkWell(
                  onTap: () => context.push(cat['route'] as String),
                  borderRadius: BorderRadius.circular(AppRadius.tile.r),
                  child: Container(
                    width: 90.w,
                    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: ColorManager.surface,
                      boxShadow: ColorManager.cardShadow,
                      borderRadius: BorderRadius.circular(AppRadius.tile.r),
                      border: Border.all(color: ColorManager.divider),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (imageAsset != null)
                          Image.asset(
                            imageAsset,
                            width: 40.w,
                            height: 40.h,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              cat['icon'] as IconData,
                              color: ColorManager.primaryText,
                              size: 24.sp,
                            ),
                          )
                        else
                          Icon(
                            cat['icon'] as IconData,
                            color: ColorManager.primaryText,
                            size: 24.sp,
                          ),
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
              },
            ),
          ),
          SizedBox(height: 20.h),

          PremiumAwareBannerAd(
            pageName: 'workouts',
            framed: true,
            margin: EdgeInsets.only(bottom: 20.h),
          ),

          // Used to be the hidden "Explore" sub-tab.
          Text(
            'More ways to train',
            style: TextStyle(
              color: ColorManager.textPrimary,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 12.h),
          const MoreWaysToTrain(),
          SizedBox(height: 80.h), // Safe spacing for bottom navigation
        ],
      ),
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
                                fontSize: 15.sp,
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
                                  fontSize: 10.sp,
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
