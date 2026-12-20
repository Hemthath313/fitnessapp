import 'package:fitness_app/model/workout_session_model.dart';
import 'package:fitness_app/presentation/challenges/30_days_sixpack.dart';
import 'package:fitness_app/presentation/challenges/challenge_progress.dart';
import 'package:fitness_app/presentation/challenges/daily_challenge.dart';
import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/home/widgets/streak_freeze_reward_card.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_service.dart';
import 'package:fitness_app/presentation/workout_logs/workout_log_history_page.dart';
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

class _FakeStreakStats extends StatisticsProvider {
  _FakeStreakStats({required this.streak});

  final int streak;

  @override
  int get currentStreak => streak;
}

class _FakeChallengeStore implements SixPackProgressStore {
  _FakeChallengeStore({this.lastCompletedDay = 0});

  final int lastCompletedDay;

  @override
  Future<ChallengeProgress> load() async =>
      ChallengeProgress(lastCompletedDay: lastCompletedDay);

  @override
  Future<void> recordWorkout(int day) async {}

  @override
  Future<void> saveCompletion(int day) async {}

  @override
  Future<void> saveFeedback(String text) async {}
}

WorkoutSession _session(String id, DateTime date) => WorkoutSession(
      id: id,
      userId: 'u',
      workoutName: 'Push Day',
      dayName: 'Push',
      startedAt: date,
      completedAt: date,
      durationSeconds: 2700,
      status: 'completed',
      totalVolume: 3200,
      exercises: const [],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('History feed ad slot', () {
    final d = DateTime(2026, 11, 9);
    HistoryFeedItem card(String id) => HistoryFeedItem.session(_session(id, d));

    test('goes after the 3rd card, skipping headers', () {
      final timeline = [
        const HistoryFeedItem.header('This week'),
        card('a'),
        card('b'),
        const HistoryFeedItem.header('Last week'),
        card('c'),
        card('d'),
      ];
      expect(WorkoutLogHistoryPage.adSlotAfter(timeline), 4);
    });

    test('goes after the last card when there are fewer than 3', () {
      final timeline = [const HistoryFeedItem.header('This week'), card('a')];
      expect(WorkoutLogHistoryPage.adSlotAfter(timeline), 1);
    });

    test('no slot without cards', () {
      expect(WorkoutLogHistoryPage.adSlotAfter(const []), isNull);
      expect(
        WorkoutLogHistoryPage.adSlotAfter(
            const [HistoryFeedItem.header('This week')]),
        isNull,
      );
    });
  });

  group('Streak freeze from a rewarded ad', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<StatisticsProvider> freeUser(DateTime now) async {
      final stats = StatisticsProvider();
      await stats.loadFreezeStateForTesting();
      stats.setReferenceNowForTesting(now);
      return stats;
    }

    test('adds one freeze, then waits a week', () async {
      final stats = await freeUser(DateTime(2026, 12, 2, 10));
      expect(stats.freezesLeftThisMonth, 1);
      expect(stats.canEarnFreezeFromAd, isTrue);

      expect(await stats.grantFreezeFromAd(), isTrue);
      expect(stats.freezesLeftThisMonth, 2);
      expect(stats.canEarnFreezeFromAd, isFalse);
      expect(await stats.grantFreezeFromAd(), isFalse);

      stats.setReferenceNowForTesting(DateTime(2026, 12, 9, 10));
      expect(stats.canEarnFreezeFromAd, isTrue);
    });

    test('caps at 2 a month so free never beats Pro', () async {
      final stats = await freeUser(DateTime(2026, 12, 1, 10));
      await stats.grantFreezeFromAd();
      stats.setReferenceNowForTesting(DateTime(2026, 12, 8, 10));
      await stats.grantFreezeFromAd();
      expect(stats.freezesLeftThisMonth, 3);

      stats.setReferenceNowForTesting(DateTime(2026, 12, 20, 10));
      expect(stats.canEarnFreezeFromAd, isFalse);
    });

    test('earned freezes are saved and only count in their month', () async {
      final stats = await freeUser(DateTime(2026, 12, 2, 10));
      await stats.grantFreezeFromAd();

      final reopened = await freeUser(DateTime(2026, 12, 3, 10));
      expect(reopened.freezesLeftThisMonth, 2);

      reopened.setReferenceNowForTesting(DateTime(2027, 1, 3, 10));
      expect(reopened.freezesLeftThisMonth, 1);
    });

    test('Pro users are never offered the ad', () async {
      final stats = await freeUser(DateTime(2026, 12, 2, 10));
      stats.setPremiumForStreakFreeze(true);
      expect(stats.canEarnFreezeFromAd, isFalse);
    });
  });

  group('SixPackAdUnlocks', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('unlocks only the selected day for today', () async {
      final today = DateTime(2026, 12, 9, 11);
      final tomorrow = DateTime(2026, 12, 10, 8);

      expect(await SixPackAdUnlocks.isUnlockedToday(4, now: today), isFalse);
      await SixPackAdUnlocks.unlockDayForToday(4, now: today);

      expect(await SixPackAdUnlocks.isUnlockedToday(4, now: today), isTrue);
      expect(await SixPackAdUnlocks.isUnlockedToday(5, now: today), isFalse);
      expect(await SixPackAdUnlocks.isUnlockedToday(4, now: tomorrow), isFalse);
    });
  });

  group('Rewarded ad hooks UI', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      RewardedAdService.resetForTesting();
    });

    tearDown(RewardedAdService.resetForTesting);

    void setPhoneViewport(WidgetTester tester) {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    Widget wrap(Widget child, {required List<ChangeNotifierProvider> providers}) {
      return MultiProvider(
        providers: providers,
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, __) => MaterialApp(home: Scaffold(body: child)),
        ),
      );
    }

    testWidgets('StreakFreezeRewardCard grants freeze only on full ad watch',
        (tester) async {
      setPhoneViewport(tester);
      final stats = _FakeStreakStats(streak: 5);
      await stats.loadFreezeStateForTesting();
      RewardedAdService.setReadyForTesting(true);
      RewardedAdService.testShowOverride =
          () async => RewardedAdOutcome.dismissedEarly;

      await tester.pumpWidget(
        wrap(
          const StreakFreezeRewardCard(),
          providers: [
            ChangeNotifierProvider<SubscriptionProvider>.value(
                value: _FakeSub()),
            ChangeNotifierProvider<StatisticsProvider>.value(value: stats),
          ],
        ),
      );
      await tester.pump();

      expect(find.text('Watch ad (+1)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('streak_freeze_watch_ad_button')));
      await tester.pumpAndSettle();

      expect(stats.freezesLeftThisMonth, 1);
      expect(
        find.text('Watch the full video ad to earn your streak freeze.'),
        findsOneWidget,
      );

      ScaffoldMessenger.of(tester.element(find.byType(Scaffold)))
          .clearSnackBars();
      RewardedAdService.setReadyForTesting(true);
      RewardedAdService.testShowOverride =
          () async => RewardedAdOutcome.rewarded;
      await tester.pump();

      await tester.tap(find.byKey(const Key('streak_freeze_watch_ad_button')));
      await tester.pumpAndSettle();

      expect(stats.freezesLeftThisMonth, 2);
      expect(find.byKey(const Key('streak_freeze_earned_snackbar')),
          findsOneWidget);
    });

    testWidgets('StreakFreezeRewardCard is hidden for Pro users',
        (tester) async {
      setPhoneViewport(tester);
      final stats = _FakeStreakStats(streak: 5);
      await stats.loadFreezeStateForTesting();
      RewardedAdService.setReadyForTesting(true);

      await tester.pumpWidget(
        wrap(
          const StreakFreezeRewardCard(),
          providers: [
            ChangeNotifierProvider<SubscriptionProvider>.value(
                value: _FakeSub(premium: true)),
            ChangeNotifierProvider<StatisticsProvider>.value(value: stats),
          ],
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('streak_freeze_reward_card')), findsNothing);
    });

    testWidgets('SixPackChallengeSelectionScreen offers rewarded unlock for Day 4',
        (tester) async {
      setPhoneViewport(tester);
      RewardedAdService.setReadyForTesting(true);
      RewardedAdService.testShowOverride =
          () async => RewardedAdOutcome.dismissedEarly;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SubscriptionProvider>.value(
                value: _FakeSub()),
          ],
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, __) => MaterialApp(
              home: SixPackChallengeSelectionScreen(
                store: _FakeChallengeStore(lastCompletedDay: 3),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.lock).first);
      await tester.pumpAndSettle();

      expect(find.text('Day 4 is a Pro day'), findsOneWidget);
      expect(find.byKey(const Key('sixpack_watch_ad_unlock_button')),
          findsOneWidget);
      expect(find.text('Watch ad to unlock Day 4'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sixpack_watch_ad_unlock_button')));
      await tester.pumpAndSettle();

      expect(await SixPackAdUnlocks.isUnlockedToday(4), isFalse);
      expect(find.text('Watch the full video ad to unlock Day 4.'),
          findsOneWidget);
    });

    testWidgets('DailyExercisePage Day 4 unlocks via rewarded ad',
        (tester) async {
      setPhoneViewport(tester);
      RewardedAdService.setReadyForTesting(true);
      RewardedAdService.testShowOverride =
          () async => RewardedAdOutcome.rewarded;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SubscriptionProvider>.value(
                value: _FakeSub()),
          ],
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, __) => MaterialApp(
              home: DailyExercisePage(
                day: 4,
                onComplete: () {},
                store: _FakeChallengeStore(lastCompletedDay: 3),
                updateStreak: () async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Premium day'), findsOneWidget);
      await tester.tap(find.byKey(const Key('daily_challenge_watch_ad_button')));
      await tester.pumpAndSettle();

      expect(find.text('Premium day'), findsNothing);
      expect(find.byType(Checkbox), findsNWidgets(3));
      expect(find.text('Day 4 unlocked for today!'), findsOneWidget);
    });

    Widget sixPackApp(Widget home) => MultiProvider(
          providers: [
            ChangeNotifierProvider<SubscriptionProvider>.value(
                value: _FakeSub()),
          ],
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, __) => MaterialApp(home: home),
          ),
        );

    testWidgets('a future Pro day shows the schedule lock, not an ad unlock',
        (tester) async {
      setPhoneViewport(tester);
      RewardedAdService.setReadyForTesting(true);
      RewardedAdService.testShowOverride =
          () async => RewardedAdOutcome.rewarded;

      await tester.pumpWidget(sixPackApp(
        SixPackChallengeSelectionScreen(
          store: _FakeChallengeStore(lastCompletedDay: 4),
        ),
      ));
      await tester.pumpAndSettle();

      // Lock icons start at Day 5 (the open day); index 5 is Day 10.
      await tester.tap(find.byIcon(Icons.lock).at(5));
      await tester.pumpAndSettle();

      expect(find.text('Day 10 is a Pro day'), findsNothing);
      expect(find.byKey(const Key('sixpack_watch_ad_unlock_button')),
          findsNothing);
      expect(find.textContaining("You're on Day 5"), findsOneWidget);
      expect(await SixPackAdUnlocks.isUnlockedToday(10), isFalse);
    });

    testWidgets('Pro preview hides the ad option when no ad can play',
        (tester) async {
      setPhoneViewport(tester);
      // No test override and ads not started: nothing is offerable.

      await tester.pumpWidget(sixPackApp(
        SixPackChallengeSelectionScreen(
          store: _FakeChallengeStore(lastCompletedDay: 3),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.lock).first);
      await tester.pumpAndSettle();

      expect(find.text('Day 4 is a Pro day'), findsOneWidget);
      expect(find.byKey(const Key('sixpack_pro_preview_cta')), findsOneWidget);
      expect(find.byKey(const Key('sixpack_watch_ad_unlock_button')),
          findsNothing);
    });

    testWidgets('DailyExercisePage never offers an ad for a day ahead of schedule',
        (tester) async {
      setPhoneViewport(tester);
      RewardedAdService.setReadyForTesting(true);
      RewardedAdService.testShowOverride =
          () async => RewardedAdOutcome.rewarded;

      await tester.pumpWidget(sixPackApp(
        DailyExercisePage(
          day: 10,
          onComplete: () {},
          store: _FakeChallengeStore(lastCompletedDay: 4),
          updateStreak: () async {},
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Premium day'), findsOneWidget);
      expect(find.byKey(const Key('daily_challenge_watch_ad_button')),
          findsNothing);
      expect(find.textContaining("You're on Day 5"), findsOneWidget);
    });
  });

  group('ChallengeProgress.canStart', () {
    final now = DateTime(2026, 12, 9, 10);

    test('allows repeats and the open day, blocks future days', () {
      const progress = ChallengeProgress(lastCompletedDay: 4);
      expect(progress.canStart(2, now), isTrue);
      expect(progress.canStart(4, now), isTrue);
      expect(progress.canStart(5, now), isTrue);
      expect(progress.canStart(6, now), isFalse);
      expect(progress.canStart(20, now), isFalse);
    });

    test('blocks the next day until tomorrow once today is done', () {
      final progress = ChallengeProgress(
        lastCompletedDay: 4,
        completionDate: DateTime(2026, 12, 9, 8),
      );
      expect(progress.canStart(5, now), isFalse);
      expect(progress.canStart(5, DateTime(2026, 12, 10, 8)), isTrue);
    });
  });
}
