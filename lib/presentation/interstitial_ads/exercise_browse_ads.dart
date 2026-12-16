import 'dart:async';

import 'package:fitness_app/presentation/banner_ads/banner_ad_service.dart';
import 'package:fitness_app/presentation/interstitial_ads/interstitial_ad_service.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Ads for exercise-library screens (body-part lists, cardio, recovery).
///
/// * A banner sits under the list (hidden for Pro / ad-free pass).
/// * Opening an exercise counts toward the browsing interstitial
///   ([noteExerciseViewed]); the ad itself only shows when the user leaves
///   the list ([ExerciseBrowseExit]), never over an exercise.

/// Screens or tests without a SubscriptionProvider count as Pro: no ads.
bool _isPremium(BuildContext context) =>
    maybeSubscription(context, listen: false)?.isPremium ?? true;

/// Call when an exercise's details are opened from the library.
void noteExerciseViewed(BuildContext context) {
  unawaited(InterstitialAdService.onExerciseViewed(isPremium: _isPremium(context)));
}

/// Wrap an exercise-library screen: when the user goes back, the capped
/// browsing interstitial may show (only if one is due and already loaded).
class ExerciseBrowseExit extends StatelessWidget {
  const ExerciseBrowseExit({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) return;
        final premium = _isPremium(context);
        // After the back transition, so the ad never covers the list.
        Future.delayed(const Duration(milliseconds: 350), () {
          InterstitialAdService.showIfDueAfterBrowsing(isPremium: premium);
        });
      },
      child: child,
    );
  }
}

/// Banner for the bottom of an exercise-library screen
/// (use as `Scaffold.bottomNavigationBar`). Collapses to nothing for Pro.
class ExerciseBrowseBanner extends StatelessWidget {
  const ExerciseBrowseBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return PremiumAwareBannerAd(
      pageName: 'explore',
      margin: EdgeInsets.only(
        top: 4.h,
        bottom: MediaQuery.paddingOf(context).bottom + 4.h,
      ),
    );
  }
}
