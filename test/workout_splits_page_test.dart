import 'package:fitness_app/data/workout_splits_data.dart';
import 'package:fitness_app/presentation/workout_splits/workout_splits.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(430, 932),
    builder: (_, __) => MaterialApp(home: child),
  );
}

void main() {
  group('WorkoutSplitListPage', () {
    test('recommendSplit picks appropriate split by level and goal', () {
      expect(
        WorkoutSplitListPage.recommendSplit(
          workoutSplits,
          level: 'Beginner',
        )?.route,
        Routes.fullBodySplit,
      );
      expect(
        WorkoutSplitListPage.recommendSplit(
          workoutSplits,
          goal: 'GAIN',
          level: 'Advanced',
        )?.route,
        Routes.pushPullLegsSplit,
      );
      expect(
        WorkoutSplitListPage.recommendSplit(
          workoutSplits,
          goal: 'MAINTAIN',
          level: 'Intermediate',
        )?.route,
        Routes.upperLowerSplit,
      );
    });

    testWidgets('shows recommended card, filters by days/week, shows rhythm',
        (tester) async {
      await tester.pumpWidget(
        _wrap(WorkoutSplitListPage(workoutSplits: workoutSplits)),
      );
      await tester.pump();

      expect(find.byKey(const Key('split_recommended_card')), findsOneWidget);
      expect(find.text('Best for you'), findsOneWidget);
      expect(find.text('Chest'), findsOneWidget);

      await tester.tap(find.byKey(const Key('split_filter_3 days')));
      await tester.pump();
      expect(find.text('Full body'), findsOneWidget);
      expect(find.text('Bro split'), findsNothing);

      await tester.tap(find.byKey(const Key('split_filter_5+ days')));
      await tester.pump();
      expect(find.text('Bro split'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pump();
      expect(find.text('Push / pull / legs'), findsOneWidget);
      expect(find.text('Push'), findsWidgets);
      expect(find.text('Full body'), findsNothing);
    });
  });
}
