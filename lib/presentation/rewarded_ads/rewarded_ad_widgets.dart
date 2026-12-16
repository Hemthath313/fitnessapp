import 'dart:async';

import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_prompt.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_service.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_unlocks.dart';
import 'package:fitness_app/services/ad_consent_service.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// The subscription provider, or null on screens/tests without one.
SubscriptionProvider? maybeSubscription(BuildContext context,
    {bool listen = true}) {
  try {
    return Provider.of<SubscriptionProvider?>(context, listen: listen);
  } on ProviderNotFoundException {
    return null;
  }
}

/// Small "Watch ad to view for 24h" button under a Pro lock. Renders nothing
/// where no rewarded ad can play. Calls [onUnlocked] after the pass is saved.
class RewardedPassButton extends StatelessWidget {
  const RewardedPassButton({
    super.key,
    required this.feature,
    required this.onUnlocked,
    this.label = 'Watch ad to view for 24h',
    this.duration = const Duration(hours: 24),
    this.earlyDismissMessage = 'Watch the full video ad to unlock this for 24 hours.',
  });

  final String feature;
  final VoidCallback onUnlocked;
  final String label;
  final Duration duration;
  final String earlyDismissMessage;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AdConsentService.adsReady,
      builder: (context, _, __) {
        if (!RewardedAdService.isOfferable) return const SizedBox.shrink();
        return TextButton.icon(
          key: Key('rewarded_pass_button_$feature'),
          onPressed: () async {
            final rewarded = await runRewardedAdFlow(
              context,
              earlyDismissMessage: earlyDismissMessage,
            );
            if (!rewarded) return;
            await RewardedUnlocks.grantPass(feature, duration);
            onUnlocked();
          },
          icon: Icon(Icons.play_circle_outline_rounded,
              size: 16.sp, color: ColorManager.primaryText),
          label: Text(
            label,
            style: TextStyle(
              color: ColorManager.primaryText,
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      },
    );
  }
}

enum RewardedChoice { watchAd, goPro }

/// Bottom sheet offering "watch a video" next to "see Pro plans". Returns
/// the choice, or null when dismissed. The caller runs the ad afterwards,
/// so feedback snackbars are never hidden under the sheet.
Future<RewardedChoice?> showRewardedChoiceSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String watchLabel,
  IconData icon = Icons.lock_rounded,
}) {
  RewardedAdService.load();
  return showModalBottomSheet<RewardedChoice>(
    context: context,
    backgroundColor: ColorManager.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 12.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: ColorManager.premium, size: 20.sp),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              message,
              style: TextStyle(color: ColorManager.textSecondary, fontSize: 13.sp),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('rewarded_choice_watch_ad'),
                onPressed: () =>
                    Navigator.of(sheetContext).pop(RewardedChoice.watchAd),
                icon: Icon(Icons.play_circle_outline_rounded, size: 18.sp),
                label: Text(watchLabel),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorManager.primary,
                  foregroundColor: ColorManager.onMint,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const Key('rewarded_choice_go_pro'),
                onPressed: () =>
                    Navigator.of(sheetContext).pop(RewardedChoice.goPro),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ColorManager.primaryText,
                  side: BorderSide(color: ColorManager.primary),
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                ),
                child: const Text('See Pro plans'),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text('Not now',
                    style: TextStyle(color: ColorManager.textSecondary)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// "Try Pro plans for 24 hours" with one rewarded ad, once a week:
/// unlocks Workout Splits and the Plan Builder (generate + save).
class ProPlansTrial {
  ProPlansTrial._();

  static const String feature = 'pro_plans';
  static const Duration duration = Duration(hours: 24);
  static const Duration cooldown = Duration(days: 7);

  static Future<bool> isActive() => RewardedUnlocks.hasPass(feature);

  /// True when the ad trial can be offered right now.
  static Future<bool> canOffer() async =>
      RewardedAdService.isOfferable &&
      await RewardedUnlocks.cooledDown(feature, cooldown);

  /// Offers the trial (or the paywall). Returns true only when the trial was
  /// just unlocked. Falls back to the paywall when no trial can be offered.
  static Future<bool> offer(BuildContext context) async {
    if (!await canOffer()) {
      if (context.mounted) context.push(Routes.premiumScreen);
      return false;
    }
    if (!context.mounted) return false;
    final choice = await showRewardedChoiceSheet(
      context,
      title: 'Try Pro plans for 24 hours',
      message:
          'Watch one short video to unlock Workout Splits and the Plan Builder '
          '(build and save your weekly plan) for 24 hours. Available once a week. '
          'Pro unlocks them for good, with no ads.',
      watchLabel: 'Watch video, unlock 24h',
      icon: Icons.fitness_center_rounded,
    );
    if (!context.mounted) return false;
    if (choice == RewardedChoice.goPro) {
      context.push(Routes.premiumScreen);
      return false;
    }
    if (choice != RewardedChoice.watchAd) return false;
    final rewarded = await runRewardedAdFlow(
      context,
      earlyDismissMessage: 'Watch the full video ad to unlock Pro plans.',
    );
    if (!rewarded) return false;
    await RewardedUnlocks.grantPass(feature, duration);
    return true;
  }
}

/// Offer on the workout finish screen: watch one video, no banners or
/// after-workout ad breaks for 4 hours (once every 3 days). Free users only;
/// renders nothing for Pro, when no ad can play, while a pass is already
/// running, or during cooldown.
class AdFreePassCard extends StatefulWidget {
  const AdFreePassCard({super.key, this.hideWhile});

  /// When this resolves to true the card stays hidden, so a screen shows at
  /// most one extra card (e.g. the reminder opt-in takes priority).
  final Future<bool> Function()? hideWhile;

  @override
  State<AdFreePassCard> createState() => _AdFreePassCardState();
}

class _AdFreePassCardState extends State<AdFreePassCard> {
  bool _watching = false;
  bool _hidden = false;
  bool _cooledDown = true;

  @override
  void initState() {
    super.initState();
    final hideWhile = widget.hideWhile;
    if (hideWhile != null) {
      // Hidden until we know another card isn't taking this spot.
      _hidden = true;
      hideWhile().then((hide) {
        if (mounted && !hide) setState(() => _hidden = false);
      }).catchError((_) {
        if (mounted) setState(() => _hidden = false);
      });
    }
    unawaited(AdFreePass.ensureLoaded());
    AdFreePass.canOffer().then((ok) {
      if (mounted && !ok) setState(() => _cooledDown = false);
    });
    final sub = maybeSubscription(context, listen: false);
    if (sub != null && !sub.isPremium && RewardedAdService.isOfferable) {
      RewardedAdService.load();
    }
  }

  Future<void> _watch() async {
    if (_watching) return;
    setState(() => _watching = true);
    final messenger = ScaffoldMessenger.of(context);
    final rewarded = await runRewardedAdFlow(
      context,
      earlyDismissMessage:
          'Watch the full video ad to go ad-free for 4 hours.',
    );
    if (rewarded) {
      await AdFreePass.grant();
      if (mounted) setState(() => _cooledDown = false);
      messenger.showSnackBar(
        SnackBar(
          key: const Key('ad_free_pass_granted_snackbar'),
          content: const Text('Ad-free for the next 4 hours. Enjoy!'),
          backgroundColor: ColorManager.success,
        ),
      );
    }
    if (mounted) setState(() => _watching = false);
  }

  @override
  Widget build(BuildContext context) {
    final sub = maybeSubscription(context);
    if (_hidden || !_cooledDown || sub == null || sub.isPremium) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<DateTime?>(
      valueListenable: AdFreePass.activeUntil,
      builder: (context, _, __) {
        if (AdFreePass.isActive || !RewardedAdService.isOfferable) {
          return const SizedBox.shrink();
        }
        return Container(
          key: const Key('ad_free_pass_card'),
          margin: EdgeInsets.only(top: 12.h),
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: ColorManager.surface,
            borderRadius: BorderRadius.circular(AppRadius.tile.r),
            border: Border.all(color: ColorManager.divider),
          ),
          child: Row(
            children: [
              Icon(Icons.block_rounded, color: ColorManager.primaryText, size: 22.sp),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Go ad-free for 4 hours',
                      style: TextStyle(
                        color: ColorManager.textPrimary,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Watch one short video: no banners or ad breaks for 4 hours.',
                      style: TextStyle(color: ColorManager.textSecondary, fontSize: 12.sp),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              OutlinedButton(
                key: const Key('ad_free_pass_watch_button'),
                onPressed: _watching ? null : _watch,
                style: OutlinedButton.styleFrom(
                  foregroundColor: ColorManager.primaryText,
                  side: BorderSide(color: ColorManager.primary),
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                ),
                child: Text('Watch',
                    style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    );
  }
}
