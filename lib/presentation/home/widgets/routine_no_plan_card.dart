import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/managers/card_size_manager.dart';
import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/home/widgets/gradient_hero_card.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

  /// Empty State: No Plan Active -> Invite user to review and activate their personalized plan
class NoPlanCard extends StatelessWidget {
  const NoPlanCard({super.key});


  @override
  Widget build(BuildContext context) {
    final homeProvider = Provider.of<HomeProvider?>(context);
    final stats = Provider.of<StatisticsProvider?>(context);
    final userGoal = homeProvider?.userData['goal']?.toString();
    final bool hasOnboardingGoal = userGoal != null && userGoal.isNotEmpty;
    final bool hasExistingSchedule = stats != null && stats.hasActiveSchedule;

    final String title = hasOnboardingGoal
        ? 'Activate 3-Day $userGoal Plan'
        : 'Build Your Workout Plan';
    final String subtitle = hasOnboardingGoal
        ? 'Start with a free 3-day plan for your goal ($userGoal), or build your own.'
        : 'Start free with 3 full-body days a week, or build your own with 3 to 6 days.';
    // One button: every way to get a plan lives on "Choose your plan".
    const String buttonLabel = 'Choose a plan';
    const Color onLight = ColorManager.inkOnLight;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: GradientHeroCard(
        key: const Key('no_plan_hero_card'),
        imageAsset: HeroImages.forGoal(userGoal),
        imageSize: AppCardSize.heroImageSize,
        padding: EdgeInsets.all(AppCardSize.heroPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroBadge(
              text: hasOnboardingGoal
                  ? 'PERSONALIZED FOR YOU'
                  : 'WORKOUT ROUTINE',
              icon: Icons.auto_awesome,
            ),
            SizedBox(height: 14.h),
            Padding(
              padding: EdgeInsets.only(right: GradientHeroCard.textInset),
              child: Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  height: 1.2,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Padding(
              padding: EdgeInsets.only(right: GradientHeroCard.textInset),
              child: Text(
                subtitle,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 12.sp,
                  height: 1.4,
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: [
                HeroMetaChip(
                  icon: Icons.calendar_today_rounded,
                  text: hasExistingSchedule
                      ? '${stats.scheduledDayNames.length}-Day Schedule'
                      : '3-6 days / week',
                ),
                const HeroMetaChip(icon: Icons.timer_outlined, text: '~45 min'),
                const HeroMetaChip(
                    icon: Icons.play_circle_outline_rounded,
                    text: 'Video guides'),
              ],
            ),
            SizedBox(height: 16.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('no_plan_choose_plan_button'),
                onPressed: () => context.push(Routes.choosePlanRoute),
                icon: const Icon(Icons.auto_awesome, size: 18, color: onLight),
                label: Text(
                  buttonLabel,
                  style: TextStyle(
                    color: onLight,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 13.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button.r)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
