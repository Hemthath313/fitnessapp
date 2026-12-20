import 'package:fitness_app/model/personal_record_model.dart';
import 'package:fitness_app/model/workout_log.dart';
import 'package:fitness_app/model/workout_session_model.dart';
import 'package:fitness_app/presentation/main/pages/main_page.dart';
import 'package:fitness_app/presentation/profile/providers/profile_provider.dart';
import 'package:fitness_app/presentation/progress/progress_data.dart';
import 'package:fitness_app/services/repeat_workout.dart';
import 'package:fitness_app/services/strength_service.dart';
import 'package:fitness_app/services/workout_log_service.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/units.dart';
import 'package:fitness_app/utils/workout_focus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

/// One fact on the card: "Last workout · Chest day · Yesterday".
class ProgressFact {
  const ProgressFact({
    required this.key,
    required this.label,
    required this.value,
    required this.detail,
  });

  final String key;
  final String label;
  final String value;
  final String detail;
}

/// Works out the card's facts from real data only; nothing is invented.
class TodayProgressFacts {
  TodayProgressFacts._();

  /// Last workout, or null when there is none.
  static ProgressFact? lastWorkout(List<WorkoutSession> sessions, DateTime now) {
    final last = RepeatWorkout.latest(sessions);
    if (last == null) return null;
    final names = last.exercises.map((e) => e.exerciseName).toList();
    final when = RepeatWorkout.whenLabel(RepeatWorkout.dateOf(last), now);
    return ProgressFact(
      key: 'today_progress_last',
      label: 'Last workout',
      value: workoutFocusLabel(names, last.dayName),
      detail: when[0].toUpperCase() + when.substring(1),
    );
  }

  /// The most recent personal best, or null when there is none.
  static ProgressFact? bestLift(List<PersonalRecord> records) {
    if (records.isEmpty) return null;
    final pr = (List<PersonalRecord>.from(records)
          ..sort((a, b) => b.achievedAt.compareTo(a.achievedAt)))
        .first;
    final detail = pr.weight > 0
        ? '${Units.fmtSmart(pr.weight)} ${Units.label} × ${pr.reps}'
        : '${pr.reps} reps';
    return ProgressFact(
      key: 'today_progress_best',
      label: 'Best lift',
      value: pr.exerciseName,
      detail: detail,
    );
  }

  /// Weight change over the last 30 days, else the latest reading.
  static ProgressFact? weight(List<TimedValue> entries, DateTime now) {
    if (entries.isEmpty) return null;
    final delta = ProgressData.deltaInRange(entries, ProgressRange.month, now);
    if (delta != null) {
      final String value;
      if (delta.abs() < 0.05) {
        value = 'No change';
      } else {
        final sign = delta < 0 ? '−' : '+';
        value = '$sign${Units.fmt(delta.abs(), 1)} ${Units.label}';
      }
      return ProgressFact(
        key: 'today_progress_weight',
        label: 'Weight',
        value: value,
        detail: 'Last 30 days',
      );
    }
    return ProgressFact(
      key: 'today_progress_weight',
      label: 'Weight',
      value: '${Units.fmt(entries.last.value, 1)} ${Units.label}',
      detail: 'Latest',
    );
  }
}

/// Today tab: "Your progress" in one small card: last workout, latest
/// personal best and weight change. Shown only once the user has done a
/// workout; each fact hides when there is no data for it. Tapping opens
/// the Progress tab.
class TodayProgressCard extends StatefulWidget {
  const TodayProgressCard({
    super.key,
    this.sessionsStream,
    this.logsStream,
    this.weightEntries,
    this.now,
  });

  /// Test hooks. Real data comes from the workout log and profile.
  final Stream<List<WorkoutSession>>? sessionsStream;
  final Stream<List<WorkoutLog>>? logsStream;
  final List<TimedValue>? weightEntries;
  final DateTime? now;

  @override
  State<TodayProgressCard> createState() => _TodayProgressCardState();
}

class _TodayProgressCardState extends State<TodayProgressCard> {
  // Weight history is loaded once per signed-in account if Progress
  // hasn't loaded it yet (a new account after log out loads its own).
  static String? _weightRequestedFor;

  final WorkoutLogService _logService = WorkoutLogService();
  final StrengthService _strengthService = StrengthService();
  late Stream<List<WorkoutSession>> _sessionsStream;
  late Stream<List<WorkoutLog>> _logsStream;

  @override
  void initState() {
    super.initState();
    _sessionsStream = widget.sessionsStream ?? _logService.getSessions();
    _logsStream = widget.logsStream ?? _logService.getLogs();
    if (widget.weightEntries == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        String? uid;
        try {
          uid = FirebaseAuth.instance.currentUser?.uid;
        } catch (_) {}
        if (uid == null || uid == _weightRequestedFor) return;
        final profile = Provider.of<ProfileProvider?>(context, listen: false);
        if (profile == null || profile.weightEntries.isNotEmpty) return;
        _weightRequestedFor = uid;
        profile.loadMeasurementHistory().catchError((_) {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.now ?? DateTime.now();
    final weights = widget.weightEntries ??
        Provider.of<ProfileProvider?>(context)?.weightEntries ??
        const <TimedValue>[];

    return StreamBuilder<List<WorkoutSession>>(
      stream: _sessionsStream,
      builder: (context, sessionSnap) {
        return StreamBuilder<List<WorkoutLog>>(
          stream: _logsStream,
          builder: (context, logSnap) {
            final sessions = sessionSnap.data ?? const <WorkoutSession>[];
            final last = TodayProgressFacts.lastWorkout(sessions, now);
            // Nothing to show before the first workout.
            if (last == null) return const SizedBox.shrink();

            List<PersonalRecord> prs = const [];
            try {
              prs = _strengthService
                  .getAllTimePRs(
                    sessions: sessions,
                    legacyLogs: logSnap.data ?? const <WorkoutLog>[],
                  )
                  .values
                  .toList();
            } catch (_) {}

            final facts = <ProgressFact>[
              last,
              if (TodayProgressFacts.bestLift(prs) case final best?) best,
              if (TodayProgressFacts.weight(weights, now) case final w?) w,
            ];
            return _card(facts);
          },
        );
      },
    );
  }

  Widget _card(List<ProgressFact> facts) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 16.h),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ColorManager.surface,
          borderRadius: BorderRadius.circular(AppRadius.card.r),
          boxShadow: ColorManager.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
          key: const Key('today_progress_card'),
          borderRadius: BorderRadius.circular(AppRadius.card.r),
          onTap: () => MainPage.tabRequest.value = MainPage.progressTab,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Your progress',
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      'See all',
                      style: TextStyle(
                        color: ColorManager.primaryText,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: ColorManager.primaryText, size: 16.sp),
                  ],
                ),
                SizedBox(height: 12.h),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < facts.length; i++) ...[
                        if (i > 0)
                          Container(
                            width: 1,
                            margin: EdgeInsets.symmetric(horizontal: 12.w),
                            color: ColorManager.divider,
                          ),
                        Expanded(child: _fact(facts[i])),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _fact(ProgressFact f) {
    final (IconData icon, Color color) = switch (f.key) {
      'today_progress_best' => (
          Icons.emoji_events_rounded,
          ColorManager.warningText
        ),
      'today_progress_weight' => (
          Icons.monitor_weight_outlined,
          ColorManager.infoText
        ),
      _ => (Icons.history_rounded, ColorManager.primaryText),
    };
    return Column(
      key: Key(f.key),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 14.sp),
            SizedBox(width: 4.w),
            Flexible(
              child: Text(
                f.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ColorManager.textTertiary,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 6.h),
        Text(
          f.value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: ColorManager.textPrimary,
            fontSize: 13.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          f.detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: ColorManager.textSecondary,
            fontSize: 12.sp,
          ),
        ),
      ],
    );
  }
}
