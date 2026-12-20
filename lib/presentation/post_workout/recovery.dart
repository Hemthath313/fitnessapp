import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitness_app/data/pain_relief_data.dart';
import 'package:fitness_app/presentation/interstitial_ads/exercise_browse_ads.dart';
import 'package:fitness_app/presentation/post_workout/recovery_session_page.dart';
import 'package:fitness_app/services/repeat_workout.dart';
import 'package:fitness_app/services/workout_log_service.dart';
import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/workout_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PostWorkoutRecoveryPage extends StatefulWidget {
  const PostWorkoutRecoveryPage({super.key, this.initialLastWorkoutName});

  /// Optional override for tests so smart recommendation can be verified
  /// without Firebase.
  final String? initialLastWorkoutName;

  @override
  State<PostWorkoutRecoveryPage> createState() =>
      _PostWorkoutRecoveryPageState();
}

class _PostWorkoutRecoveryPageState extends State<PostWorkoutRecoveryPage> {
  String _selectedFilter = 'All';
  String? _lastWorkoutName;

  @override
  void initState() {
    super.initState();
    _lastWorkoutName = widget.initialLastWorkoutName;
    if (_lastWorkoutName == null) {
      _loadLastWorkoutName();
    }
  }

  Future<void> _loadLastWorkoutName() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final sessions = await WorkoutLogService().getSessionsFuture(limit: 5);
      final latest = RepeatWorkout.latest(sessions);
      if (latest == null || !mounted) return;
      final names = latest.exercises.map((e) => e.exerciseName).toList();
      final label = workoutFocusLabel(names, latest.dayName);
      if (label.trim().isNotEmpty) {
        setState(() => _lastWorkoutName = label);
      }
    } catch (_) {
      // Safe offline / test fallback: simply skip the recommendation card.
    }
  }

  void _openRoutine(Map<String, dynamic> zone, {int initialIndex = 0}) {
    Haptics.light();
    noteExerciseViewed(context);
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => RecoverySessionPage(
          zone: zone,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recommended = PainReliefData.recommendedZoneForWorkout(_lastWorkoutName);
    final filteredZones = PainReliefData.painZones.where((zone) {
      if (_selectedFilter == 'All') return true;
      final cats = (zone['categories'] as List<dynamic>? ?? const [])
          .map((e) => e.toString());
      return cats.contains(_selectedFilter);
    }).toList();

    return ExerciseBrowseExit(
      child: Scaffold(
        bottomNavigationBar: const ExerciseBrowseBanner(),
        appBar: AppBar(
          iconTheme: IconThemeData(color: ColorManager.textPrimary),
          title: Text(
            'Pain relief & mobility',
            style: TextStyle(
              color: ColorManager.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 4.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Where does it hurt?',
                      style: TextStyle(
                        color: ColorManager.textPrimary,
                        fontSize: 22.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Follow a guided timer with step-by-step form cues.',
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 13.sp,
                      ),
                    ),
                    if (recommended != null) ...[
                      SizedBox(height: 14.h),
                      _RecommendedCard(
                        zone: recommended,
                        workoutName: _lastWorkoutName!,
                        onStart: () => _openRoutine(recommended),
                      ),
                    ],
                    SizedBox(height: 14.h),
                    SizedBox(
                      height: 36.h,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: PainReliefData.filters.length,
                        separatorBuilder: (_, __) => SizedBox(width: 8.w),
                        itemBuilder: (context, i) {
                          final filter = PainReliefData.filters[i];
                          final selected = filter == _selectedFilter;
                          return ChoiceChip(
                            key: Key('pain_filter_$filter'),
                            label: Text(filter),
                            selected: selected,
                            onSelected: (_) {
                              Haptics.light();
                              setState(() => _selectedFilter = filter);
                            },
                            labelStyle: TextStyle(
                              color: selected
                                  ? ColorManager.onMint
                                  : ColorManager.textSecondary,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                            ),
                            selectedColor: ColorManager.primary,
                            backgroundColor: ColorManager.surface,
                            side: BorderSide(
                              color: selected
                                  ? ColorManager.primary
                                  : ColorManager.divider,
                            ),
                            showCheckmark: false,
                          );
                        },
                      ),
                    ),
                    SizedBox(height: 14.h),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final zone = filteredZones[index];
                    return _PainZoneCard(
                      zone: zone,
                      onStartRoutine: () => _openRoutine(zone),
                      onStartAt: (i) => _openRoutine(zone, initialIndex: i),
                    );
                  },
                  childCount: filteredZones.length,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                child: Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: ColorManager.surface,
                    borderRadius: BorderRadius.circular(AppRadius.tile.r),
                    border: Border.all(color: ColorManager.divider),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.health_and_safety_outlined,
                        size: 18.sp,
                        color: ColorManager.textTertiary,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          'Gentle soreness is normal. If you feel sharp, shooting, or worsening joint pain, stop and consult a doctor or physiotherapist.',
                          style: TextStyle(
                            color: ColorManager.textTertiary,
                            fontSize: 12.sp,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecommendedCard extends StatelessWidget {
  const _RecommendedCard({
    required this.zone,
    required this.workoutName,
    required this.onStart,
  });

  final Map<String, dynamic> zone;
  final String workoutName;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final accent = zone['color'] as Color;
    final routines = zone['routines'] as List<dynamic>;

    return Container(
      key: const Key('pain_recommended_card'),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(zone['icon'] as IconData, color: accent, size: 22.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recommended after $workoutName',
                  style: TextStyle(
                    color: accent,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  zone['title'] as String,
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${routines.length} stretches · ${PainReliefData.formatTotalMinutes(zone)}',
                  style: TextStyle(
                    color: ColorManager.textSecondary,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onStart,
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorManager.primary,
              foregroundColor: ColorManager.onMint,
              elevation: 0,
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.button.r),
              ),
            ),
            child: Text(
              'Start',
              style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _PainZoneCard extends StatelessWidget {
  const _PainZoneCard({
    required this.zone,
    required this.onStartRoutine,
    required this.onStartAt,
  });

  final Map<String, dynamic> zone;
  final VoidCallback onStartRoutine;
  final ValueChanged<int> onStartAt;

  @override
  Widget build(BuildContext context) {
    final title = zone['title'] as String;
    final subtitle = zone['subtitle'] as String;
    final icon = zone['icon'] as IconData;
    final color = zone['color'] as Color;
    final routines = zone['routines'] as List<dynamic>;
    final totalLabel = PainReliefData.formatTotalMinutes(zone);

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        boxShadow: ColorManager.cardShadow,
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 4.h),
            onExpansionChanged: (expanded) {
              if (expanded) noteExerciseViewed(context);
            },
            leading: Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22.sp),
            ),
            title: Text(
              title,
              style: TextStyle(
                color: ColorManager.textPrimary,
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subtitle,
                  style: TextStyle(
                    color: ColorManager.textSecondary,
                    fontSize: 12.5.sp,
                  ),
                ),
                SizedBox(height: 6.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '${routines.length} stretches · $totalLabel',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    TextButton.icon(
                      key: Key('start_routine_${zone['id']}'),
                      onPressed: onStartRoutine,
                      style: TextButton.styleFrom(
                        backgroundColor: color.withValues(alpha: 0.14),
                        foregroundColor: color,
                        padding: EdgeInsets.symmetric(
                            horizontal: 10.w, vertical: 4.h),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: Icon(Icons.play_arrow_rounded, size: 16.sp),
                      label: Text(
                        'Start',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            children: [
              Divider(height: 1, color: ColorManager.divider),
              for (var i = 0; i < routines.length; i++)
                _StretchRow(
                  item: routines[i] as Map<String, dynamic>,
                  color: color,
                  onTap: () => onStartAt(i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StretchRow extends StatelessWidget {
  const _StretchRow({
    required this.item,
    required this.color,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = (item['name'] ?? '').toString();
    final duration = (item['duration'] as num?)?.toInt() ?? 45;
    final howTo = (item['howTo'] ?? '').toString();
    final sideNote = (item['sideNote'] ?? '').toString();

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.play_circle_outline_rounded, color: color, size: 22.sp),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            color: ColorManager.textPrimary,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${duration}s',
                        style: TextStyle(
                          color: ColorManager.textTertiary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (sideNote.isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(
                      sideNote,
                      style: TextStyle(
                        color: color,
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (howTo.isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(
                      howTo,
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 12.sp,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
