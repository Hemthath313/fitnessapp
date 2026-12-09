import 'dart:async';

import 'package:fitness_app/presentation/rewarded_ads/rewarded_unlocks.dart';
import 'package:fitness_app/services/ad_consent_service.dart';
import 'package:fitness_app/utils/ad_config.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Result of attempting to show a rewarded video ad.
enum RewardedAdOutcome {
  /// User watched enough of the ad to earn the reward.
  rewarded,

  /// User closed the ad before finishing; no reward should be granted.
  dismissedEarly,

  /// No ad was loaded/available to show.
  notReady,

  /// Ad failed to display.
  failed,
}

/// Manages preloading and showing a shared opt-in rewarded ad unit.
class RewardedAdService {
  RewardedAdService._();

  static RewardedAd? _ad;
  static DateTime? _loadedAt;
  static DateTime? _lastFailure;
  static Completer<bool>? _loadCompleter;

  /// AdMob expires a loaded rewarded ad after one hour; drop ours a little
  /// earlier so we never try to show a dead ad.
  static const Duration _maxAdAge = Duration(minutes: 55);

  /// Some ad networks report the reward just after the ad closes. Wait this
  /// long after a close without a reward before calling it an early dismiss.
  static const Duration _defaultRewardGrace = Duration(milliseconds: 600);
  @visibleForTesting
  static Duration rewardGrace = _defaultRewardGrace;

  /// Wait this long after a failed load before asking again (no-fill etc.).
  static const Duration _retryAfter = Duration(minutes: 2);

  /// True while an ad is loaded and ready to show.
  static final ValueNotifier<bool> ready = ValueNotifier<bool>(false);

  /// Whether a preloaded ad or test override is ready to display immediately.
  static bool get isReadyOrMocked =>
      testShowOverride != null || (ready.value && !_isStale);

  /// Whether an opt-in "watch an ad" offer should be shown at all: a
  /// rewarded unit exists for this platform and the ads SDK may run.
  /// Listen to [AdConsentService.adsReady] to rebuild when this changes.
  static bool get isOfferable =>
      testShowOverride != null ||
      testLoadOverride != null ||
      (AdConsentService.adsReady.value &&
          AdConfig.rewardedAdUnitId.isNotEmpty);

  static bool get _isStale {
    final loadedAt = _loadedAt;
    return _ad != null &&
        loadedAt != null &&
        DateTime.now().difference(loadedAt) > _maxAdAge;
  }

  /// Disposes a loaded ad that is too old to show.
  static void _dropStaleAd() {
    if (!_isStale) return;
    debugPrint('[Ads] rewarded ad expired, discarding');
    _ad?.dispose();
    _ad = null;
    _loadedAt = null;
    ready.value = false;
  }

  /// Optional test hook overriding ad playback in unit/widget tests.
  @visibleForTesting
  static Future<RewardedAdOutcome> Function()? testShowOverride;

  /// Optional test hook overriding ad loading in unit/widget tests.
  @visibleForTesting
  static Future<bool> Function()? testLoadOverride;

  /// Resets internal state between tests.
  @visibleForTesting
  static void resetForTesting() {
    _ad?.dispose();
    _ad = null;
    _loadedAt = null;
    _lastFailure = null;
    _loadCompleter = null;
    rewardGrace = _defaultRewardGrace;
    testShowOverride = null;
    testLoadOverride = null;
    ready.value = false;
  }

  /// Sets [ready] directly in tests when mocking an already-loaded ad.
  @visibleForTesting
  static void setReadyForTesting(bool isReady) {
    ready.value = isReady;
  }

  /// Preloads an ad if none is loaded. Does nothing before consent / SDK
  /// start, or when no rewarded unit is configured for this platform.
  static void load({bool ignoreCooldown = false}) {
    unawaited(loadAndWait(ignoreCooldown: ignoreCooldown));
  }

  /// Preloads an ad and resolves `true` once an ad is ready to show, or `false`
  /// on failure/timeout/unavailable unit.
  static Future<bool> loadAndWait({
    Duration timeout = const Duration(seconds: 6),
    bool ignoreCooldown = false,
  }) async {
    if (testLoadOverride != null) {
      final ok = await testLoadOverride!();
      ready.value = ok;
      return ok;
    }
    _dropStaleAd();
    if (_ad != null) {
      ready.value = true;
      return true;
    }
    if (_loadCompleter != null && !_loadCompleter!.isCompleted) {
      return _loadCompleter!.future.timeout(timeout, onTimeout: () => false);
    }
    if (!AdConsentService.adsReady.value) return false;
    final failedAt = _lastFailure;
    if (!ignoreCooldown &&
        failedAt != null &&
        DateTime.now().difference(failedAt) < _retryAfter) {
      return false;
    }
    final unitId = AdConfig.rewardedAdUnitId;
    if (unitId.isEmpty) {
      debugPrint('[Ads] no rewarded unit for this platform, skipping');
      return false;
    }

    final completer = _loadCompleter = Completer<bool>();
    debugPrint('[Ads] requesting rewarded ad ($unitId)');
    RewardedAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _lastFailure = null;
          _ad = ad;
          _loadedAt = DateTime.now();
          ready.value = true;
          debugPrint('[Ads] rewarded ad loaded');
          if (!completer.isCompleted) completer.complete(true);
        },
        onAdFailedToLoad: (error) {
          _lastFailure = DateTime.now();
          ready.value = false;
          debugPrint('[Ads] rewarded ad failed to load: '
              '${error.code} ${error.message}');
          if (!completer.isCompleted) completer.complete(false);
        },
      ),
    );
    return completer.future.timeout(timeout, onTimeout: () => false);
  }

  /// Shows a loaded rewarded ad and awaits the final [RewardedAdOutcome].
  static Future<RewardedAdOutcome> showAndAwaitReward({
    bool preloadNext = false,
  }) async {
    if (testShowOverride != null) {
      final outcome = await testShowOverride!();
      ready.value = false;
      if (outcome == RewardedAdOutcome.rewarded) {
        unawaited(RewardedUnlocks.recordAdWatched());
      }
      return outcome;
    }

    _dropStaleAd();
    final ad = _ad;
    if (ad == null) {
      if (preloadNext) load();
      return RewardedAdOutcome.notReady;
    }
    _ad = null;
    _loadedAt = null;
    ready.value = false;

    final completer = Completer<RewardedAdOutcome>();
    var earnedReward = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        void settle() {
          if (!completer.isCompleted) {
            completer.complete(
              earnedReward
                  ? RewardedAdOutcome.rewarded
                  : RewardedAdOutcome.dismissedEarly,
            );
          }
        }

        if (earnedReward) {
          settle();
        } else {
          // Give a late reward callback a moment to arrive.
          Future<void>.delayed(rewardGrace, settle);
        }
        if (preloadNext) load();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('[Ads] rewarded ad failed to show: ${error.message}');
        ad.dispose();
        if (!completer.isCompleted) {
          completer.complete(RewardedAdOutcome.failed);
        }
        if (preloadNext) load();
      },
    );

    try {
      await ad.show(onUserEarnedReward: (_, __) => earnedReward = true);
    } catch (e) {
      debugPrint('[Ads] rewarded ad show threw: $e');
      ad.dispose();
      if (!completer.isCompleted) {
        completer.complete(RewardedAdOutcome.failed);
      }
      if (preloadNext) load();
    }

    final outcome = await completer.future;
    // Counts toward the global daily cap (RewardedUnlocks.maxAdsPerDay).
    if (outcome == RewardedAdOutcome.rewarded) {
      unawaited(RewardedUnlocks.recordAdWatched());
    }
    return outcome;
  }

  /// Legacy callback wrapper for [showAndAwaitReward].
  static Future<void> show({
    required VoidCallback onReward,
    VoidCallback? onClosed,
  }) async {
    final outcome = await showAndAwaitReward();
    if (outcome == RewardedAdOutcome.rewarded) {
      onReward();
    }
    onClosed?.call();
  }
}
