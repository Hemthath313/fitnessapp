import 'package:fitness_app/model/transformation_plan_model.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('old saved names are shown with the current wording', () {
    final saved = UserTransformationState(
      planId: 'muscle_building_90',
      planTitle: '90-Day Muscle Building Challenge',
      startDate: DateTime(2026, 12, 18),
      targetEndDate: DateTime(2027, 3, 18),
      currentDay: 2,
      totalDays: 90,
      targetCalories: 3480,
      targetMacros: const {'protein': 180.0, 'carbs': 420.0, 'fat': 90.0},
      milestones: const [
        TransformationMilestone(
          id: 'mb_day_7',
          title: 'Foundation Laid',
          description: 'old text',
          triggerDay: 7,
          isAchieved: true,
        ),
        TransformationMilestone(
          id: 'custom_x',
          title: 'Something else',
          description: 'kept',
          triggerDay: 50,
        ),
      ],
    );

    final shown = TransformationProvider.withCurrentNames(saved);
    expect(shown.planTitle, '90-day muscle building challenge');
    expect(shown.milestones.first.title, 'Foundation laid');
    // Progress is kept; only the words change.
    expect(shown.milestones.first.isAchieved, isTrue);
    expect(shown.milestones.first.triggerDay, 7);
    // Unknown milestones stay as they were.
    expect(shown.milestones.last.title, 'Something else');
    expect(shown.currentDay, 2);
  });

  test('an unknown programme is left unchanged', () {
    final saved = UserTransformationState(
      planId: 'retired_plan',
      planTitle: 'Old Plan',
      startDate: DateTime(2026, 1, 1),
      targetEndDate: DateTime(2026, 2, 1),
      currentDay: 1,
      totalDays: 30,
      targetCalories: 2000,
      targetMacros: const {},
    );
    expect(TransformationProvider.withCurrentNames(saved).planTitle, 'Old Plan');
  });
}
