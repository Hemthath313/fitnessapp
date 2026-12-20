import 'package:fitness_app/utils/workout_focus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('programme day names read as plain sentence case', () {
    expect(plainWorkoutTitle('Back & Biceps Thickness'), 'Back and biceps thickness');
    expect(plainWorkoutTitle('Chest & Triceps Hypertrophy'), 'Chest and triceps hypertrophy');
    expect(plainWorkoutTitle('CNS Recovery Day'), 'CNS recovery day');
    expect(plainWorkoutTitle('Full Body Movement Baseline A'), 'Full body movement baseline A');
  });
}
