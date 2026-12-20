import 'dart:convert';

import 'package:fitness_app/presentation/guides/pro_pdf_guides_page.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/services/pdf_guide_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeSub extends ChangeNotifier implements SubscriptionProvider {
  _FakeSub(this._premium);
  final bool _premium;

  @override
  bool get isPremium => _premium;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrap(Widget child, {required bool premium}) {
  return ScreenUtilInit(
    designSize: const Size(430, 932),
    builder: (_, __) => ChangeNotifierProvider<SubscriptionProvider>.value(
      value: _FakeSub(premium),
      child: MaterialApp(home: child),
    ),
  );
}

void main() {
  const sampleUser = {
    'first name': 'Jimmy',
    'weight': 75,
    'height': 178,
    'age': 26,
    'gender': 'male',
    'activity': 'MODERATE',
  };

  group('PdfGuideTargets', () {
    test('calculates distinct targets per goal from real user stats', () {
      final loss = PdfGuideTargets.calculate(
        goal: GuideGoal.weightLoss,
        userData: sampleUser,
      );
      final lean = PdfGuideTargets.calculate(
        goal: GuideGoal.leanMuscle,
        userData: sampleUser,
      );
      final gain = PdfGuideTargets.calculate(
        goal: GuideGoal.weightGain,
        userData: sampleUser,
      );

      expect(loss.userName, 'Jimmy');
      expect(loss.calories, lessThan(lean.calories));
      expect(lean.calories, lessThan(gain.calories));
      expect(loss.proteinGrams, 150); // 75 kg * 2.0 g/kg
      expect(gain.proteinGrams, 135); // 75 kg * 1.8 g/kg
    });

    test('falls back safely when user profile is empty', () {
      final targets = PdfGuideTargets.calculate(
        goal: GuideGoal.strength,
        userData: const {},
      );
      expect(targets.userName, 'Athlete');
      expect(targets.calories, greaterThanOrEqualTo(1200));
    });
  });

  group('PdfGuideService', () {
    test('generates valid non-empty PDF bytes offline', () async {
      final bytes = await PdfGuideService.generateGuidePdfBytes(
        goal: GuideGoal.weightGain,
        userData: sampleUser,
        homeWorkout: false,
        daysPerWeekOverride: 5,
        conditions: const ['Knee friendly', 'Lower back care'],
        mealsOverride: const [
          {
            'name': 'Breakfast',
            'calories': 700,
            'protein': 30,
            'foods': ['Oats', 'Milk', 'Banana'],
          },
        ],
      );
      expect(bytes.length, greaterThan(1000));
      final header = ascii.decode(bytes.sublist(0, 5));
      expect(header, '%PDF-');
    });
  });

  group('ProPdfGuidesPage', () {
    testWidgets('shows Unlock My Blueprint for free and Generate for Pro',
        (tester) async {
      await tester.pumpWidget(_wrap(const ProPdfGuidesPage(), premium: false));
      await tester.pump();

      expect(find.text('My Plan Blueprint'), findsOneWidget);
      expect(find.byKey(const Key('blueprint_weight_input')), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -450));
      await tester.pump();
      expect(find.text('Weight Loss (Cutting)'), findsOneWidget);
      expect(find.text('Unlock My Blueprint'), findsWidgets);

      await tester.pumpWidget(_wrap(const ProPdfGuidesPage(), premium: true));
      await tester.pump();

      expect(find.text('Generate My Blueprint PDF'), findsWidgets);
    });
  });
}
