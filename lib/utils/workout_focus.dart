import 'package:flutter/material.dart';

/// Short, plain name for a day's workout from its exercise names:
/// "Chest day", "Leg day", "Full body"… or "<Day> workout" when unclear.
String workoutFocusLabel(List<String> exerciseNames, String dayName) {
  final text = exerciseNames.join(' ').toLowerCase();
  const rules = <String, List<String>>{
    'Chest day': ['chest', 'bench', 'push-up', 'push up', 'fly', 'pec'],
    'Back day': ['back', 'row', 'pull-up', 'pull up', 'lat', 'deadlift', 'pulldown'],
    'Shoulder day': ['shoulder', 'overhead', 'lateral', 'delt'],
    'Arm day': ['bicep', 'curl', 'tricep', 'pushdown', 'skull'],
    'Leg day': ['leg', 'squat', 'lunge', 'calf', 'glute', 'hamstring', 'quad'],
    'Core day': ['abs', 'crunch', 'plank', 'core', 'sit-up', 'sit up'],
    'Cardio day': ['cardio', 'run', 'jump', 'burpee', 'hiit', 'cycle'],
  };
  String? best;
  int bestScore = 0;
  int groupsHit = 0;
  rules.forEach((label, words) {
    var score = 0;
    for (final w in words) {
      if (text.contains(w)) score++;
    }
    if (score > 0) groupsHit++;
    if (score > bestScore) {
      bestScore = score;
      best = label;
    }
  });
  if (groupsHit >= 4) return 'Full body';
  return best ?? '$dayName workout';
}

/// Exercise name without the "[Monday] " plan prefix.
String stripPlanDayPrefix(String name) =>
    name.replaceAll(RegExp(r'^\[\w+\]\s*'), '').trim();

/// Icon for a workout focus label from [workoutFocusLabel].
IconData workoutFocusIcon(String focusLabel) {
  switch (focusLabel) {
    case 'Leg day':
      return Icons.directions_run_rounded;
    case 'Back day':
      return Icons.rowing_rounded;
    case 'Shoulder day':
      return Icons.accessibility_new_rounded;
    case 'Arm day':
      return Icons.sports_mma_rounded;
    case 'Core day':
      return Icons.self_improvement_rounded;
    case 'Cardio day':
      return Icons.directions_bike_rounded;
    case 'Full body':
      return Icons.sports_gymnastics_rounded;
    default:
      return Icons.fitness_center_rounded;
  }
}

/// Plain, sentence-case title for a programme day name:
/// "Back & Biceps Thickness" → "Back and biceps thickness". Short all-caps
/// words (CNS, PR, the A in "Day A") are kept as they are.
String plainWorkoutTitle(String raw) {
  final words = raw.replaceAll(' & ', ' and ').trim().split(' ');
  String fix(String w, bool first) {
    if (w.isEmpty) return w;
    final letters = w.replaceAll(RegExp(r'[^A-Za-z]'), '');
    if (letters.isNotEmpty && letters.length <= 4 && letters == letters.toUpperCase()) {
      return w;
    }
    final lower = w.toLowerCase();
    return first ? lower[0].toUpperCase() + lower.substring(1) : lower;
  }
  return [for (var i = 0; i < words.length; i++) fix(words[i], i == 0)].join(' ');
}

