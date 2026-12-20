import 'package:fitness_app/utils/units.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:fitness_app/data/transformation_plans_data.dart';
import 'package:fitness_app/model/transformation_plan_model.dart';
import 'package:fitness_app/presentation/home/widgets/gradient_hero_card.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';

/// Screen detailing a specific transformation programme curriculum,
/// phases, weekly breakdown, milestones, and enrolment action.
class TransformationPlanDetailScreen extends StatelessWidget {
  final TransformationPlanBlueprint? plan;
  final String? planId;

  const TransformationPlanDetailScreen({
    super.key,
    this.plan,
    this.planId,
  });

  @override
  Widget build(BuildContext context) {
    // Resolve blueprint from passed object or ID
    final resolvedPlan = plan ??
        (planId != null ? TransformationPlansData.getById(planId!) : null) ??
        TransformationPlansData.weightLoss60;

    final subscriptionProvider = Provider.of<SubscriptionProvider?>(context);
    final bool isPremium = subscriptionProvider?.isPremium ?? false;

    // Accents and the main button use the app's blue; the banner uses the
    // programme's deep tone (the old bright programme colours fought the
    // blue and made the screen too loud).
    final Color primaryColor = ColorManager.primary;
    final Color headerTone = heroToneColor(HeroImages.toneForPlan(resolvedPlan.id));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // White status bar icons over the dark photo header.
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
      body: Consumer<TransformationProvider>(
        builder: (context, provider, _) {
          final topPad = MediaQuery.paddingOf(context).top;
          return Column(
            children: [
              // 1. Fixed hero banner: keeps its size while the content scrolls.
              SizedBox(
                height: topPad + 168.h,
                child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        // Flat programme tone: no gradients.
                        colors: [headerTone, headerTone],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                      if (HeroImages.photoForPlan(resolvedPlan.id) != null) ...[
                        // Athlete photo on the right, faded into the banner colour.
                        HeroPhoto(
                          asset: HeroImages.photoForPlan(resolvedPlan.id)!,
                          widthFactor: 0.55,
                        ),
                      ],
                      Padding(
                    padding: EdgeInsets.fromLTRB(20.w, topPad + 16.h, 20.w + 100.w, 12.h),
                    // Not a Scrollable: the banner is fixed, and a nested scroll view
                    // would be picked up first by `find.byType(Scrollable)` in tests.
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topLeft,
                        minHeight: 0,
                        maxHeight: double.infinity,
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                        Padding(
                          // Leaves room for the back button on the same row.
                          padding: EdgeInsets.only(left: 40.w),
                          child: Wrap(
                          spacing: 8.w,
                          runSpacing: 4.h,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    resolvedPlan.iconEmoji,
                                    style: TextStyle(fontSize: 12.sp),
                                  ),
                                  SizedBox(width: 5.w),
                                  Text(
                                    '${resolvedPlan.durationDays} DAYS',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Text(
                                resolvedPlan.difficulty,
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          resolvedPlan.title,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          resolvedPlan.subtitle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12.sp,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                      ),
                    ),
                  ),
                      if (HeroImages.photoForPlan(resolvedPlan.id) == null)
                        Positioned.fill(
                          child: HeroArt(
                            illustrationAsset: HeroImages.forKey(HeroImages.keyForPlan(resolvedPlan.id)),
                            personAsset: HeroImages.personForKey(HeroImages.keyForPlan(resolvedPlan.id)),
                            size: 130.w,
                            top: topPad + 14.h,
                          ),
                        ),
                      Positioned(
                        top: topPad + 4.h,
                        left: 8.w,
                        child: IconButton(tooltip: 'Back', 
                          icon: Container(
                            padding: EdgeInsets.all(6.w),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.4),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                          onPressed: () => context.pop(),
                        ),
                      ),
                    ],
                  ),
              ),

              // 2. Scrollable content body
              Expanded(
                child: CustomScrollView(
                slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Quick stats row
                      _buildMetricsRow(resolvedPlan, primaryColor),
                      SizedBox(height: 20.h),

                      // Programme Overview Card
                      _buildSectionTitle('Programme overview', Icons.info_outline_rounded),
                      SizedBox(height: 8.h),
                      Container(
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: ColorManager.surface,
                          boxShadow: ColorManager.cardShadow,
                          borderRadius: BorderRadius.circular(AppRadius.tile.r),
                          border: Border.all(color: ColorManager.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              resolvedPlan.description,
                              style: TextStyle(
                                color: ColorManager.textSecondary,
                                fontSize: 13.sp,
                                height: 1.45,
                              ),
                            ),
                            SizedBox(height: 14.h),
                            Text(
                              'Key highlights',
                              style: TextStyle(
                                color: ColorManager.textPrimary,
                                fontSize: 13.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            ...resolvedPlan.highlights.map(
                              (h) => Padding(
                                padding: EdgeInsets.only(bottom: 6.h),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: primaryColor,
                                      size: 15.sp,
                                    ),
                                    SizedBox(width: 8.w),
                                    Expanded(
                                      child: Text(
                                        h,
                                        style: TextStyle(
                                          color: ColorManager.textSecondary,
                                          fontSize: 12.sp,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20.h),

                      // Beginner Onboarding Guide (when viewing beginner programme)
                      if (resolvedPlan.id == 'beginner_fitness_30') ...[
                        _buildSectionTitle('Beginner guide: what to expect', Icons.school_rounded),
                        SizedBox(height: 8.h),
                        _buildBeginnerGuideCard(resolvedPlan, primaryColor),
                        SizedBox(height: 20.h),
                      ],

                      // Weight Loss Programme Guide (when viewing weight loss programme)
                      if (resolvedPlan.id == 'weight_loss_60') ...[
                        _buildSectionTitle('Weight loss guide: what to expect', Icons.local_fire_department_rounded),
                        SizedBox(height: 8.h),
                        _buildWeightLossGuideCard(context, resolvedPlan, primaryColor),
                        SizedBox(height: 20.h),
                      ],

                      // Muscle Gain Programme Guide (when viewing muscle building programme)
                      if (resolvedPlan.id == 'muscle_building_90') ...[
                        _buildSectionTitle('Muscle gain guide: what to expect', Icons.fitness_center_rounded),
                        SizedBox(height: 8.h),
                        _buildMuscleGainGuideCard(context, resolvedPlan, primaryColor),
                        SizedBox(height: 20.h),
                      ],

                      // Strength Building Programme Guide (when viewing strength programme)
                      if (resolvedPlan.id == 'strength_12_week') ...[
                        _buildSectionTitle('Strength guide: what to expect', Icons.emoji_events_rounded),
                        SizedBox(height: 8.h),
                        _buildStrengthGuideCard(context, resolvedPlan, primaryColor),
                        SizedBox(height: 20.h),
                      ],

                      // Curriculum Phases & Weeks Breakdown
                      _buildSectionTitle('Curriculum roadmap', Icons.timeline_rounded),
                      SizedBox(height: 8.h),
                      ...resolvedPlan.phases.map(
                        (phase) => Padding(
                          padding: EdgeInsets.only(bottom: 12.h),
                          child: _buildPhaseCard(phase, primaryColor),
                        ),
                      ),
                      SizedBox(height: 20.h),

                      // Milestones Roadmap
                      _buildSectionTitle('Milestone checkpoints', Icons.flag_rounded),
                      SizedBox(height: 8.h),
                      _buildMilestonesCard(resolvedPlan, primaryColor),
                      SizedBox(height: 30.h),
                    ],
                  ),
                ),
              ),
                ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: Consumer<TransformationProvider>(
        builder: (context, provider, _) {
          final activeState = provider.activeTransformation;
          final isCurrentPlanActive = activeState != null &&
              activeState.isActive &&
              activeState.planId == resolvedPlan.id;

          return Container(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
            decoration: BoxDecoration(
              color: ColorManager.surface,
              border: Border(
                top: BorderSide(color: ColorManager.divider, width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('plan_detail_bottom_cta'),
                  onPressed: () => _handlePlanAction(
                    context,
                    provider,
                    resolvedPlan,
                    isCurrentPlanActive,
                  ),
                  icon: Icon(
                    isCurrentPlanActive
                        ? Icons.play_arrow_rounded
                        : (isPremium
                            ? Icons.fitness_center_rounded
                            : Icons.lock_outline_rounded),
                    color: Colors.white,
                    size: 18.sp,
                  ),
                  label: Text(
                    // Free users: say plainly that this opens Pro.
                    isCurrentPlanActive
                        ? 'Continue day ${activeState.currentDay}'
                        : (isPremium ? 'Start this plan' : 'Unlock this plan with Pro'),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button.r),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
    );
  }

  void _handlePlanAction(
    BuildContext context,
    TransformationProvider provider,
    TransformationPlanBlueprint plan,
    bool isCurrentActive,
  ) {
    final isPremium =
        Provider.of<SubscriptionProvider?>(context, listen: false)?.isPremium ??
            false;

    if (!isPremium) {
      context.push(Routes.premiumScreen);
      return;
    }

    if (isCurrentActive) {
      context.push(Routes.transformationRoadmapRoute);
      return;
    }

    context.push(
      '${Routes.transformationOnboardingRoute}?planId=${plan.id}',
      extra: plan,
    );
  }

  Widget _buildBeginnerGuideCard(TransformationPlanBlueprint plan, Color primaryColor) {
    final guideItems = [
      {
        'title': '3 workouts a week',
        'desc': 'Manageable 25–35 min sessions designed to build consistency without burnout.',
        'icon': Icons.calendar_today_rounded,
      },
      {
        'title': '4 recovery and rest days',
        'desc': 'Scheduled 20-min walks, mobility stretches, and 2.5L daily hydration protect your joints.',
        'icon': Icons.self_improvement_rounded,
      },
      {
        'title': 'Home or gym',
        'desc': 'Zero mandatory gym gear. Perform movements with bodyweight at home or light dumbbells at the gym.',
        'icon': Icons.home_repair_service_rounded,
      },
      {
        'title': 'Guided workout tracking',
        'desc': 'HD video demonstrations, built-in rest timers, and simple set and rep recording.',
        'icon': Icons.play_circle_fill_rounded,
      },
      {
        'title': 'Habits that last',
        'desc': 'After 30 days, movement feels natural and you graduate directly into Muscle Building, Fat Loss, or Strength.',
        'icon': Icons.emoji_events_rounded,
      },
    ];

    return Container(
      key: const Key('beginner_onboarding_guide_card'),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6.w),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lightbulb_rounded, color: primaryColor, size: 16.sp),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'Everything you need to know before starting',
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          ...guideItems.map((item) {
            return Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: EdgeInsets.only(top: 2.h),
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                      color: ColorManager.surfaceDark,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Icon(
                      item['icon'] as IconData,
                      color: primaryColor,
                      size: 14.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title'] as String,
                          style: TextStyle(
                            color: ColorManager.textPrimary,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          item['desc'] as String,
                          style: TextStyle(
                            color: ColorManager.textSecondary,
                            fontSize: 12.sp,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildWeightLossGuideCard(
    BuildContext context,
    TransformationPlanBlueprint plan,
    Color primaryColor,
  ) {
    final guideItems = [
      {
        'title': '4 training days a week',
        'desc': 'Structured split pairing compound resistance training with high-density conditioning (40–45 min).',
        'icon': Icons.fitness_center_rounded,
      },
      {
        'title': '3 recovery days',
        'desc': '1 active recovery day (8,000–10,000 steps) plus 2 full rest days so your body can recharge.',
        'icon': Icons.directions_walk_rounded,
      },
      {
        'title': 'Steady calorie deficit',
        'desc': 'Target a moderate ~15–20% caloric deficit with 2.0g protein/kg. No extreme starvation; preserve your muscle mass.',
        'icon': Icons.restaurant_rounded,
      },
      {
        'title': 'Daily water focus',
        'desc': 'Aim for 2.5L–3.0L water daily to support metabolic function, recovery, and natural appetite regulation.',
        'icon': Icons.water_drop_rounded,
      },
      {
        'title': 'Full progress tracking',
        'desc': 'Measured via weekly weigh-in check-ins, body measurements, and gym strength retention.',
        'icon': Icons.analytics_rounded,
      },
      {
        'title': 'Abs need fat loss too',
        'desc': 'Ab exercises build core strength, but overall caloric deficit reveals definition. Spot reduction is a myth.',
        'icon': Icons.lightbulb_rounded,
      },
    ];

    return Container(
      key: const Key('weight_loss_onboarding_guide_card'),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6.w),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.local_fire_department_rounded, color: primaryColor, size: 16.sp),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  '60-day fat loss: science & guidelines',
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          ...guideItems.map((item) {
            return Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: EdgeInsets.only(top: 2.h),
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                      color: ColorManager.surfaceDark,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Icon(
                      item['icon'] as IconData,
                      color: primaryColor,
                      size: 14.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title'] as String,
                          style: TextStyle(
                            color: ColorManager.textPrimary,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          item['desc'] as String,
                          style: TextStyle(
                            color: ColorManager.textSecondary,
                            fontSize: 12.sp,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          SizedBox(height: 6.h),

          // Six-Pack Challenge Companion Action
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: ColorManager.surfaceDark,
              borderRadius: BorderRadius.circular(AppRadius.small.r),
              border: Border.all(color: ColorManager.divider),
            ),
            child: Row(
              children: [
                Icon(Icons.bolt_rounded, color: primaryColor, size: 20.sp),
                SizedBox(width: 8.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Want focused core training?',
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Pair with the 30-day six-pack challenge.',
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('explore_six_pack_from_detail_btn'),
                  onPressed: () => context.push(Routes.sixPackChallengeRoute),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                    foregroundColor: primaryColor,
                  ),
                  child: const Text('View abs', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMuscleGainGuideCard(
    BuildContext context,
    TransformationPlanBlueprint plan,
    Color primaryColor,
  ) {
    final guideItems = [
      {
        'title': '4–5 training days a week',
        'desc': 'Structured Upper/Lower and Push-Pull-Legs periodization (40–50 min) engineered for maximum mechanical tension.',
        'icon': Icons.fitness_center_rounded,
      },
      {
        'title': 'Add weight over time',
        'desc': 'Add 1–2 reps within your target bracket (6–12 reps) before increasing load (+${Units.loadStepText(1.25, 2.5)}). The app logs your previous weights.',
        'icon': Icons.trending_up_rounded,
      },
      {
        'title': 'Planned lighter weeks',
        'desc': 'Weeks 4 and 8 drop to 2 easy sets per exercise so you recover and keep growing.',
        'icon': Icons.healing_rounded,
      },
      {
        'title': 'Small calorie surplus (10–15%)',
        'desc': 'Eat 250–400 kcal above maintenance and about 2 g protein per kg of bodyweight to grow muscle.',
        'icon': Icons.restaurant_rounded,
      },
      {
        'title': 'Gym or home equipment',
        'desc': 'Designed for barbell, dumbbell, cable, and machine equipment with automatic dumbbell alternatives for home lifters.',
        'icon': Icons.home_repair_service_rounded,
      },
      {
        'title': 'Rest so muscles grow',
        'desc': 'Aim for 7–8 hours of sleep. Muscles grow while you rest, not while you lift.',
        'icon': Icons.nightlight_round,
      },
    ];

    return Container(
      key: const Key('muscle_gain_onboarding_guide_card'),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6.w),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.bolt_rounded, color: primaryColor, size: 16.sp),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  '90-day muscle growth: science & overload guidelines',
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          ...guideItems.map((item) {
            return Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: EdgeInsets.only(top: 2.h),
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                      color: ColorManager.surfaceDark,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Icon(
                      item['icon'] as IconData,
                      color: primaryColor,
                      size: 14.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title'] as String,
                          style: TextStyle(
                            color: ColorManager.textPrimary,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          item['desc'] as String,
                          style: TextStyle(
                            color: ColorManager.textSecondary,
                            fontSize: 12.sp,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          SizedBox(height: 6.h),

          // Bulking Diet Companion Action
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: ColorManager.surfaceDark,
              borderRadius: BorderRadius.circular(AppRadius.small.r),
              border: Border.all(color: ColorManager.divider),
            ),
            child: Row(
              children: [
                Icon(Icons.restaurant_rounded, color: ColorManager.calorieText, size: 20.sp),
                SizedBox(width: 8.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Need bulking nutrition guidance?',
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Target 1.8–2.2g protein/kg and clean surplus with Bulking Diet.',
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('explore_bulking_diet_from_detail_btn'),
                  onPressed: () => context.push(Routes.bulkingDietRoute),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                    foregroundColor: primaryColor,
                  ),
                  child: const Text('Bulking diet', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          SizedBox(height: 8.h),

          // Strength Analytics Companion Action
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: ColorManager.surfaceDark,
              borderRadius: BorderRadius.circular(AppRadius.small.r),
              border: Border.all(color: ColorManager.divider),
            ),
            child: Row(
              children: [
                Icon(Icons.trending_up_rounded, color: ColorManager.primaryText, size: 20.sp),
                SizedBox(width: 8.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Track estimated max & overload progress',
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Monitor personal records and strength curves.',
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('explore_strength_from_detail_btn'),
                  onPressed: () => context.push(Routes.strengthAnalyticsRoute),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                    foregroundColor: primaryColor,
                  ),
                  child: const Text('View estimated max', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStrengthGuideCard(
    BuildContext context,
    TransformationPlanBlueprint plan,
    Color primaryColor,
  ) {
    final guideItems = [
      {
        'title': 'Strength vs. muscle size',
        'desc': 'Strength training uses heavy sets of 3–5 reps to lift more. Muscle-size training uses more sets and reps.',
        'icon': Icons.offline_bolt_rounded,
      },
      {
        'title': 'Big lifts first',
        'desc': 'Built around squat, bench press, deadlift and overhead press, plus a few extra exercises.',
        'icon': Icons.fitness_center_rounded,
      },
      {
        'title': 'Rest 2–3 minutes between sets',
        'desc': 'Heavy sets take a lot out of you. Rest 2–3 full minutes so the next set stays fast and clean.',
        'icon': Icons.timer_rounded,
      },
      {
        'title': 'Form before heavy weight',
        'desc': 'Add ${Units.loadStepText(1.25, 2.5)} only when you hit all your reps with good form. Never trade form for weight.',
        'icon': Icons.trending_up_rounded,
      },
      {
        'title': 'Lighter weeks (weeks 4, 8 and 11)',
        'desc': 'Planned lighter weeks (deload weeks) of 3 easy sets let your body and joints recover.',
        'icon': Icons.healing_rounded,
      },
      {
        'title': 'Estimated max and personal bests',
        'desc': 'Gym Buddy estimates your one-rep max from your normal sets, so you never need to test a risky max lift.',
        'icon': Icons.analytics_rounded,
      },
    ];

    return Container(
      key: const Key('strength_onboarding_guide_card'),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6.w),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.emoji_events_rounded, color: primaryColor, size: 16.sp),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  '12-week strength: science & weight progression guidelines',
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          ...guideItems.map((item) {
            return Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: EdgeInsets.only(top: 2.h),
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                      color: ColorManager.surfaceDark,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Icon(
                      item['icon'] as IconData,
                      color: primaryColor,
                      size: 14.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title'] as String,
                          style: TextStyle(
                            color: ColorManager.textPrimary,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          item['desc'] as String,
                          style: TextStyle(
                            color: ColorManager.textSecondary,
                            fontSize: 12.sp,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          SizedBox(height: 6.h),

          // Strength Analytics & PR Vault Companion Action
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: ColorManager.surfaceDark,
              borderRadius: BorderRadius.circular(AppRadius.small.r),
              border: Border.all(color: ColorManager.divider),
            ),
            child: Row(
              children: [
                Icon(Icons.emoji_events_rounded, color: ColorManager.warningText, size: 20.sp),
                SizedBox(width: 8.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personal bests & estimated max progression',
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Track all-time big-lift records and estimated max curves.',
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('explore_strength_analytics_from_detail_btn'),
                  onPressed: () => context.push(Routes.strengthAnalyticsRoute),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                    foregroundColor: primaryColor,
                  ),
                  child: const Text('Personal bests', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          SizedBox(height: 8.h),

          // Workout History Companion Action
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: ColorManager.surfaceDark,
              borderRadius: BorderRadius.circular(AppRadius.small.r),
              border: Border.all(color: ColorManager.divider),
            ),
            child: Row(
              children: [
                Icon(Icons.fact_check_rounded, color: primaryColor, size: 20.sp),
                SizedBox(width: 8.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Inspect previous performance',
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Review past session logs, tonnage, and exercise history.',
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('explore_workout_history_from_detail_btn'),
                  onPressed: () => context.push(Routes.workoutHistoryRoute),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                    foregroundColor: primaryColor,
                  ),
                  child: const Text('History', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16.sp, color: ColorManager.primaryText),
        SizedBox(width: 6.w),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: ColorManager.textPrimary,
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricsRow(TransformationPlanBlueprint plan, Color primaryColor) {
    return Row(
      children: [
        Expanded(
          child: _buildMetricTile(
            'Duration',
            '${plan.durationDays} days',
            Icons.date_range_rounded,
            primaryColor,
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: _buildMetricTile(
            'Phases',
            '${plan.phases.length} phases',
            Icons.layers_rounded,
            primaryColor,
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: _buildMetricTile(
            'Difficulty',
            plan.difficulty.split(' ').first,
            Icons.fitness_center_rounded,
            primaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        boxShadow: ColorManager.cardShadow,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18.sp),
          SizedBox(height: 6.h),
          Text(
            value,
            style: TextStyle(
              color: ColorManager.textPrimary,
              fontSize: 12.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            label,
            style: TextStyle(
              color: ColorManager.textTertiary,
              fontSize: 12.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseCard(TransformationPhase phase, Color primaryColor) {
    return Material(
      color: ColorManager.surface,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: ColorManager.divider),
        ),
        child: Theme(
          data: ThemeData(dividerColor: Colors.transparent),
          child: ExpansionTile(
          initiallyExpanded: phase.phaseNumber == 1,
          iconColor: primaryColor,
          collapsedIconColor: ColorManager.textSecondary,
          title: Text(
            phase.phaseName,
            style: TextStyle(
              color: ColorManager.textPrimary,
              fontSize: 13.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Padding(
            padding: EdgeInsets.only(top: 2.h),
            child: Text(
              phase.description,
              style: TextStyle(
                color: ColorManager.textSecondary,
                fontSize: 12.sp,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 14.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  SizedBox(height: 4.h),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.restaurant_rounded, size: 13.sp, color: ColorManager.accentText),
                      SizedBox(width: 6.w),
                      Expanded(
                        child: Text(
                          'Nutrition: ${phase.nutritionFocus}',
                          style: TextStyle(
                            color: ColorManager.textSecondary,
                            fontSize: 12.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    'Weeks in this phase (${phase.weeks.length}):',
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  ...phase.weeks.map((w) => Padding(
                        padding: EdgeInsets.only(bottom: 6.h),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                          decoration: BoxDecoration(
                            color: ColorManager.surfaceDark,
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Row(
                            children: [
                              Text(
                                'Week ${w.weekNumber}:',
                                style: TextStyle(
                                  color: primaryColor,
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Expanded(
                                child: Text(
                                  w.focus,
                                  style: TextStyle(
                                    color: ColorManager.textSecondary,
                                    fontSize: 12.sp,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildMilestonesCard(TransformationPlanBlueprint plan, Color primaryColor) {
    final milestones = TransformationPlansData.createDefaultMilestones(plan);

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        boxShadow: ColorManager.cardShadow,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Column(
        children: milestones.map((m) {
          return Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    'Day ${m.triggerDay}',
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.title,
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        m.description,
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
