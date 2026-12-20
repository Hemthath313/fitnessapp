import 'package:fitness_app/presentation/workout_tools/workout_timer_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(430, 932),
    builder: (_, __) => MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  group('WorkoutTimerSheet', () {
    testWidgets('presets and +15s/-15s adjust countdown display',
        (tester) async {
      await tester.pumpWidget(_wrap(const WorkoutTimerSheet()));

      expect(find.text('01:00'), findsOneWidget);

      await tester.tap(find.byKey(const Key('timer_preset_90')));
      await tester.pump();
      expect(find.text('01:30'), findsOneWidget);

      await tester.tap(find.byKey(const Key('timer_plus_15')));
      await tester.pump();
      expect(find.text('01:45'), findsOneWidget);

      await tester.tap(find.byKey(const Key('timer_minus_15')));
      await tester.pump();
      expect(find.text('01:30'), findsOneWidget);
    });

    testWidgets('switches to Stopwatch mode and counts up', (tester) async {
      await tester.pumpWidget(_wrap(const WorkoutTimerSheet()));

      await tester.tap(find.byKey(const Key('timer_mode_stopwatch')));
      await tester.pump();
      expect(find.text('00:00'), findsOneWidget);
      expect(find.byKey(const Key('timer_preset_60')), findsNothing);

      await tester.tap(find.byKey(const Key('timer_start_pause_btn')));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('00:02'), findsOneWidget);

      await tester.tap(find.byKey(const Key('timer_reset_btn')));
      await tester.pump();
      expect(find.text('00:00'), findsOneWidget);
    });
  });
}
