import 'package:fitness_app/model/workout_split.dart';
import 'package:fitness_app/utils/router/router.dart';

final List<WorkoutSplit> workoutSplits = [
  WorkoutSplit(
    name: 'Bro split',
    description: 'One body part a day. Long, focused sessions.',
    recommendedDays: 5,
    route: Routes.broSplit,
  ),
  WorkoutSplit(
    name: 'Push / pull / legs',
    description:
        'Push (chest, shoulders, triceps), pull (back, biceps) and legs, each twice a week.',
    recommendedDays: 6,
    route: Routes.pushPullLegsSplit,
  ),
  WorkoutSplit(
    name: 'Upper / lower',
    description:
        'Upper and lower body take turns, each trained twice a week.',
    recommendedDays: 4,
    route: Routes.upperLowerSplit,
  ),
  WorkoutSplit(
    name: 'Full body',
    description:
        'Your whole body every session. Best for beginners and busy weeks.',
    recommendedDays: 3,
    route: Routes.fullBodySplit,
  ),
];
