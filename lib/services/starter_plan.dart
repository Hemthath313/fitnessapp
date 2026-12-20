import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/workouts/providers/workout_provider.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/report_error.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Days of the free starter routine.
const List<String> starterPlanDays = ['Monday', 'Wednesday', 'Friday'];

/// Activates the free 3-day starter routine (Mon/Wed/Fri) and tells the user
/// how it went. Returns true on success.
///
/// The one implementation behind every "activate free starter plan" button
/// (Home cards, My Plan, Plan Builder).
///
/// With [replaceExisting], the current weekly plan is removed first, so the
/// starter days don't mix with an older plan's days.
Future<bool> activateFreeStarterPlan(
  BuildContext context, {
  bool replaceExisting = false,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final workoutProvider = Provider.of<WorkoutProvider>(context, listen: false);
    final statsProvider = Provider.of<StatisticsProvider>(context, listen: false);
    if (replaceExisting) await workoutProvider.deleteWeeklyPlan();
    await workoutProvider.restoreDefaultThreeDaySplit();
    await statsProvider.updateScheduledDays(
      starterPlanDays,
      effectiveDate: workoutProvider.currentNow,
    );
    messenger.showSnackBar(
      SnackBar(
        content: const Text(
          '3-day starter routine activated! Ready for your workout.',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: ColorManager.successDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
    return true;
  } catch (e, st) {
    reportError(e, st);
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          "Couldn't activate the starter plan. Check your connection and try again.",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: ColorManager.error,
      ),
    );
    return false;
  }
}
