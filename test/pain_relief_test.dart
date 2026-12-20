import 'package:fitness_app/data/pain_relief_data.dart';
import 'package:fitness_app/presentation/post_workout/recovery.dart';
import 'package:fitness_app/presentation/post_workout/recovery_session_page.dart';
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
  group('PainReliefData', () {
    test('every zone has cues, categories, and positive durations', () {
      expect(PainReliefData.painZones.length, 7);
      for (final zone in PainReliefData.painZones) {
        expect((zone['title'] as String).isNotEmpty, isTrue);
        expect((zone['categories'] as List).isNotEmpty, isTrue);
        final routines = zone['routines'] as List;
        expect(routines.isNotEmpty, isTrue);
        for (final r in routines) {
          expect((r['name'] as String).isNotEmpty, isTrue);
          expect((r['howTo'] as String).isNotEmpty, isTrue);
          expect((r['breathCue'] as String).isNotEmpty, isTrue);
          expect((r['duration'] as int) > 0, isTrue);
        }
        expect(PainReliefData.totalDurationSeconds(zone) > 0, isTrue);
      }
    });

    test('recommendedZoneForWorkout matches recent workouts accurately', () {
      expect(
        PainReliefData.recommendedZoneForWorkout('Leg day')?['id'],
        'legs',
      );
      expect(
        PainReliefData.recommendedZoneForWorkout('Chest day')?['id'],
        'chest_shoulders',
      );
      expect(
        PainReliefData.recommendedZoneForWorkout('Back & Deadlift')?['id'],
        'lower_back',
      );
      expect(PainReliefData.recommendedZoneForWorkout(''), isNull);
      expect(PainReliefData.recommendedZoneForWorkout(null), isNull);
    });
  });

  group('PostWorkoutRecoveryPage', () {
    testWidgets('shows recommendation banner and filters zones', (tester) async {
      await tester.pumpWidget(
        _wrap(const PostWorkoutRecoveryPage(initialLastWorkoutName: 'Leg day')),
      );
      await tester.pump();

      expect(find.byKey(const Key('pain_recommended_card')), findsOneWidget);
      expect(find.text('Recommended after Leg day'), findsOneWidget);
      expect(find.text('Leg Pain Relief'), findsWidgets);

      // Filter to Desk relief: Lower Back Ease stays, Knee Mobility hides.
      await tester.tap(find.byKey(const Key('pain_filter_Desk relief')));
      await tester.pump();
      expect(find.text('Lower Back Ease'), findsOneWidget);
      expect(find.text('Knee Mobility'), findsNothing);
    });

    testWidgets('Start routine launches guided RecoverySessionPage',
        (tester) async {
      await tester.pumpWidget(_wrap(const PostWorkoutRecoveryPage()));
      await tester.pump();

      await tester.tap(find.byKey(const Key('start_routine_legs')));
      await tester.pumpAndSettle();

      expect(find.byType(RecoverySessionPage), findsOneWidget);
      expect(find.text('Calf Stretch'), findsOneWidget);
      expect(find.text('HOLD & BREATHE'), findsOneWidget);
      expect(find.byKey(const Key('recovery_pause_resume_btn')), findsOneWidget);
    });
  });
}
