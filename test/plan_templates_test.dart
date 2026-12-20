import 'package:fitness_app/data/exercise_data.dart';
import 'package:fitness_app/data/plan_templates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PlanTemplates', () {
    test('every exercise name exists in the catalogue', () {
      for (final name in PlanTemplates.allNames) {
        expect(ExerciseData.findByName(name), isNotNull, reason: name);
      }
    });

    test('3 to 6 days give that many days', () {
      for (final days in [3, 4, 5, 6]) {
        expect(PlanTemplates.forDays(days).length, days);
      }
    });

    test('no exercise twice in one day, at the gym or at home', () {
      for (final days in [3, 4, 5, 6]) {
        for (final day in PlanTemplates.forDays(days)) {
          for (final home in [false, true]) {
            final names = day.slots.map((s) => s.nameFor(home: home)).toList();
            expect(names.toSet().length, names.length,
                reason: '${day.title} (${home ? 'home' : 'gym'})');
          }
        }
      }
    });

    test('A and B days are different workouts', () {
      List<String> gym(PlanDayTemplate d) => d.slots.map((s) => s.gym).toList();
      final ppl = PlanTemplates.pushPullLegs;
      expect(gym(ppl[0]), isNot(equals(gym(ppl[3]))));
      expect(gym(ppl[1]), isNot(equals(gym(ppl[4]))));
      expect(gym(ppl[2]), isNot(equals(gym(ppl[5]))));
    });

    test('every gym week trains a hinge, hamstrings, calves and core', () {
      for (final days in [3, 4, 5, 6]) {
        final names = [
          for (final d in PlanTemplates.forDays(days))
            for (final s in d.slots) s.gym.toLowerCase(),
        ];
        expect(names.any((n) => n.contains('deadlift')), isTrue, reason: '$days days: hinge');
        expect(names.any((n) => n.contains('leg curl') || n.contains('deadlift')), isTrue,
            reason: '$days days: hamstrings');
        expect(names.any((n) => n.contains('calf')), isTrue, reason: '$days days: calves');
        expect(names.any((n) => n.contains('crunch') || n.contains('leg raise')), isTrue,
            reason: '$days days: core');
        expect(names.any((n) => n.contains('lateral raise')), isTrue, reason: '$days days: side delts');
      }
    });

    test('no behind-the-neck pressing', () {
      expect(PlanTemplates.allNames.any((n) => n.toLowerCase().contains('behind head')), isFalse);
    });

    test('the goal sets the reps', () {
      expect(PlanTemplates.doseFor(SlotRole.main, PlanGoal.strength, level: 'Intermediate').reps, '5 reps');
      expect(PlanTemplates.doseFor(SlotRole.main, PlanGoal.muscle).reps, '6-10 reps');
      expect(PlanTemplates.doseFor(SlotRole.accessory, PlanGoal.fatLoss).reps, '12-15 reps');
      expect(PlanTemplates.goalFromLabel('Muscle Build (Hypertrophy)'), PlanGoal.muscle);
      expect(PlanTemplates.goalFromLabel('Fat Loss'), PlanGoal.fatLoss);
      expect(PlanTemplates.goalFromLabel('Strength'), PlanGoal.strength);
    });

    test('beginners do a set less on big lifts, advanced a set more on main lifts', () {
      expect(PlanTemplates.doseFor(SlotRole.main, PlanGoal.strength, level: 'Beginner').sets, 4);
      expect(PlanTemplates.doseFor(SlotRole.main, PlanGoal.strength, level: 'Advanced').sets, 6);
      expect(PlanTemplates.doseFor(SlotRole.accessory, PlanGoal.strength, level: 'Beginner').sets, 3);
    });

    test('fat-loss finisher is real cardio', () {
      for (final home in [false, true]) {
        final name = PlanTemplates.cardioFinisher(home: home);
        expect(ExerciseData.cardio.any((e) => e.name == name), isTrue, reason: name);
        expect(name, isNot('Bridge Pose'));
      }
    });
  });
}
