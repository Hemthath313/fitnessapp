import 'package:fitness_app/presentation/interstitial_ads/interstitial_ad_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool due(int viewed, int today, bool gap) => InterstitialAdService.browseAdDue(
        exercisesViewed: viewed,
        browseAdsToday: today,
        gapPassed: gap,
      );

  test('only after real browsing', () {
    expect(due(InterstitialAdService.exercisesPerBrowseAd - 1, 0, true), isFalse);
    expect(due(InterstitialAdService.exercisesPerBrowseAd, 0, true), isTrue);
  });

  test('capped per day', () {
    expect(due(10, InterstitialAdService.maxBrowseAdsPerDay, true), isFalse);
  });

  test('never right after another interstitial', () {
    expect(due(10, 0, false), isFalse);
  });
}
