import 'package:fitness_app/utils/managers/string_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the paywall needs when it is shown at the end of onboarding, right
/// after the "Your plan is ready" screen. Passed through the router `extra`.
class OnboardingPaywallArgs {
  const OnboardingPaywallArgs({
    required this.goal,
    required this.calories,
    required this.buildWorkout,
  });

  /// One of [StringsManager.lose], [StringsManager.maintain],
  /// [StringsManager.gain].
  final String goal;

  /// Daily calorie target already adjusted for the goal.
  final double calories;

  /// True when the user tapped "Build my first workout" on the plan screen,
  /// so we continue to the workout builder after the paywall.
  final bool buildWorkout;

  /// Goal-specific line for the paywall header. The calorie target itself
  /// is free, so the copy only claims what Pro adds on top of it.
  String get pitch {
    if (goal == StringsManager.lose) {
      return 'Pro adds a guided fat-loss programme, meal plans and calorie '
          'tracking to help you hit it every day.';
    }
    if (goal == StringsManager.gain) {
      return 'Pro adds a muscle-building programme, bulking meal plans and '
          'calorie tracking to help you hit it every day.';
    }
    return 'Pro adds guided programmes, meal plans and calorie tracking to '
        'help you stay on track.';
  }
}

/// The one-time paywall at the end of onboarding.
///
/// Shown once per account, only to free users, and only when the store
/// returned plans to show. It is always skippable ("Continue with Free" and
/// the close button), because the free tier is a real product.
class OnboardingPaywall {
  OnboardingPaywall._();

  static const String _seenPrefix = 'onboarding_paywall_seen_';

  @visibleForTesting
  static String seenKey(String uid) => '$_seenPrefix$uid';

  static Future<bool> shouldShow({
    required bool isPremium,
    required String? uid,
    required bool hasPlans,
  }) async {
    if (isPremium || !hasPlans || uid == null || uid.isEmpty) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      return !(prefs.getBool(seenKey(uid)) ?? false);
    } catch (_) {
      return false;
    }
  }

  static Future<void> markSeen(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(seenKey(uid), true);
    } catch (_) {}
  }
}
