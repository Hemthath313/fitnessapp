import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_prompt.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_service.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_widgets.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_unlocks.dart';
import 'package:fitness_app/presentation/widgets/pro_locked_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSub extends ChangeNotifier implements SubscriptionProvider {
  _FakeSub({this.premium = false});

  final bool premium;

  @override
  bool get isPremium => premium;

  @override
  bool get isLoading => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app(Widget child, {bool premium = false}) => ChangeNotifierProvider<SubscriptionProvider>.value(
      value: _FakeSub(premium: premium),
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => MaterialApp(home: Scaffold(body: child)),
      ),
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RewardedAdService.resetForTesting();
    AdFreePass.resetForTesting();
  });
  tearDown(RewardedAdService.resetForTesting);

  group('RewardedUnlocks', () {
    final now = DateTime(2026, 12, 9, 10);

    test('passes expire', () async {
      await RewardedUnlocks.grantPass('x', const Duration(hours: 24), now: now);
      expect(await RewardedUnlocks.hasPass('x', now: now.add(const Duration(hours: 23))), isTrue);
      expect(await RewardedUnlocks.hasPass('x', now: now.add(const Duration(hours: 25))), isFalse);
      expect(await RewardedUnlocks.hasPass('other', now: now), isFalse);
    });

    test('cooldown counts from the last grant', () async {
      const week = Duration(days: 7);
      expect(await RewardedUnlocks.cooledDown('x', week, now: now), isTrue);
      await RewardedUnlocks.grantPass('x', const Duration(hours: 24), now: now);
      expect(await RewardedUnlocks.cooledDown('x', week, now: now.add(const Duration(days: 6))), isFalse);
      expect(await RewardedUnlocks.cooledDown('x', week, now: now.add(const Duration(days: 7))), isTrue);
    });

    test('daily counters reset the next day', () async {
      expect(await RewardedUnlocks.addUseToday('c', now: now), 1);
      expect(await RewardedUnlocks.addUseToday('c', now: now), 2);
      expect(await RewardedUnlocks.usesToday('c', now: now), 2);
      expect(await RewardedUnlocks.usesToday('c', now: now.add(const Duration(days: 1))), 0);
    });

    test('global daily cap', () async {
      for (var i = 0; i < RewardedUnlocks.maxAdsPerDay; i++) {
        expect(await RewardedUnlocks.underDailyCap(now: now), isTrue);
        await RewardedUnlocks.recordAdWatched(now: now);
      }
      expect(await RewardedUnlocks.underDailyCap(now: now), isFalse);
      expect(await RewardedUnlocks.underDailyCap(now: now.add(const Duration(days: 1))), isTrue);
    });

    test('a rewarded ad counts toward the cap; an early close does not', () async {
      RewardedAdService.testShowOverride = () async => RewardedAdOutcome.dismissedEarly;
      await RewardedAdService.showAndAwaitReward();
      await Future<void>.delayed(Duration.zero);
      expect(await RewardedUnlocks.adsWatchedToday(), 0);

      RewardedAdService.testShowOverride = () async => RewardedAdOutcome.rewarded;
      await RewardedAdService.showAndAwaitReward();
      await Future<void>.delayed(Duration.zero);
      expect(await RewardedUnlocks.adsWatchedToday(), 1);
    });
  });

  group('AdFreePass', () {
    test('grant makes it active for 4h and enforces 3-day cooldown', () async {
      final now = DateTime(2026, 12, 15, 10);
      expect(AdFreePass.isActive, isFalse);
      expect(await AdFreePass.canOffer(now: now), isTrue);

      await AdFreePass.grant(now: now);
      expect(AdFreePass.isActive, isTrue);
      expect(await AdFreePass.canOffer(now: now.add(const Duration(days: 2))),
          isFalse);
      expect(await AdFreePass.canOffer(now: now.add(const Duration(days: 3))),
          isTrue);
      expect(
        await RewardedUnlocks.hasPass(
          AdFreePass.feature,
          now: now.add(const Duration(hours: 5)),
        ),
        isFalse,
      );

      AdFreePass.resetForTesting();
      expect(AdFreePass.isActive, isFalse);
      await AdFreePass.ensureLoaded();
      // Granted with fixed test clock in the future/past vs real DateTime.now()
      final realGrant = DateTime.now();
      await AdFreePass.grant(now: realGrant);
      AdFreePass.resetForTesting();
      await AdFreePass.ensureLoaded();
      expect(AdFreePass.isActive, isTrue);
    });
  });

  group('Rewarded placements UI', () {
    testWidgets('runRewardedAdFlow refuses once the daily cap is reached',
        (tester) async {
      final now = DateTime.now();
      for (var i = 0; i < RewardedUnlocks.maxAdsPerDay; i++) {
        await RewardedUnlocks.recordAdWatched(now: now);
      }
      RewardedAdService.setReadyForTesting(true);
      var shown = false;
      RewardedAdService.testShowOverride = () async {
        shown = true;
        return RewardedAdOutcome.rewarded;
      };
      bool? result;
      await tester.pumpWidget(_app(Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await runRewardedAdFlow(context),
          child: const Text('go'),
        ),
      )));
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
      expect(shown, isFalse);
      expect(find.textContaining("today's maximum of video ads"), findsOneWidget);
    });

    testWidgets('ProLockedPreview unlocks for 24h after a full ad', (tester) async {
      RewardedAdService.setReadyForTesting(true);
      RewardedAdService.testShowOverride = () async => RewardedAdOutcome.rewarded;

      await tester.pumpWidget(_app(const SizedBox(
        height: 300,
        child: ProLockedPreview(
          locked: true,
          title: 'See your muscle breakdown',
          rewardFeature: 'demo_preview',
          child: Text('SECRET_CONTENT'),
        ),
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pro_locked_preview_unlock_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('rewarded_pass_button_demo_preview')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pro_locked_preview_unlock_button')), findsNothing);
      expect(await RewardedUnlocks.hasPass('demo_preview'), isTrue);
    });

    testWidgets('ProLockedPreview hides the ad option when no ad can play',
        (tester) async {
      await tester.pumpWidget(_app(const SizedBox(
        height: 300,
        child: ProLockedPreview(
          locked: true,
          title: 'See your muscle breakdown',
          rewardFeature: 'demo_preview',
          child: Text('SECRET_CONTENT'),
        ),
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pro_locked_preview_unlock_button')), findsOneWidget);
      expect(find.byKey(const Key('rewarded_pass_button_demo_preview')), findsNothing);
    });

    testWidgets('AdFreePassCard grants 4h ad-free only on a full watch',
        (tester) async {
      RewardedAdService.setReadyForTesting(true);
      RewardedAdService.testShowOverride = () async => RewardedAdOutcome.dismissedEarly;

      await tester.pumpWidget(_app(const AdFreePassCard()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ad_free_pass_card')), findsOneWidget);

      await tester.tap(find.byKey(const Key('ad_free_pass_watch_button')));
      await tester.pumpAndSettle();
      expect(AdFreePass.isActive, isFalse);

      ScaffoldMessenger.of(tester.element(find.byType(Scaffold))).clearSnackBars();
      RewardedAdService.setReadyForTesting(true);
      RewardedAdService.testShowOverride = () async => RewardedAdOutcome.rewarded;
      await tester.tap(find.byKey(const Key('ad_free_pass_watch_button')));
      await tester.pumpAndSettle();

      expect(AdFreePass.isActive, isTrue);
      expect(find.byKey(const Key('ad_free_pass_card')), findsNothing);
    });

    testWidgets('AdFreePassCard is hidden for Pro users', (tester) async {
      RewardedAdService.setReadyForTesting(true);
      RewardedAdService.testShowOverride = () async => RewardedAdOutcome.rewarded;

      await tester.pumpWidget(_app(const AdFreePassCard(), premium: true));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ad_free_pass_card')), findsNothing);
    });
  });
}
