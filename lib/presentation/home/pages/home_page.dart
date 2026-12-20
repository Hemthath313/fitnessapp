import 'package:fitness_app/presentation/banner_ads/banner_ad_service.dart';
import 'package:fitness_app/presentation/consumption/providers/consumption_provider.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/home/widgets/achievements_widget.dart';
import 'package:fitness_app/presentation/home/widgets/today_progress_card.dart';
import 'package:fitness_app/presentation/home/widgets/home_ai_routine_card.dart';
import 'package:fitness_app/presentation/home/widgets/today_health_snapshot_widget.dart';
import 'package:fitness_app/presentation/home/widgets/today_programme_line.dart';
import 'package:fitness_app/presentation/home/widgets/today_quick_actions.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/value_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    Provider.of<ConsumptionProvider>(context, listen: false)
        .getConsumedCalories();
    Provider.of<StatisticsProvider>(context, listen: false).getWeeklyStats();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForNewAchievements();
      _statsForNotice =
          Provider.of<StatisticsProvider>(context, listen: false)
            ..addListener(_showFreezeNoticeIfAny);
      _showFreezeNoticeIfAny();
    });
  }

  StatisticsProvider? _statsForNotice;

  @override
  void dispose() {
    _statsForNotice?.removeListener(_showFreezeNoticeIfAny);
    super.dispose();
  }

  /// Tells the user once when a streak freeze saved their streak.
  void _showFreezeNoticeIfAny() {
    if (!mounted) return;
    final stats = _statsForNotice;
    if (stats == null) return;
    final day = stats.consumeFreezeNotice();
    if (day == null) return;
    final left = stats.freezesLeftThisMonth;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
      key: const Key('streak_freeze_used_snackbar'),
      behavior: SnackBarBehavior.floating,
      backgroundColor: ColorManager.surfaceLight,
      duration: const Duration(seconds: 5),
      content: Row(
        children: [
          Icon(Icons.ac_unit_rounded, color: ColorManager.waterText, size: 18.sp),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              'A streak freeze saved your ${stats.currentStreak}-day streak. '
              '$left left this month.',
              style: TextStyle(color: ColorManager.textPrimary, fontSize: 13.sp),
            ),
          ),
        ],
      ),
    ));
  }

  /// Pull-to-refresh: reloads today's calories and water, the weekly stats and
  /// the profile data behind the snapshot. One failing source (for example
  /// offline) never blocks the others, and the spinner always completes.
  Future<void> refresh() async {
    final consumption =
        Provider.of<ConsumptionProvider>(context, listen: false);
    final stats = Provider.of<StatisticsProvider>(context, listen: false);
    final home = Provider.of<HomeProvider>(context, listen: false);

    Future<void> safely(Future<dynamic> Function() load) async {
      try {
        await load();
      } catch (e) {
        debugPrint('Home refresh skipped a source: $e');
      }
    }

    await Future.wait([
      safely(consumption.getConsumedCalories),
      safely(consumption.fetchAndSetWater),
      safely(stats.getWeeklyStats),
      safely(home.fetchUserData),
    ]);
    if (mounted) _checkForNewAchievements();
  }

  void _checkForNewAchievements() {
    final stats = Provider.of<StatisticsProvider>(context, listen: false);
    final newlyUnlocked = stats.consumeNewlyUnlocked();
    for (final id in newlyUnlocked) {
      try {
        final def = allAchievements.firstWhere((a) => a.id == id);
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) showAchievementUnlockDialog(context, def);
        });
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) => _buildFocusedCompanionLayout();

  /// Focused Daily Companion Dashboard
  Widget _buildFocusedCompanionLayout() {
    return SafeArea(
      bottom: true,
      child: RefreshIndicator(
        color: ColorManager.primary,
        backgroundColor: ColorManager.surface,
        onRefresh: refresh,
        child: SingleChildScrollView(
          // Always scrollable so the pull gesture works even when the content
          // happens to fit on a tall screen.
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: SizeManager.s8.h),

              // Today tab: one question ("what do I do now?"), answered top
              // down. Cards only for things you tap; no repeated numbers.
              // 1. The workout: status, big name, one button, week as dots.
              const HomeAiRoutineCard(),
              SizedBox(height: SizeManager.s20.h),

              // 2. Log anything in one tap: water, meal, weight, past workout.
              const TodayQuickActions(),
              SizedBox(height: SizeManager.s16.h),

              // 3. Water and calories: one number each, with its target.
              const TodayHealthSnapshotWidget(),
              SizedBox(height: SizeManager.s16.h),

              // 4. Banner ad (free users only), between content and never
              //    next to the bottom bar.
              PremiumAwareBannerAd(
                pageName: 'home',
                framed: true,
                margin: EdgeInsets.fromLTRB(20.w, 0, 20.w, SizeManager.s16.h),
              ),

              // 5. Your progress: last workout, latest best lift, weight
              //    change. Hidden until the first workout. Opens Progress.
              const TodayProgressCard(),

              // 6. One quiet row to programmes and challenges (in Train).
              const TodayProgrammeLine(),
              SizedBox(height: SizeManager.s24.h),
            ],
          ),
        ),
      ),
    );
  }
}
