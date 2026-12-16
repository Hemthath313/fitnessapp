import 'package:fitness_app/presentation/widgets/activity_level_options.dart';
import 'package:fitness_app/presentation/widgets/gym_glossary.dart';
import 'package:fitness_app/utils/managers/string_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => ScreenUtilInit(
      designSize: const Size(430, 810),
      builder: (_, __) => MaterialApp(home: Scaffold(body: child)),
    );

void main() {
  group('Activity level choices', () {
    test('stored values never change (they drive the calorie maths)', () {
      expect(activityLevelOptions.map((o) => o.$1).toList(), [
        StringsManager.activityLowHint,
        StringsManager.activityLightHint,
        StringsManager.activityModerateHint,
        StringsManager.activityHighHint,
        StringsManager.activityVeryHighHint,
      ]);
      expect(StringsManager.activityLowHint, 'LOW');
      expect(StringsManager.activityVeryHighHint, 'VERY HIGH');
    });

    test('every choice has a plain description', () {
      for (final o in activityLevelOptions) {
        expect(o.$2.trim(), isNotEmpty, reason: o.$1);
      }
    });
  });

  group('Gym glossary', () {
    test('covers the words the app shows', () {
      final terms = gymTerms.map((t) => t.term).join(' | ');
      for (final word in ['Rep', 'Set', 'Main lift', 'Extra', 'Warm-up', 'Personal best', 'Estimated max', 'Volume']) {
        expect(terms, contains(word));
      }
    });

    testWidgets('opens from a button and lists the terms', (tester) async {
      await tester.pumpWidget(_host(Builder(
        builder: (context) => TextButton(
          onPressed: () => showGymGlossary(context),
          child: const Text('help'),
        ),
      )));
      await tester.tap(find.text('help'));
      await tester.pumpAndSettle();

      expect(find.text('What do these mean?'), findsOneWidget);
      expect(find.text('Rep'), findsOneWidget);
      expect(find.byKey(const Key('gym_glossary_list')), findsOneWidget);
    });
  });
}
