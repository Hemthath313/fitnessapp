import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_service.dart';
import 'package:fitness_app/services/ad_consent_service.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

/// Opt-in offer for free users with a running streak: watch a short
/// rewarded ad to get one extra streak freeze this month.
///
/// Shows only when a freeze can be earned (once a week, at most
/// [StatisticsProvider.maxAdFreezesPerMonth] a month) and an ad is already
/// loaded, so tapping never leads to a spinner or an empty promise.
/// Renders nothing otherwise.
class StreakFreezeRewardCard extends StatefulWidget {
  /// False when the parent already adds the page gutter (Progress tab).
  final bool padded;

  const StreakFreezeRewardCard({super.key, this.padded = true});

  @override
  State<StreakFreezeRewardCard> createState() => _StreakFreezeRewardCardState();
}

class _StreakFreezeRewardCardState extends State<StreakFreezeRewardCard> {
  bool _watching = false;

  @override
  void initState() {
    super.initState();
    AdConsentService.adsReady.addListener(_maybeLoad);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeLoad());
  }

  @override
  void dispose() {
    AdConsentService.adsReady.removeListener(_maybeLoad);
    super.dispose();
  }

  static T? _maybe<T>(BuildContext context, {bool listen = true}) {
    try {
      return Provider.of<T>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  bool _eligible(SubscriptionProvider? sub, StatisticsProvider? stats) =>
      sub != null &&
      stats != null &&
      !sub.isPremium &&
      stats.currentStreak > 0 &&
      stats.canEarnFreezeFromAd;

  /// Preload an ad only for users who would actually see the offer.
  void _maybeLoad() {
    if (!mounted) return;
    final sub = _maybe<SubscriptionProvider>(context, listen: false);
    final stats = _maybe<StatisticsProvider>(context, listen: false);
    if (_eligible(sub, stats)) RewardedAdService.load();
  }

  Future<void> _watch(StatisticsProvider stats) async {
    if (_watching) return;
    setState(() => _watching = true);
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await RewardedAdService.showAndAwaitReward();
    if (outcome == RewardedAdOutcome.rewarded &&
        await stats.grantFreezeFromAd()) {
      final left = stats.freezesLeftThisMonth;
      messenger.showSnackBar(
        SnackBar(
          key: const Key('streak_freeze_earned_snackbar'),
          content: Text(
            'Streak freeze added. You have $left left this month.',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: ColorManager.success,
        ),
      );
    } else if (outcome == RewardedAdOutcome.dismissedEarly) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Watch the full video ad to earn your streak freeze.'),
        ),
      );
    } else if (outcome == RewardedAdOutcome.failed) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Couldn't play the video ad. please try again in a moment."),
        ),
      );
    }
    // notReady (e.g. the preloaded ad expired): the card hides itself and
    // preloads a fresh ad, so there's nothing to tell the user.
    if (mounted) setState(() => _watching = false);
  }

  @override
  Widget build(BuildContext context) {
    final sub = _maybe<SubscriptionProvider>(context);
    final stats = _maybe<StatisticsProvider>(context);
    if (!_eligible(sub, stats)) return const SizedBox.shrink();
    final streakStats = stats!;

    return ValueListenableBuilder<bool>(
      valueListenable: RewardedAdService.ready,
      builder: (context, ready, _) {
        if (!ready) {
          // Became eligible after start-up (stats loaded later): preload.
          WidgetsBinding.instance
              .addPostFrameCallback((_) => RewardedAdService.load());
          return const SizedBox.shrink();
        }
        return Padding(
          padding: EdgeInsets.symmetric(
              horizontal: widget.padded ? 20.w : 0, vertical: 4.h),
          child: Container(
            key: const Key('streak_freeze_reward_card'),
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: ColorManager.surface,
              borderRadius: BorderRadius.circular(AppRadius.tile.r),
              border: Border.all(color: ColorManager.water.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: ColorManager.water.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.small.r),
                  ),
                  child: Icon(Icons.ac_unit_rounded,
                      color: ColorManager.water, size: 20.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Protect your ${streakStats.currentStreak}-day streak',
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Watch a short video ad to get +1 extra streak freeze this month.',
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                OutlinedButton(
                  key: const Key('streak_freeze_watch_ad_button'),
                  onPressed: _watching ? null : () => _watch(streakStats),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ColorManager.primaryText,
                    side: BorderSide(color: ColorManager.primary),
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button.r),
                    ),
                  ),
                  child: Text(
                    'Watch ad (+1)',
                    style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
