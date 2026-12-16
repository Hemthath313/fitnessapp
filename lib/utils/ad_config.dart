import 'package:flutter/foundation.dart'; // For kDebugMode

class AdConfig {
  // Banner Ad Unit IDs
  static const String homeBannerAdUnitId =
      'ca-app-pub-5975958510203735/1854291738'; // dashboard-banner-ad
  static const String chatBannerAdUnitId =
      'ca-app-pub-5975958510203735/7057489281'; // was the chat page banner; now used for settings/more/profile
  static const String exploreBannerAdUnitId =
      'ca-app-pub-5975958510203735/7110487847'; // explore page banner-ad
  static const String workoutBannerAdUnitId =
      'ca-app-pub-5975958510203735/7217271380'; // workout page banner-ad

  // Interstitial Ad Unit ID - FIXED: Use proper interstitial ad unit ID
  static const String _interstitialAdUnitId =
      'ca-app-pub-5975958510203735/6257548519'; // interstitial-ad (confirm in AdMob it is an Interstitial unit)

  // iOS production ad units. The units above belong to the Android app in
  // AdMob and will not serve on iOS. Add an iOS app in AdMob, create a banner
  // and an interstitial unit for it and paste their IDs here (and put the iOS
  // app ID in ios/Runner/Info.plist -> GADApplicationIdentifier). While these
  // are empty, iOS release builds simply show no ads.
  static const String iosBannerAdUnitId = '';
  static const String iosInterstitialAdUnitId = '';

  // Google's test ad units (for debug builds). Each platform has its own;
  // Android IDs return no ads on iOS and vice versa.
  static const String testBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111'; // Android
  static const String testInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712'; // Android
  static const String iosTestBannerAdUnitId =
      'ca-app-pub-3940256099942544/2934735716';
  static const String iosTestInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/4411468910';

  // Rewarded ad units ("watch an ad for a streak freeze"). Create a
  // Rewarded unit in AdMob for each app and paste the IDs here. While a
  // platform's ID is empty, release builds hide the offer on that platform.
  static const String androidRewardedAdUnitId =
      'ca-app-pub-5975958510203735/4321139839';
  static const String iosRewardedAdUnitId = '';
  static const String testRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917'; // Android
  static const String iosTestRewardedAdUnitId =
      'ca-app-pub-3940256099942544/1712485313';

  /// Rewarded unit for this platform; empty when none is configured.
  static String get rewardedAdUnitId {
    if (isDebugMode) {
      return _isIOS ? iosTestRewardedAdUnitId : testRewardedAdUnitId;
    }
    return _isIOS ? iosRewardedAdUnitId : androidRewardedAdUnitId;
  }

  static bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;

  static String get _testBanner =>
      _isIOS ? iosTestBannerAdUnitId : testBannerAdUnitId;
  static String get _testInterstitial =>
      _isIOS ? iosTestInterstitialAdUnitId : testInterstitialAdUnitId;

  /// Hashed IDs of your own phones, so testing a release build never counts
  /// as invalid ad traffic. Run a release build once, look in logcat for
  /// "Use RequestConfiguration.Builder().setTestDeviceIds(Arrays.asList(\"...\"))"
  /// and paste that ID here.
  static const List<String> testDeviceIds = <String>[];

  // Check if running in debug mode - FIXED: Use proper debug detection
  static bool get isDebugMode {
    return kDebugMode; // Use Flutter's built-in debug mode detection
  }

  // Get banner ad unit ID based on page
  /// Empty when no unit is configured for this platform (iOS for now):
  /// callers then skip loading.
  static String getBannerAdUnitIdForPage(String pageName) {
    if (isDebugMode) {
      return _testBanner;
    }
    if (_isIOS) return iosBannerAdUnitId;

    switch (pageName.toLowerCase()) {
      case 'home':
      case 'dashboard':
        return homeBannerAdUnitId;
      case 'explore':
      case 'consumption':
      case 'nutrition':
        return exploreBannerAdUnitId;
      case 'workout':
      case 'workouts':
      case 'progress':
      case 'history':
        return workoutBannerAdUnitId;
      case 'journal':
        return homeBannerAdUnitId;
      case 'settings':
      case 'more':
      case 'profile':
        return chatBannerAdUnitId; // Use chat ad unit for settings/more/profile
      default:
        return homeBannerAdUnitId;
    }
  }

  // Get interstitial ad unit ID based on context
  static String getInterstitialAdUnitIdForContext(String context) {
    if (isDebugMode) {
      return _testInterstitial;
    }
    if (_isIOS) return iosInterstitialAdUnitId;

    switch (context.toLowerCase()) {
      case 'strength':
      case 'workout':
      case 'completion':
      default:
        return _interstitialAdUnitId;
    }
  }

  // Get the main banner ad unit ID
  static String get bannerAdUnitId {
    if (isDebugMode) return _testBanner;
    return _isIOS ? iosBannerAdUnitId : homeBannerAdUnitId;
  }

  // Get the main interstitial ad unit ID
  static String get interstitialAdUnitId {
    if (isDebugMode) return _testInterstitial;
    return _isIOS ? iosInterstitialAdUnitId : _interstitialAdUnitId;
  }

  // Debug helper method to print current configuration
  static void printAdConfig() {
    debugPrint('=== AD CONFIGURATION ===');
    debugPrint('Debug Mode: $isDebugMode');
    debugPrint('Banner Ad ID: $bannerAdUnitId');
    debugPrint('Interstitial Ad ID: $interstitialAdUnitId');
    debugPrint('========================');
  }
}
