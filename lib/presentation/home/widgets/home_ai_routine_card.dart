import 'package:fitness_app/model/workout_model.dart';
import 'package:fitness_app/presentation/custom_workouts/day_workout_session_page.dart';
import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/presentation/workouts/providers/workout_provider.dart';
import 'package:fitness_app/services/home_widget_sync.dart';
import 'package:fitness_app/services/notification_service.dart';
import 'package:fitness_app/utils/managers/app_font.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/utils/workout_focus.dart';
import 'package:fitness_app/presentation/workout_logs/workout_log_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitness_app/presentation/home/widgets/routine_no_plan_card.dart';
import 'package:fitness_app/presentation/home/widgets/routine_toolkit_cards.dart'
    show showOneRepMaxDialog;
import 'package:fitness_app/presentation/workout_tools/plate_calculator_sheet.dart';
import 'package:fitness_app/presentation/home/widgets/transformation_hero_card.dart';

class HomeAiRoutineCard extends StatefulWidget {
  const HomeAiRoutineCard({super.key});

  @override
  State<HomeAiRoutineCard> createState() => _HomeAiRoutineCardState();
}

class _HomeAiRoutineCardState extends State<HomeAiRoutineCard> {
  /// Day picked from the day dots; null = today (or the next training day).
  String? _selectedDay;
  Set<String> _localCompletedRoutineDaysToday = <String>{};

  static const List<String> _weekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _checkLocalCompletion();
  }

  Future<void> _checkLocalCompletion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      DateTime now = DateTime.now();
      if (mounted) {
        final wp = Provider.of<WorkoutProvider?>(context, listen: false);
        if (wp != null) {
          now = wp.currentNow;
        }
      }
      final todayKey = DateFormat('yyyy-MM-dd').format(now);
      final completedDays = <String>{};
      for (final day in _weekDays) {
        if (prefs.getBool('completed_routine_${day}_$todayKey') == true) {
          completedDays.add(day.toLowerCase());
        }
      }

      if (mounted &&
          (completedDays.length != _localCompletedRoutineDaysToday.length ||
              !completedDays.containsAll(_localCompletedRoutineDaysToday))) {
        setState(() {
          _localCompletedRoutineDaysToday = completedDays;
        });
      }
    } catch (_) {}
  }

  String _getNextWorkoutDay(String currentDay, Map<String, List<WorkoutModel>> grouped) {
    final currentIndex = _weekDays.indexOf(currentDay);
    if (currentIndex == -1) return '';

    for (int i = 1; i <= 6; i++) {
      final next = _weekDays[(currentIndex + i) % 7];
      if (grouped.containsKey(next)) {
        return next;
      }
    }
    return '';
  }

  String? _findMissedWorkoutDay(
    String todayName,
    Map<String, List<WorkoutModel>> grouped,
    WorkoutProvider wp,
  ) {
    final todayIndex = _weekDays.indexOf(todayName);
    if (todayIndex <= 0) return null; // Monday is the start of the week

    // Check earlier scheduled days this week (from Monday up to yesterday)
    for (int i = 0; i < todayIndex; i++) {
      final prevDay = _weekDays[i];
      if (grouped.containsKey(prevDay)) {
        final completed = wp.isDayWorkoutCompletedThisWeek(prevDay) ||
            _localCompletedRoutineDaysToday.contains(prevDay.toLowerCase());
        if (!completed) {
          return prevDay;
        }
      }
    }
    return null;
  }

  Future<void> _confirmResetPlan(
      BuildContext context, WorkoutProvider workoutProvider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ColorManager.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        title: Text('Reset your plan?', style: TextStyle(color: ColorManager.textPrimary)),
        content: Text(
          'This will clear your current workout split so you can build a fresh one.',
          style: TextStyle(color: ColorManager.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancel', style: TextStyle(color: ColorManager.textTertiary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            style: ElevatedButton.styleFrom(backgroundColor: ColorManager.error),
            child: const Text('Reset', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await workoutProvider.deleteWeeklyPlan();
      await workoutProvider.fetchAndSetWorkouts();
      if (context.mounted) {
        final statsProvider =
            Provider.of<StatisticsProvider>(context, listen: false);
        await statsProvider.clearScheduledDays();
        await statsProvider.resetWeeklyTarget();
      }
      _localCompletedRoutineDaysToday = <String>{};
      _selectedDay = null;
      try {
        await NotificationService().cancelWorkoutDayReminders();
        await NotificationService().cancelRestDayReminders();
      } catch (_) {}
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final transformationProvider = Provider.of<TransformationProvider?>(context);

    return Consumer<WorkoutProvider>(
      builder: (context, workoutProvider, _) {
        // Priority 1: Active Transformation Programme
        if (transformationProvider != null &&
            transformationProvider.hasActiveTransformation) {
          return TransformationHeroCard(transformationProvider: transformationProvider);
        }

        // Still finding out whether a programme is running (first load
        // after app start): a quiet placeholder instead of the weekly-plan
        // or "no plan" card, which would flash and then be replaced.
        if (transformationProvider != null && !transformationProvider.isReady) {
          return Padding(
            key: const Key('home_hero_loading'),
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Container(
              height: 240.h,
              decoration: BoxDecoration(
                color: ColorManager.surface,
                borderRadius: BorderRadius.circular(AppRadius.hero.r),
              ),
            ),
          );
        }

        // Priority 2: Active AI Workout Routine
        final planWorkouts = workoutProvider.allWorkouts
            .where((w) => w.name.startsWith('['))
            .toList();

        final Map<String, List<WorkoutModel>> grouped = {};
        for (var w in planWorkouts) {
          final match = RegExp(r'^\[(\w+)\]').firstMatch(w.name);
          if (match != null) {
            final day = match.group(1)!;
            grouped.putIfAbsent(day, () => []).add(w);
          }
        }

        if (grouped.isNotEmpty) {
          final todayName =
              DateFormat('EEEE').format(workoutProvider.currentNow);
          final bool isCompletedToday = grouped.containsKey(todayName) &&
              (_localCompletedRoutineDaysToday
                      .contains(todayName.toLowerCase()) ||
                  workoutProvider.isDayWorkoutCompletedToday(todayName) ||
                  workoutProvider.isDayWorkoutCompletedThisWeek(todayName));

          return _buildTodayHero(
            context: context,
            grouped: grouped,
            isCompletedToday: isCompletedToday,
            workoutProvider: workoutProvider,
          );
        }

        // Priority 3: No Active Workout Plan
        HomeWidgetSync.pushAfterFrame(HomeWidgetToday.noPlan);
        return const NoPlanCard();
      },
    );
  }

  /// Bold "Today" hero: one big answer to "what do I do today?", one action
  /// button, and the week as a row of day dots. No boxed cards, no swipe
  /// deck: the day dots pick which day the hero shows.
  Widget _buildTodayHero({
    required BuildContext context,
    required Map<String, List<WorkoutModel>> grouped,
    required bool isCompletedToday,
    required WorkoutProvider workoutProvider,
  }) {
    final todayName = DateFormat('EEEE').format(workoutProvider.currentNow);
    final bool isTodayWorkoutDay = grouped.containsKey(todayName);
    final String nextWorkoutDay = _getNextWorkoutDay(todayName, grouped);

    final sortedDays = grouped.keys.toList()
      ..sort((a, b) => _weekDays.indexOf(a).compareTo(_weekDays.indexOf(b)));

    // The day the hero shows: a day the user tapped, else today, else the
    // next scheduled day.
    final String focusDay = isTodayWorkoutDay
        ? todayName
        : (nextWorkoutDay.isNotEmpty ? nextWorkoutDay : sortedDays.first);
    final String day =
        (_selectedDay != null && grouped.containsKey(_selectedDay))
            ? _selectedDay!
            : focusDay;
    final List<WorkoutModel> workouts = grouped[day]!;
    final bool isToday = day == todayName;
    final bool isDone = _isDayDone(day, todayName, isCompletedToday, workoutProvider);

    final exerciseNames = workouts
        .map((w) => w.name.replaceAll(RegExp(r'^\[\w+\]\s*'), '').trim())
        .toList();

    // Home-screen widget: always today, whichever day the user tapped.
    _pushHomeWidget(
      grouped: grouped,
      todayName: todayName,
      nextWorkoutDay: nextWorkoutDay,
      isCompletedToday: isCompletedToday,
    );

    final String? missedDayName =
        _findMissedWorkoutDay(todayName, grouped, workoutProvider);
    final List<WorkoutModel>? missedWorkouts =
        missedDayName != null ? grouped[missedDayName] : null;

    // Status line above the big title.
    final String status;
    final Color statusColor;
    if (isDone) {
      status = isToday ? 'Done today · nice work' : 'Done this week · $day';
      statusColor = ColorManager.successText;
    } else if (isToday) {
      status = 'Today · $day';
      statusColor = ColorManager.primaryText;
    } else if (!isTodayWorkoutDay && day == nextWorkoutDay) {
      status = 'Rest day today · next up $day';
      statusColor = ColorManager.infoText;
    } else {
      status = 'Coming up · $day';
      statusColor = ColorManager.textSecondary;
    }

    final String buttonLabel;
    if (isDone) {
      buttonLabel = 'Repeat workout';
    } else if (isToday) {
      buttonLabel = "Start today's workout";
    } else if (!isTodayWorkoutDay && day == nextWorkoutDay) {
      buttonLabel = "Start $day's workout early";
    } else {
      buttonLabel = "Start $day's workout";
    }

    final int minutes = (workouts.length * 8).clamp(20, 90).toInt();
    final String preview = exerciseNames.take(3).join(' · ') +
        (exerciseNames.length > 3 ? '  +${exerciseNames.length - 3} more' : '');

    final focus = _focusLabel(exerciseNames, day);

    // The workout card: artwork circle on the right, everything else on the
    // left, day dots along the bottom. One card, one action.
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Container(
        key: const Key('home_today_card'),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: ColorManager.surface,
          borderRadius: BorderRadius.circular(AppRadius.hero.r),
          boxShadow: ColorManager.cardShadow,
        ),
        child: Stack(
          children: [
            Positioned(
              right: -28.w,
              top: 56.h,
              child: ExcludeSemantics(
                child: Container(
                  width: 112.w,
                  height: 112.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ColorManager.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(workoutFocusIcon(focus),
                      size: 52.w, color: ColorManager.primaryText),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 8.w, 14.h),
              child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Status line, with Re-plan and a quiet menu on the same row
          //    (no extra header: the day dots below show the schedule).
          Row(
            children: [
              Expanded(
                child: Text(
                  status,
                  key: const Key('home_today_status'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                // Re-plan: starter, builder, splits or a programme.
                onPressed: () => context.push(Routes.choosePlanRoute),
                style: TextButton.styleFrom(
                  foregroundColor: ColorManager.primaryText,
                  minimumSize: Size(44.w, 40.w),
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                ),
                child: Text(
                  'Re-plan',
                  style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
                ),
              ),
              _buildPlanMenu(context, workoutProvider),
            ],
          ),
          SizedBox(height: 2.h),
          Padding(
            padding: EdgeInsets.only(right: 84.w),
            child: Text(
            focus.toUpperCase(),
            key: const Key('home_today_title'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppFonts.displayFamily,
              color: ColorManager.textPrimary,
              fontSize: 24.sp,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              height: 1.1,
            ),
          ),
          ),
          SizedBox(height: 4.h),
          Padding(
            padding: EdgeInsets.only(right: 84.w),
            child: Text(
              '${workouts.length} exercises · about $minutes min',
              style: TextStyle(color: ColorManager.textSecondary, fontSize: 13.sp),
            ),
          ),
          if (preview.isNotEmpty) ...[
            SizedBox(height: 2.h),
            Padding(
              padding: EdgeInsets.only(right: 84.w),
              child: Text(
                preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: ColorManager.textTertiary, fontSize: 13.sp),
              ),
            ),
          ],

          // Missed workout catch-up: an opt-in line, not another card.
          if (missedDayName != null &&
              missedWorkouts != null &&
              missedWorkouts.isNotEmpty &&
              !isDone &&
              missedDayName != day) ...[
            SizedBox(height: 8.h),
            InkWell(
              onTap: () => _startSession(context, missedDayName, missedWorkouts),
              borderRadius: BorderRadius.circular(AppRadius.small.r),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8.h),
                child: Row(
                  children: [
                    Icon(Icons.history_rounded,
                        color: ColorManager.warningText, size: 18.sp),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        "Missed $missedDayName? Do it now",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ColorManager.warningText,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    // Did it but didn't log it: a pre-filled log, ticks it off.
                    TextButton(
                      key: const Key('home_missed_already_did'),
                      onPressed: () =>
                          WorkoutLogScreen.openForPlanDay(context, missedDayName),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.symmetric(horizontal: 8.w),
                      ),
                      child: Text(
                        'Already did it',
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          SizedBox(height: 14.h),

          // 3. One action.
          SizedBox(
            width: double.infinity,
            height: 46.h,
            child: isDone
                ? OutlinedButton.icon(
                    key: const Key('home_today_start_button'),
                    onPressed: () => _startSession(context, day, workouts),
                    icon: Icon(Icons.refresh_rounded, size: 20.sp),
                    label: Text(
                      buttonLabel,
                      style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ColorManager.textPrimary,
                      side: BorderSide(color: ColorManager.divider, width: 1.5),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.button.r),
                      ),
                    ),
                  )
                : ElevatedButton.icon(
                    key: const Key('home_today_start_button'),
                    onPressed: () => _startSession(context, day, workouts),
                    icon: Icon(Icons.play_arrow_rounded,
                        size: 22.sp, color: ColorManager.onMint),
                    label: Text(
                      buttonLabel,
                      style: TextStyle(
                        color: ColorManager.onMint,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorManager.primary,
                      foregroundColor: ColorManager.onMint,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.button.r),
                      ),
                    ),
                  ),
          ),
          SizedBox(height: 16.h),

          // 4. The week as day dots: tap a training day to see it above.
          _buildWeekDots(
            todayName: todayName,
            selectedDay: day,
            grouped: grouped,
            isCompletedToday: isCompletedToday,
            workoutProvider: workoutProvider,
          ),
        ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isDayDone(String day, String todayName, bool isCompletedToday,
      WorkoutProvider workoutProvider) {
    return (day == todayName && isCompletedToday) ||
        _localCompletedRoutineDaysToday.contains(day.toLowerCase()) ||
        workoutProvider.isDayWorkoutCompletedThisWeek(day);
  }

  void _startSession(
      BuildContext context, String dayName, List<WorkoutModel> workouts) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DayWorkoutSessionPage(
          dayName: dayName,
          workouts: workouts,
        ),
      ),
    ).then((_) {
      _checkLocalCompletion();
      if (mounted) setState(() {});
    });
  }

  /// Less-used plan actions live here so the hero keeps one button.
  Widget _buildPlanMenu(BuildContext context, WorkoutProvider workoutProvider) {
    return PopupMenuButton<String>(
      key: const Key('home_plan_menu'),
      tooltip: 'Plan options',
      icon: Icon(Icons.more_horiz_rounded, color: ColorManager.textSecondary),
      color: ColorManager.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile.r)),
      onSelected: (value) {
        switch (value) {
          case 'plates':
            PlateCalculatorSheet.show(context);
            break;
          case 'max':
            showOneRepMaxDialog(context);
            break;
          case 'bests':
            context.push(Routes.strengthAnalyticsRoute);
            break;
          case 'reset':
            _confirmResetPlan(context, workoutProvider);
            break;
        }
      },
      itemBuilder: (context) => [
        _menuItem('plates', Icons.fitness_center_rounded, 'Plate calculator',
            ColorManager.textPrimary),
        _menuItem('max', Icons.calculate_rounded, 'Estimated max',
            ColorManager.textPrimary),
        _menuItem('bests', Icons.emoji_events_rounded, 'Personal bests',
            ColorManager.textPrimary),
        const PopupMenuDivider(),
        _menuItem('reset', Icons.delete_outline_rounded, 'Reset plan',
            ColorManager.errorText),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(
      String value, IconData icon, String label, Color color) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20.sp, color: color),
          SizedBox(width: 12.w),
          Text(label, style: TextStyle(color: color, fontSize: 14.sp)),
        ],
      ),
    );
  }

  /// Seven day dots. Done = green tick, selected = action-colour ring,
  /// training day = filled dot, rest day = empty ring.
  Widget _buildWeekDots({
    required String todayName,
    required String selectedDay,
    required Map<String, List<WorkoutModel>> grouped,
    required bool isCompletedToday,
    required WorkoutProvider workoutProvider,
  }) {
    return Row(
      children: _weekDays.map((day) {
        final bool hasWorkout = grouped.containsKey(day);
        final bool isToday = day == todayName;
        final bool isSelected = day == selectedDay;
        final bool done = hasWorkout &&
            _isDayDone(day, todayName, isCompletedToday, workoutProvider);
        final double size = 30.w;

        Widget dot;
        if (done) {
          dot = Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ColorManager.success.withValues(alpha: 0.18),
              border: isSelected
                  ? Border.all(color: ColorManager.primary, width: 2)
                  : null,
            ),
            child: Icon(Icons.check_rounded,
                size: 16.sp, color: ColorManager.successText),
          );
        } else if (hasWorkout) {
          dot = Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? ColorManager.primary : ColorManager.surfaceLight,
            ),
          );
        } else {
          dot = Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ColorManager.divider, width: 1.5),
            ),
          );
        }

        final String state = done
            ? 'done'
            : (hasWorkout ? 'training day' : 'rest day');
        return Expanded(
          child: Semantics(
            button: hasWorkout,
            selected: isSelected,
            label: '$day${isToday ? ', today' : ''}, $state',
            child: InkWell(
              onTap: hasWorkout
                  ? () => setState(() => _selectedDay = day)
                  : null,
              borderRadius: BorderRadius.circular(AppRadius.small.r),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 6.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Text(
                        day.substring(0, 3),
                        style: TextStyle(
                          color: isToday
                              ? ColorManager.textPrimary
                              : ColorManager.textTertiary,
                          fontSize: 12.sp,
                          fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    SizedBox(height: 6.h),
                    dot,
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _focusLabel(List<String> exerciseNames, String dayName) =>
      workoutFocusLabel(exerciseNames, dayName);

  List<String> _namesFor(List<WorkoutModel> workouts) => workouts
      .map((w) => w.name.replaceAll(RegExp(r'^\[\w+\]\s*'), '').trim())
      .toList();

  void _pushHomeWidget({
    required Map<String, List<WorkoutModel>> grouped,
    required String todayName,
    required String nextWorkoutDay,
    required bool isCompletedToday,
  }) {
    final today = grouped[todayName];
    if (today != null) {
      final names = _namesFor(today);
      HomeWidgetSync.pushAfterFrame(HomeWidgetToday.workout(
        title: _focusLabel(names, todayName),
        exercises: names.length,
        done: isCompletedToday,
      ));
      return;
    }
    final next = grouped[nextWorkoutDay];
    HomeWidgetSync.pushAfterFrame(HomeWidgetToday.restDay(
      next: next == null
          ? null
          : '${_focusLabel(_namesFor(next), nextWorkoutDay)} on $nextWorkoutDay',
    ));
  }
}
