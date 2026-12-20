import 'package:fitness_app/model/workout_split.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class SplitMeta {
  const SplitMeta({
    required this.icon,
    required this.accent,
    required this.level,
    required this.durationLabel,
    required this.rhythm,
    required this.bestFor,
  });

  final IconData icon;
  final Color accent;
  final String level;
  final String durationLabel;
  final List<String> rhythm;
  final String bestFor;
}

class WorkoutSplitListPage extends StatefulWidget {
  final List<WorkoutSplit> workoutSplits;

  const WorkoutSplitListPage({super.key, required this.workoutSplits});

  /// Returns the metadata for a given split route so each card is visually
  /// distinct and shows its weekly rhythm.
  static SplitMeta metaFor(WorkoutSplit split) {
    switch (split.route) {
      case Routes.broSplit:
        return SplitMeta(
          icon: Icons.accessibility_new_rounded,
          accent: ColorManager.warningText,
          level: 'Intermediate',
          durationLabel: '~55 min',
          rhythm: const ['Chest', 'Back', 'Shoulders', 'Arms', 'Legs'],
          bestFor: 'Focused volume per muscle',
        );
      case Routes.pushPullLegsSplit:
        return SplitMeta(
          icon: Icons.repeat_rounded,
          accent: ColorManager.primaryText,
          level: 'Advanced',
          durationLabel: '~60 min',
          rhythm: const ['Push', 'Pull', 'Legs', 'Rest', 'Push', 'Pull', 'Legs'],
          bestFor: 'Max muscle growth',
        );
      case Routes.upperLowerSplit:
        return SplitMeta(
          icon: Icons.swap_vert_rounded,
          accent: ColorManager.successText,
          level: 'Intermediate',
          durationLabel: '~50 min',
          rhythm: const ['Upper', 'Lower', 'Rest', 'Upper', 'Lower'],
          bestFor: 'Best strength + balance',
        );
      case Routes.fullBodySplit:
      default:
        return SplitMeta(
          icon: Icons.bolt_rounded,
          accent: ColorManager.infoText,
          level: 'Beginner',
          durationLabel: '~40 min',
          rhythm: const ['Full', 'Rest', 'Full', 'Rest', 'Full'],
          bestFor: 'Busy weeks & beginners',
        );
    }
  }

  /// Picks the best split for the user's goal/experience level.
  static WorkoutSplit? recommendSplit(
    List<WorkoutSplit> splits, {
    String? goal,
    String? level,
  }) {
    if (splits.isEmpty) return null;
    final l = (level ?? '').toLowerCase();
    final g = (goal ?? '').toUpperCase();

    String targetRoute;
    if (l.contains('begin')) {
      targetRoute = Routes.fullBodySplit;
    } else if (g == 'GAIN' && l.contains('adv')) {
      targetRoute = Routes.pushPullLegsSplit;
    } else {
      targetRoute = Routes.upperLowerSplit;
    }

    for (final s in splits) {
      if (s.route == targetRoute) return s;
    }
    return splits.first;
  }

  @override
  State<WorkoutSplitListPage> createState() => _WorkoutSplitListPageState();
}

class _WorkoutSplitListPageState extends State<WorkoutSplitListPage> {
  static const List<String> _filters = ['All', '3 days', '4 days', '5+ days'];
  String _selectedFilter = 'All';

  void _openSplit(BuildContext context, WorkoutSplit split) {
    Haptics.light();
    context.push(split.route);
  }

  bool _matchesFilter(WorkoutSplit split) {
    switch (_selectedFilter) {
      case '3 days':
        return split.recommendedDays == 3;
      case '4 days':
        return split.recommendedDays == 4;
      case '5+ days':
        return split.recommendedDays >= 5;
      case 'All':
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    HomeProvider? home;
    try {
      home = Provider.of<HomeProvider?>(context);
    } on ProviderNotFoundException {
      home = null;
    }

    final goal = home?.userData['goal']?.toString();
    final level = home?.userData['experience']?.toString() ??
        home?.userData['level']?.toString();
    final recommended = WorkoutSplitListPage.recommendSplit(
      widget.workoutSplits,
      goal: goal,
      level: level,
    );
    final filtered = widget.workoutSplits.where(_matchesFilter).toList();

    return Scaffold(
      appBar: AppBar(
        iconTheme: IconThemeData(color: ColorManager.textPrimary),
        title: Text(
          'Workout splits',
          style: TextStyle(
            color: ColorManager.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
        children: [
          Text(
            'Pick a weekly schedule that fits your routine.',
            style: TextStyle(
              color: ColorManager.textSecondary,
              fontSize: 13.5.sp,
            ),
          ),
          if (recommended != null) ...[
            SizedBox(height: 14.h),
            _RecommendedSplitCard(
              split: recommended,
              meta: WorkoutSplitListPage.metaFor(recommended),
              onTap: () => _openSplit(context, recommended),
            ),
          ],
          SizedBox(height: 14.h),
          Text(
            'Days per week',
            style: TextStyle(
              color: ColorManager.textPrimary,
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 8.h),
          SizedBox(
            height: 36.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, __) => SizedBox(width: 8.w),
              itemBuilder: (context, i) {
                final filter = _filters[i];
                final selected = filter == _selectedFilter;
                return ChoiceChip(
                  key: Key('split_filter_$filter'),
                  label: Text(filter),
                  selected: selected,
                  onSelected: (_) {
                    Haptics.light();
                    setState(() => _selectedFilter = filter);
                  },
                  showCheckmark: false,
                  selectedColor: ColorManager.primary,
                  backgroundColor: ColorManager.surface,
                  side: BorderSide(
                    color: selected
                        ? ColorManager.primary
                        : ColorManager.divider,
                  ),
                  labelStyle: TextStyle(
                    color: selected
                        ? ColorManager.onMint
                        : ColorManager.textSecondary,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 14.h),
          for (final split in filtered)
            _SplitCard(
              split: split,
              meta: WorkoutSplitListPage.metaFor(split),
              onTap: () => _openSplit(context, split),
            ),
        ],
      ),
    );
  }
}

class _RecommendedSplitCard extends StatelessWidget {
  const _RecommendedSplitCard({
    required this.split,
    required this.meta,
    required this.onTap,
  });

  final WorkoutSplit split;
  final SplitMeta meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('split_recommended_card'),
      color: meta.accent.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppRadius.card.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card.r),
            border: Border.all(color: meta.accent.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: meta.accent.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(meta.icon, color: meta.accent, size: 22.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Best for you',
                      style: TextStyle(
                        color: meta.accent,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      split.name,
                      style: TextStyle(
                        color: ColorManager.textPrimary,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${split.recommendedDays} days/wk · ${meta.bestFor}',
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: meta.accent,
                size: 22.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplitCard extends StatelessWidget {
  const _SplitCard({
    required this.split,
    required this.meta,
    required this.onTap,
  });

  final WorkoutSplit split;
  final SplitMeta meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card.r),
          child: Padding(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.all(10.w),
                      decoration: BoxDecoration(
                        color: meta.accent.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(meta.icon, color: meta.accent, size: 22.sp),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            split.name,
                            style: TextStyle(
                              color: ColorManager.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 16.sp,
                            ),
                          ),
                          SizedBox(height: 3.h),
                          Text(
                            split.description,
                            style: TextStyle(
                              color: ColorManager.textSecondary,
                              fontSize: 12.5.sp,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${split.recommendedDays}',
                          style: TextStyle(
                            color: meta.accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 18.sp,
                          ),
                        ),
                        Text(
                          'days/wk',
                          style: TextStyle(
                            color: ColorManager.textTertiary,
                            fontSize: 11.sp,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                // Metadata pills
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    _pill(meta.level, meta.accent),
                    _pill(meta.durationLabel, ColorManager.textSecondary),
                  ],
                ),
                SizedBox(height: 10.h),
                // Mini weekly rhythm strip
                Wrap(
                  spacing: 5.w,
                  runSpacing: 5.h,
                  children: meta.rhythm.map((day) {
                    final isRest = day == 'Rest';
                    return Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: isRest
                            ? ColorManager.background
                            : meta.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6.r),
                        border: Border.all(
                          color: isRest
                              ? ColorManager.divider
                              : meta.accent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        day,
                        style: TextStyle(
                          color: isRest
                              ? ColorManager.textTertiary
                              : meta.accent,
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: ColorManager.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11.sp,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
