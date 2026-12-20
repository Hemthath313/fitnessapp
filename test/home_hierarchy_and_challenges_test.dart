import 'package:fitness_app/presentation/home/widgets/today_quick_actions.dart';
import 'package:fitness_app/presentation/home/widgets/today_programme_line.dart';
import 'package:fitness_app/presentation/home/pages/home_page.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/home/widgets/carousel_home_box.dart';
import 'package:fitness_app/presentation/home/widgets/carousel_slider_home_widget.dart';
import 'package:fitness_app/presentation/home/widgets/fitness_data_widget.dart';
import 'package:fitness_app/presentation/home/widgets/home_ai_routine_card.dart';
import 'package:fitness_app/presentation/home/widgets/quick_actions_widget.dart';
import 'package:fitness_app/presentation/home/widgets/today_health_snapshot_widget.dart';
import 'package:fitness_app/presentation/home/widgets/weekly_activity_bars.dart';
import 'package:fitness_app/presentation/home/widgets/weekly_recap_card.dart';
import 'package:fitness_app/presentation/home/widgets/next_badge_card.dart';
import 'package:fitness_app/presentation/transformation_plans/widgets/dashboard_challenge_section.dart';
import 'package:fitness_app/presentation/home/widgets/recent_prs_widget.dart';
import 'package:fitness_app/presentation/consumption/providers/consumption_provider.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/workouts/providers/workout_provider.dart';
import 'package:fitness_app/utils/managers/string_manager.dart';
import 'package:fitness_app/presentation/home/widgets/today_progress_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StubSubscriptionProvider extends ChangeNotifier
    implements SubscriptionProvider {
  @override
  bool get isPremium => false;

  @override
  bool get isLifetime => false;

  @override
  bool get isLoading => false;

  @override
  String? get error => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockConsumptionProvider extends ConsumptionProvider {
  @override
  Future<void> getConsumedCalories() async {}
}

void _configureTestViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _wrapWithProviders(
  Widget child, {
  StatisticsProvider? statsProvider,
  ConsumptionProvider? consumptionProvider,
  HomeProvider? homeProvider,
  WorkoutProvider? workoutProvider,
  SubscriptionProvider? subscriptionProvider,
}) {
  return ScreenUtilInit(
    key: UniqueKey(),
    designSize: const Size(430, 932),
    minTextAdapt: true,
    splitScreenMode: true,
    child: child,
    builder: (_, wrappedChild) => MultiProvider(
      providers: [
        ChangeNotifierProvider<StatisticsProvider>(
          create: (_) => statsProvider ?? StatisticsProvider(),
        ),
        ChangeNotifierProvider<ConsumptionProvider>(
          create: (_) => consumptionProvider ?? MockConsumptionProvider(),
        ),
        ChangeNotifierProvider<HomeProvider>(
          create: (_) => homeProvider ?? HomeProvider(),
        ),
        ChangeNotifierProvider<WorkoutProvider>(
          create: (_) => workoutProvider ?? WorkoutProvider(),
        ),
        ChangeNotifierProvider<SubscriptionProvider>(
          create: (_) => subscriptionProvider ?? StubSubscriptionProvider(),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: wrappedChild)),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Home Screen Hierarchy and Challenges Verification', () {
    testWidgets('1. CarouselSliderHomeWidget removes Workout splits card and displays genuine challenges only', (tester) async {
      _configureTestViewport(tester);

      await tester.pumpWidget(
        _wrapWithProviders(const CarouselSliderHomeWidget()),
      );
      await tester.pump();

      // Workout Splits promotional card must be completely removed from challenges
      expect(find.text(StringsManager.workoutsplit), findsNothing);
      expect(find.text('EXPLORE SPLITS'), findsNothing);

      // Page 0 (no leading card here): Genuine 30-Day Six-Pack Challenge
      expect(find.text(StringsManager.sixPackChallenge), findsOneWidget);
      expect(find.text('30-DAY CHALLENGE'), findsOneWidget);

      // The shelf is a PageView with a peek (viewportFraction < 1) so the next
      // card is visibly swipeable.
      final shelfFinder = find.byType(PageView);
      expect(shelfFinder, findsOneWidget);

      // Swipe to the last page: Weekly Technique Spotlight
      await tester.drag(shelfFinder, const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text(StringsManager.exerciseOfWeek), findsOneWidget);
      expect(find.text('Weekly technique'), findsOneWidget);
    });

    testWidgets('2. CarouselHomeBox renders compact height, badges, subtitle, and progress bar cleanly', (tester) async {
      _configureTestViewport(tester);

      await tester.pumpWidget(
        _wrapWithProviders(
          CarouselHomeBox(
            deviceWidth: 430,
            image: 'assets/images/abs_workout.jpg',
            title: '30-Day Core Challenge',
            badge: 'Active challenge',
            subtitle: '12 of 30 days completed',
            progress: 0.4,
            actionText: 'Continue Day 13',
            onTap: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('30-Day Core Challenge'), findsOneWidget);
      expect(find.text('Active challenge'), findsOneWidget);
      expect(find.text('12 of 30 days completed'), findsOneWidget);
      expect(find.text('Continue Day 13'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('3. RecentPRsWidget displays clean empty state when no PR history exists', (tester) async {
      _configureTestViewport(tester);

      await tester.pumpWidget(
        _wrapWithProviders(const RecentPRsWidget()),
      );
      await tester.pump();

      // Header row
      expect(find.text('Personal records'), findsOneWidget);
      expect(find.text('Personal bests'), findsOneWidget);

      // Clean, motivating empty state
      expect(
        find.text('Log your sets during workouts to unlock automatic personal bests, estimated maxes, and strength curves.'),
        findsOneWidget,
      );
    });

    testWidgets('4. HomePage keeps the streamlined four-section hierarchy', (tester) async {
      _configureTestViewport(tester);

      await tester.pumpWidget(
        _wrapWithProviders(const HomePage()),
      );
      await tester.pump();

      // Today tab: workout hero, quick actions (icon row), water/calorie
      // tiles, then one row to programmes (the full shelf lives in Train).
      expect(find.byType(QuickActionsWidget), findsNothing);
      expect(find.byType(HomeAiRoutineCard), findsOneWidget);
      expect(find.byType(TodayQuickActions), findsOneWidget);
      expect(find.byType(TodayHealthSnapshotWidget), findsOneWidget);
      expect(find.byType(TodayProgrammeLine), findsOneWidget);
      expect(find.byType(DashboardChallengeSection), findsNothing);

      // Weekly activity bars, recap, and next badge live on the Progress tab.
      expect(find.byType(WeeklyActivityBars), findsNothing);
      expect(find.byType(WeeklyRecapCard), findsNothing);
      expect(find.byType(NextBadgeCard), findsNothing);

      double y(Type t) => tester.getTopLeft(find.byType(t)).dy;
      expect(y(HomeAiRoutineCard) < y(TodayQuickActions), isTrue,
          reason: 'The workout comes first');
      expect(y(TodayQuickActions) < y(TodayHealthSnapshotWidget), isTrue,
          reason: 'Quick actions sit right under the workout');
      expect(y(TodayHealthSnapshotWidget) < y(TodayProgrammeLine), isTrue,
          reason: 'Programmes come last');
      // "Your progress" sits under water and calories, above programmes.
      expect(find.byType(TodayProgressCard), findsOneWidget);
      expect(y(TodayHealthSnapshotWidget) < y(TodayProgressCard), isTrue);
      expect(y(TodayProgressCard) <= y(TodayProgrammeLine), isTrue);
    });

    testWidgets('5. FitnessDataWidget does not render SpinKitSpinningLines loader', (tester) async {
      _configureTestViewport(tester);

      await tester.pumpWidget(
        _wrapWithProviders(const FitnessDataWidget()),
      );
      await tester.pump();

      // Ensure no SpinKit widget exists
      final typeFinder = find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString().contains('SpinKit'),
      );
      expect(typeFinder, findsNothing);
    });
  });
}
