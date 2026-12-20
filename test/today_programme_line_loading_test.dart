import 'package:fitness_app/presentation/home/widgets/today_programme_line.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Widget _wrap(TransformationProvider tp) => ScreenUtilInit(
      designSize: const Size(430, 932),
      builder: (context, _) => MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider<TransformationProvider?>.value(
            value: tp,
            child: const TodayProgrammeLine(),
          ),
        ),
      ),
    );

void main() {
  test('a provider without auto-load is ready at once', () {
    expect(TransformationProvider(autoLoad: false).isReady, isTrue);
  });

  test('auto-load with no signed-in user is ready at once', () {
    expect(TransformationProvider().isReady, isTrue);
  });

  testWidgets(
      'programmes row stays hidden during the first load, then shows when '
      'no programme runs (no flash and vanish)', (tester) async {
    final tp = TransformationProvider(autoLoad: false)
      ..markAwaitingFirstLoadForTesting();
    await tester.pumpWidget(_wrap(tp));
    expect(tp.isReady, isFalse);
    expect(find.byKey(const Key('today_programmes_line')), findsNothing);

    tp
      ..userIdOverrideForTesting = 'u1'
      ..activeDocFetcherForTesting = ((_) => null); // no programme
    await tp.loadTransformation();
    await tester.pump();

    expect(tp.isReady, isTrue);
    expect(find.byKey(const Key('today_programmes_line')), findsOneWidget);
  });
}
