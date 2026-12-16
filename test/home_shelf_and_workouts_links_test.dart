import 'package:fitness_app/presentation/challenges/challenge_progress.dart';
import 'package:fitness_app/presentation/home/widgets/carousel_slider_home_widget.dart';
import 'package:fitness_app/presentation/home/widgets/mini_challenge_cards.dart';
import 'package:fitness_app/presentation/workouts/pages/workout_tab_page.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeStore implements SixPackProgressStore {
  _FakeStore(this.day);
  final int day;

  @override
  Future<ChallengeProgress> load() async => ChallengeProgress(lastCompletedDay: day);

  @override
  Future<void> recordWorkout(int day) async {}

  @override
  Future<void> saveCompletion(int day) async {}

  @override
  Future<void> saveFeedback(String text) async {}
}

Widget _host(Widget child) => ScreenUtilInit(
      designSize: const Size(430, 810),
      builder: (_, __) => MaterialApp(home: Scaffold(body: child)),
    );

Widget _programme(String key) => SizedBox(key: Key(key), height: 120);

void main() {
  group('Home challenges shelf', () {
    testWidgets('shows only the programme cards: no Six-Pack (not started), no Weekly Technique',
        (tester) async {
      await tester.pumpWidget(_host(CarouselSliderHomeWidget(
        middle: [_programme('beginner'), _programme('loss'), _programme('muscle')],
        showTechnique: false,
        sixPackOnlyWhenStarted: true,
        sixPackStore: _FakeStore(0),
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('beginner')), findsOneWidget);
      expect(find.byType(SixPackChallengeCard), findsNothing);
      expect(find.byType(ExerciseOfWeekCard), findsNothing);
    });

    testWidgets('a Six-Pack in progress comes first, so Continue is one tap away',
        (tester) async {
      await tester.pumpWidget(_host(CarouselSliderHomeWidget(
        middle: [_programme('beginner'), _programme('loss')],
        showTechnique: false,
        sixPackOnlyWhenStarted: true,
        sixPackStore: _FakeStore(3),
      )));
      await tester.pumpAndSettle();

      expect(find.byType(SixPackChallengeCard), findsOneWidget);
      expect(find.byType(ExerciseOfWeekCard), findsNothing);
    });

    testWidgets('a finished Six-Pack leaves the shelf', (tester) async {
      await tester.pumpWidget(_host(CarouselSliderHomeWidget(
        middle: [_programme('beginner')],
        showTechnique: false,
        sixPackOnlyWhenStarted: true,
        sixPackStore: _FakeStore(30),
      )));
      await tester.pumpAndSettle();

      expect(find.byType(SixPackChallengeCard), findsNothing);
    });

    testWidgets('other screens keep the full shelf by default', (tester) async {
      await tester.pumpWidget(_host(const CarouselSliderHomeWidget()));
      await tester.pumpAndSettle();

      expect(find.byType(SixPackChallengeCard), findsOneWidget);
    });
  });

  group('Workouts > More ways to train', () {
    Future<void> pumpTiles(WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const Scaffold(
              body: SingleChildScrollView(child: MoreWaysToTrain()),
            ),
          ),
          GoRoute(
            path: Routes.sixPackChallengeRoute,
            builder: (_, __) => const Scaffold(body: Text('Six Pack Screen')),
          ),
          GoRoute(
            path: Routes.exerciseOfTheWeekRoute,
            builder: (_, __) => const Scaffold(body: Text('Exercise Week Screen')),
          ),
          GoRoute(
            path: Routes.recoveryRoute,
            builder: (_, __) => const Scaffold(body: Text('Recovery Screen')),
          ),
        ],
      );
      await tester.pumpWidget(ScreenUtilInit(
        designSize: const Size(430, 810),
        builder: (_, __) => MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('lists everything that used to be hidden or on the Home shelf',
        (tester) async {
      await pumpTiles(tester);

      expect(find.byKey(const Key('workouts_more_splits')), findsOneWidget);
      expect(find.byKey(const Key('workouts_more_sixpack')), findsOneWidget);
      expect(find.byKey(const Key('workouts_more_exercise_week')), findsOneWidget);
      expect(find.byKey(const Key('workouts_more_recovery')), findsOneWidget);
      expect(find.byKey(const Key('workouts_more_diet')), findsOneWidget);
    });

    testWidgets('the Six-Pack challenge opens from here', (tester) async {
      await pumpTiles(tester);
      await tester.tap(find.byKey(const Key('workouts_more_sixpack')));
      await tester.pumpAndSettle();
      expect(find.text('Six Pack Screen'), findsOneWidget);
    });

    testWidgets('the Exercise of the week opens from here', (tester) async {
      await pumpTiles(tester);
      await tester.tap(find.byKey(const Key('workouts_more_exercise_week')));
      await tester.pumpAndSettle();
      expect(find.text('Exercise Week Screen'), findsOneWidget);
    });
  });
}
