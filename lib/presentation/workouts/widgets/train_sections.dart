import 'package:fitness_app/data/transformation_plans_data.dart';
import 'package:fitness_app/model/workout_model.dart';
import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/home/widgets/gradient_hero_card.dart'
    show HeroImages, heroToneColor;
import 'package:fitness_app/presentation/home/widgets/routine_toolkit_cards.dart'
    show showOneRepMaxDialog;
import 'package:fitness_app/presentation/journal/widgets/weekly_schedule_widget.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_widgets.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/presentation/workout_tools/plate_calculator_sheet.dart';
import 'package:fitness_app/presentation/workout_tools/workout_timer_sheet.dart';
import 'package:fitness_app/presentation/widgets/icon_badge.dart';
import 'package:fitness_app/presentation/workouts/providers/workout_provider.dart';
import 'package:fitness_app/presentation/workout_logs/workout_log_screen.dart';
import 'package:fitness_app/services/notification_service.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/utils/workout_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

const List<String> _weekDays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Small grey section label used across Train ("This week", "Programmes").
class TrainSectionLabel extends StatelessWidget {
  const TrainSectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: ColorManager.textSecondary,
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// One flat row: leading mark, title, subtitle, trailing. Thin divider on top.
class TrainRow extends StatelessWidget {
  const TrainRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.showDivider = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Thin line on top; off inside a framed card.
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 56.h),
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: showDivider
            ? BoxDecoration(
                border: Border(top: BorderSide(color: ColorManager.divider, width: 0.8)),
              )
            : null,
        child: Row(
          children: [
            if (leading != null) ...[leading!, SizedBox(width: 12.w)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: 2.h),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ColorManager.textTertiary,
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[SizedBox(width: 8.w), trailing!],
          ],
        ),
      ),
    );
  }
}

/// "This week": today's workout first (highlighted, the only solid Start
/// button on the screen), then the other training days in week order. Done
/// days get a tick, skipped days a grey "Missed", later days just a chevron
/// (tap to preview). On a rest day the top line says what's next.
class TrainWeekPlan extends StatelessWidget {
  const TrainWeekPlan({super.key});

  void _start(BuildContext context, String day, List<WorkoutModel> workouts) {
    context.push(
      Routes.dayWorkoutSessionRoute,
      extra: {'dayName': day, 'workouts': workouts},
    );
  }

  Future<void> _confirmReset(BuildContext context, WorkoutProvider wp) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ColorManager.surface,
        title: Text('Reset your plan?',
            style: TextStyle(color: ColorManager.textPrimary)),
        content: Text(
          'This clears your weekly plan so you can pick a new one.',
          style: TextStyle(color: ColorManager.textSecondary),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Reset', style: TextStyle(color: ColorManager.errorText)),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    final stats = Provider.of<StatisticsProvider>(context, listen: false);
    try {
      await wp.deleteWeeklyPlan();
      await wp.fetchAndSetWorkouts();
      await stats.clearScheduledDays();
      await stats.resetWeeklyTarget();
      try {
        await NotificationService().cancelWorkoutDayReminders();
        await NotificationService().cancelRestDayReminders();
      } catch (_) {}
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Couldn't reset your plan. Try again.")));
      }
    }
  }

  void _preview(BuildContext context, String day, List<WorkoutModel> workouts,
      {bool missed = false}) {
    final names = workouts.map((w) => stripPlanDayPrefix(w.name)).toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ColorManager.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero.r)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(day,
                  style: TextStyle(
                      color: ColorManager.textSecondary,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600)),
              Text(
                workoutFocusLabel(names, day),
                style: TextStyle(
                  color: ColorManager.textPrimary,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8.h),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: 320.h),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (var i = 0; i < workouts.length; i++)
                      TrainRow(
                        title: names[i],
                        trailing: Text(
                          workouts[i].doseText,
                          style: TextStyle(
                              color: ColorManager.textTertiary, fontSize: 13.sp),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
              SizedBox(
                width: double.infinity,
                height: 50.h,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _start(context, day, workouts);
                  },
                  icon: Icon(Icons.play_arrow_rounded, color: ColorManager.onMint),
                  label: Text(missed ? 'Do it now' : 'Start workout',
                      style: TextStyle(
                          color: ColorManager.onMint,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColorManager.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.button.r)),
                  ),
                ),
              ),
              // Done it already but didn't log it: one tap to a pre-filled log.
              if (missed) ...[
                SizedBox(height: 8.h),
                SizedBox(
                  width: double.infinity,
                  height: 44.h,
                  child: TextButton(
                    key: Key('train_already_did_${day.toLowerCase()}'),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      WorkoutLogScreen.openForPlanDay(context, day);
                    },
                    child: Text(
                      'I already did this',
                      style: TextStyle(
                        color: ColorManager.primaryText,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<WorkoutProvider>(
      builder: (context, wp, _) {
        final grouped = <String, List<WorkoutModel>>{};
        for (final w in wp.allWorkouts) {
          final m = RegExp(r'^\[(\w+)\]').firstMatch(w.name);
          if (m != null) grouped.putIfAbsent(m.group(1)!, () => []).add(w);
        }
        // No weekly plan: the existing widget handles "choose a plan" and
        // single saved exercises.
        if (grouped.isEmpty) return const WeeklyScheduleWidget();

        final today = DateFormat('EEEE').format(wp.currentNow);
        final todayIdx = _weekDays.indexOf(today);
        final days = grouped.keys.toList()
          ..sort((a, b) => _weekDays.indexOf(a).compareTo(_weekDays.indexOf(b)));
        final hasToday = grouped.containsKey(today);
        final others = days.where((d) => d != today).toList();

        // Rest day: the next training day after today (wrapping to next week).
        String? nextDay;
        if (!hasToday && days.isNotEmpty) {
          nextDay = days.firstWhere(
            (d) => _weekDays.indexOf(d) > todayIdx,
            orElse: () => days.first,
          );
        }

        return Column(
          key: const Key('train_week_plan'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TrainSectionLabel(
              'This week · ${days.length}-day plan',
              trailing: PopupMenuButton<String>(
                key: const Key('train_plan_menu'),
                tooltip: 'Plan options',
                color: ColorManager.surface,
                icon: Icon(Icons.more_horiz_rounded, color: ColorManager.textSecondary),
                onSelected: (v) {
                  if (v == 'change') context.push(Routes.choosePlanRoute);
                  if (v == 'edit') context.push(Routes.workoutGeneratorRoute);
                  if (v == 'reset') _confirmReset(context, wp);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    key: const Key('train_change_plan'),
                    value: 'change',
                    child: Text('Change plan',
                        style: TextStyle(color: ColorManager.textPrimary, fontSize: 14.sp)),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit plan',
                        style: TextStyle(color: ColorManager.textPrimary, fontSize: 14.sp)),
                  ),
                  PopupMenuItem(
                    value: 'reset',
                    child: Text('Reset plan',
                        style: TextStyle(color: ColorManager.errorText, fontSize: 14.sp)),
                  ),
                ],
              ),
            ),
            SizedBox(height: 6.h),
            if (hasToday)
              _todayCard(
                _dayRow(context, wp, today, grouped[today]!,
                    isToday: true, isPast: false),
              )
            else if (nextDay != null)
              _todayCard(_restDayRow(context, nextDay, grouped[nextDay]!)),
            SizedBox(height: 6.h),
            for (final day in others)
              _dayRow(context, wp, day, grouped[day]!,
                  isToday: false,
                  isPast: _weekDays.indexOf(day) < todayIdx),
          ],
        );
      },
    );
  }

  /// Soft blue frame that marks today's row.
  Widget _todayCard(Widget child) {
    return Container(
      key: const Key('train_today_card'),
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(color: ColorManager.primary.withValues(alpha: 0.45)),
      ),
      child: child,
    );
  }

  /// Rest day: what's next, with a quiet way to train anyway.
  Widget _restDayRow(
      BuildContext context, String nextDay, List<WorkoutModel> workouts) {
    final names = workouts.map((w) => stripPlanDayPrefix(w.name)).toList();
    final focus = workoutFocusLabel(names, nextDay);
    return TrainRow(
      key: const Key('train_rest_day'),
      leading: IconBadge(
          icon: Icons.self_improvement_rounded, color: ColorManager.successText),
      title: 'Rest day today',
      subtitle: 'Next: ${nextDay.substring(0, 3)} · $focus',
      showDivider: false,
      trailing: TextButton(
        key: const Key('train_anyway_button'),
        onPressed: () => _preview(context, nextDay, workouts),
        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
        child: Text(
          'Train anyway',
          style: TextStyle(
            color: ColorManager.primaryText,
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      onTap: () => _preview(context, nextDay, workouts),
    );
  }

  Widget _dayRow(BuildContext context, WorkoutProvider wp, String day,
      List<WorkoutModel> workouts,
      {required bool isToday, required bool isPast}) {
    final names = workouts.map((w) => stripPlanDayPrefix(w.name)).toList();
    final done = wp.isDayWorkoutCompletedThisWeek(day) ||
        (isToday && wp.isDayWorkoutCompletedToday(day));

    final focus = workoutFocusLabel(names, day);
    final missed = !done && isPast;
    // Done = green tick badge; otherwise the workout's own icon (blue for
    // today, grey for later days).
    final Widget leading = done
        ? IconBadge(icon: Icons.check_rounded, color: ColorManager.successText)
        : IconBadge(
            icon: workoutFocusIcon(focus),
            color: isToday ? ColorManager.primaryText : ColorManager.textSecondary,
          );

    final Widget trailing;
    if (done) {
      trailing = Text('Done',
          style: TextStyle(color: ColorManager.successText, fontSize: 13.sp, fontWeight: FontWeight.w600));
    } else if (isToday) {
      trailing = SizedBox(
        height: 36.h,
        child: ElevatedButton(
          key: const Key('today_start_button'),
          onPressed: () => _start(context, day, workouts),
          style: ElevatedButton.styleFrom(
            backgroundColor: ColorManager.primary,
            foregroundColor: ColorManager.onMint,
            elevation: 0,
            minimumSize: Size(72.w, 36.h),
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.small.r)),
          ),
          child: Text('Start',
              style: TextStyle(color: ColorManager.onMint, fontSize: 14.sp, fontWeight: FontWeight.w700)),
        ),
      );
    } else if (missed) {
      // Skipped earlier this week: say so, quietly.
      trailing = Container(
        key: Key('train_missed_${day.toLowerCase()}'),
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
        decoration: BoxDecoration(
          color: ColorManager.surfaceDark,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Text('Missed',
            style: TextStyle(
                color: ColorManager.textTertiary,
                fontSize: 11.sp,
                fontWeight: FontWeight.w600)),
      );
    } else {
      // Later this week: preview only. Today keeps the only Start.
      trailing = Icon(Icons.chevron_right_rounded,
          color: ColorManager.textTertiary, size: 20.sp);
    }

    return TrainRow(
      key: Key('train_day_${day.toLowerCase()}'),
      leading: leading,
      title: '${day.substring(0, 3)} · $focus',
      showDivider: !isToday,
      subtitle: isToday
          ? 'Today · ${workouts.length} exercises'
          : '${workouts.length} exercises',
      trailing: trailing,
      onTap: () => _preview(context, day, workouts, missed: missed),
    );
  }
}

/// Programmes and challenges as rows. A running programme shows its day.
class TrainProgrammes extends StatelessWidget {
  const TrainProgrammes({super.key});

  /// "Beginner to Intermediate" -> "All levels" so the card stays short.
  static String _shortLevel(String difficulty) =>
      difficulty.contains(' to ') ? 'All levels' : difficulty;

  Future<void> _openSplits(BuildContext context) async {
    final sub = maybeSubscription(context, listen: false);
    // Pro, or a running 24-hour trial earned with a rewarded ad.
    if ((sub?.isPremium ?? false) || await ProPlansTrial.isActive()) {
      if (context.mounted) context.push(Routes.workoutSplitsRoute);
      return;
    }
    if (!context.mounted) return;
    // Weekly ad trial when available, otherwise the paywall.
    if (await ProPlansTrial.offer(context) && context.mounted) {
      context.push(Routes.workoutSplitsRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    TransformationProvider? tp;
    try {
      tp = Provider.of<TransformationProvider?>(context);
    } on ProviderNotFoundException {
      tp = null;
    }
    final active = (tp != null && tp.hasActiveTransformation)
        ? tp.activeTransformation
        : null;
    final isPro = maybeSubscription(context)?.isPremium ?? false;

    return Column(
      key: const Key('train_programmes'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TrainSectionLabel(
          'Programmes and challenges',
          trailing: TextButton(
            onPressed: () => context.push(Routes.transformationPlansRoute),
            child: Text('See all',
                style: TextStyle(color: ColorManager.primaryText, fontSize: 14.sp, fontWeight: FontWeight.w600)),
          ),
        ),
        SizedBox(height: 8.h),
        // Picture cards in a sideways shelf: programmes are a highlight,
        // so they get their athlete photos (rows undersold them).
        SizedBox(
          height: 160.h,
          child: ListView(
            key: const Key('train_programme_shelf'),
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              for (final plan in TransformationPlansData.allPlans) ...[
                ProgrammePictureCard(
                  key: Key('train_programme_${plan.id}'),
                  width: 240.w,
                  tone: heroToneColor(HeroImages.toneForPlan(plan.id)),
                  title: plan.title,
                  meta: '${plan.durationDays} days · ${_shortLevel(plan.difficulty)}',
                  photo: HeroImages.photoForPlan(plan.id),
                  progress: active != null && active.planId == plan.id && active.totalDays > 0
                      ? (active.currentDay / active.totalDays).clamp(0.0, 1.0)
                      : null,
                  progressLabel: active != null && active.planId == plan.id
                      ? 'Day ${active.currentDay} of ${active.totalDays}'
                      : null,
                  onTap: () {
                    if (active != null && active.planId == plan.id) {
                      context.push(Routes.transformationRoadmapRoute);
                    } else {
                      context.push(
                        '${Routes.transformationPlanDetailRoute}?planId=${plan.id}',
                        extra: plan,
                      );
                    }
                  },
                ),
                SizedBox(width: 12.w),
              ],
              ProgrammePictureCard(
                key: const Key('workouts_more_sixpack'),
                width: 240.w,
                tone: ColorManager.heroPurple,
                title: '30-day six-pack challenge',
                meta: '30 days · Short daily core',
                photo: HeroImages.sixPackPhoto,
                onTap: () => context.push(Routes.sixPackChallengeRoute),
              ),
            ],
          ),
        ),
        SizedBox(height: 8.h),
        TrainRow(
          key: const Key('workouts_more_splits'),
          leading: const IconBadge(icon: Icons.view_week_rounded, square: true, size: 44),
          title: 'Workout splits',
          subtitle: 'Push/Pull/Legs, Upper/Lower, Full body',
          trailing: isPro
              ? Icon(Icons.chevron_right_rounded, color: ColorManager.textTertiary, size: 20.sp)
              : Text('PRO',
                  style: TextStyle(
                      color: ColorManager.warningText,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700)),
          onTap: () => _openSplits(context),
        ),
      ],
    );
  }
}

/// Tools as one row of chips: things you use for a moment, not sections.
class TrainTools extends StatelessWidget {
  const TrainTools({super.key});

  @override
  Widget build(BuildContext context) {
    Widget chip(Key key, IconData icon, String label, VoidCallback onTap) {
      return Material(
        key: key,
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill.r),
          child: Container(
            constraints: BoxConstraints(minHeight: 44.h),
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18.sp, color: ColorManager.primaryText),
                SizedBox(width: 6.w),
                Text(label,
                    style: TextStyle(
                        color: ColorManager.textPrimary,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TrainSectionLabel('Tools and guides'),
        SizedBox(height: 10.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: [
            chip(const Key('train_tool_timer'), Icons.timer_outlined,
                'Timer', () => WorkoutTimerSheet.show(context)),
            chip(const Key('train_tool_plates'), Icons.fitness_center_rounded,
                'Plate calculator', () => PlateCalculatorSheet.show(context)),
            chip(const Key('train_tool_max'), Icons.calculate_rounded,
                'Estimated max', () => showOneRepMaxDialog(context)),
            chip(const Key('workouts_more_recovery'), Icons.self_improvement_rounded,
                'Pain relief', () => context.push(Routes.recoveryRoute)),
            chip(const Key('workouts_more_exercise_week'), Icons.school_rounded,
                'Exercise of the week', () => context.push(Routes.exerciseOfTheWeekRoute)),
            chip(const Key('train_tool_pdf_guides'), Icons.picture_as_pdf_rounded,
                'Plan Blueprint', () => context.push(Routes.proPdfGuidesRoute)),
          ],
        ),
      ],
    );
  }
}

/// A programme picture card: text on the left, the athlete photo on a soft
/// blue circle on the right, an optional progress bar for a running one.
/// Used in the Train shelf (fixed width) and the Programmes list (full width).
class ProgrammePictureCard extends StatelessWidget {
  const ProgrammePictureCard({
    super.key,
    required this.title,
    required this.meta,
    required this.onTap,
    this.photo,
    this.progress,
    this.progressLabel,
    this.width,
    this.tag,
    this.tagColor,
    this.tone,
  });

  /// The programme's own deep card colour ([heroToneColor]). Null = the
  /// standard card surface.
  final Color? tone;

  /// Card width; null fills the available width.
  final double? width;

  /// Optional small tag after the meta line ("PRO", "Recommended").
  final String? tag;
  final Color? tagColor;

  final String title;
  final String meta;
  final String? photo;
  final double? progress;
  final String? progressLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.card.r);
    // Dark mode: the deep programme tone with light text. Light mode: a soft
    // tint of that tone with dark text, so it isn't a heavy block on white.
    final toned = tone != null && ColorManager.isDark;
    final Color background = tone == null
        ? ColorManager.surface
        : (ColorManager.isDark ? tone! : ColorManager.softTone(tone!));
    final Color titleColor = toned ? Colors.white : ColorManager.textPrimary;
    final Color accentColor =
        toned ? ColorManager.brandTextDark : ColorManager.primaryText;
    final Color mutedColor = toned ? Colors.white70 : ColorManager.textSecondary;
    return SizedBox(
      width: width ?? double.infinity,
      child: Material(
        color: background,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -36.w,
                top: 18.h,
                child: Container(
                  width: 140.w,
                  height: 140.w,
                  decoration: BoxDecoration(
                    color: toned
                        ? Colors.white.withValues(alpha: 0.06)
                        : (tone != null
                            ? Colors.white.withValues(alpha: 0.55)
                            : ColorManager.primarySoft),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              if (photo != null)
                Positioned(
                  right: -4.w,
                  bottom: 0,
                  child: ExcludeSemantics(
                    child: Image.asset(
                      photo!,
                      height: 136.h,
                      width: 96.w,
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomRight,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(14.w, 14.h, 104.w, 14.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (tag != null) ...[
                          SizedBox(width: 6.w),
                          Text(
                            tag!,
                            style: TextStyle(
                              color: tagColor ??
                                  (toned ? ColorManager.premium : ColorManager.warningText),
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const Spacer(),
                    if (progress != null) ...[
                      Text(
                        progressLabel ?? '',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3.r),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 4.h,
                          color: ColorManager.primary,
                          backgroundColor: toned
                              ? Colors.white.withValues(alpha: 0.15)
                              : ColorManager.divider,
                        ),
                      ),
                    ] else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View plan',
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: accentColor, size: 18.sp),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
