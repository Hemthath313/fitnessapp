import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_service.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_unlocks.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:flutter/material.dart';

/// Shared UX flow for opt-in rewarded ad hooks.
///
/// Ensures the user gets clear loading feedback if the ad isn't preloaded yet,
/// never receives a reward if they dismiss the ad early, and sees helpful
/// feedback when an ad isn't available.
Future<bool> runRewardedAdFlow(
  BuildContext context, {
  String loadingMessage = 'Loading short video ad...',
  String earlyDismissMessage =
      'Watch the full video ad to unlock your reward.',
  String unavailableMessage =
      'No video ad is available right now. Please try again in a moment.',
  String dailyCapMessage =
      "You've watched today's maximum of video ads. Come back tomorrow, or go Pro for no limits.",
  bool preloadNext = true,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  // Captured up front so the loading dialog can always be closed, even if
  // [context] is unmounted while the ad loads.
  final navigator = Navigator.of(context, rootNavigator: true);

  if (!RewardedAdService.isOfferable) {
    messenger.showSnackBar(SnackBar(content: Text(unavailableMessage)));
    return false;
  }

  // Global cap across every rewarded placement.
  if (!await RewardedUnlocks.underDailyCap()) {
    messenger.showSnackBar(SnackBar(content: Text(dailyCapMessage)));
    return false;
  }
  if (!context.mounted) return false;

  if (!RewardedAdService.isReadyOrMocked) {
    var dialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: ColorManager.surface,
          content: Row(
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: ColorManager.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  loadingMessage,
                  style: TextStyle(color: ColorManager.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((_) => dialogOpen = false);

    final loaded = await RewardedAdService.loadAndWait(ignoreCooldown: true);
    if (dialogOpen) navigator.pop();
    if (!loaded) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(unavailableMessage),
        ),
      );
      return false;
    }
  }

  final outcome =
      await RewardedAdService.showAndAwaitReward(preloadNext: preloadNext);

  switch (outcome) {
    case RewardedAdOutcome.rewarded:
      return true;
    case RewardedAdOutcome.dismissedEarly:
      messenger.showSnackBar(
        SnackBar(
          content: Text(earlyDismissMessage),
        ),
      );
      return false;
    case RewardedAdOutcome.notReady:
    case RewardedAdOutcome.failed:
      messenger.showSnackBar(
        SnackBar(
          content: Text(unavailableMessage),
        ),
      );
      return false;
  }
}
