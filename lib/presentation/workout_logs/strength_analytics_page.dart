import 'package:fitness_app/presentation/widgets/gym_glossary.dart';
import 'package:fitness_app/utils/units.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/model/personal_record_model.dart';
import 'package:fitness_app/model/workout_log.dart';
import 'package:fitness_app/model/workout_session_model.dart';
import 'package:fitness_app/services/strength_service.dart';
import 'package:fitness_app/services/workout_log_service.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class StrengthAnalyticsPage extends StatefulWidget {
  const StrengthAnalyticsPage({super.key});

  @override
  State<StrengthAnalyticsPage> createState() => _StrengthAnalyticsPageState();
}

class _StrengthAnalyticsPageState extends State<StrengthAnalyticsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final WorkoutLogService _logService = WorkoutLogService();
  final StrengthService _strengthService = StrengthService();

  // PR Vault state
  bool _showEstimated1RM = false;
  String _selectedCategory = 'All';
  final List<String> _categories = ['All', 'Chest', 'Back', 'Legs', 'Shoulders', 'Arms'];

  // Progress Tab state
  String? _selectedExerciseName;
  bool _chartMetricIs1RM = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _matchesCategory(String exerciseName, String category) {
    if (category == 'All') return true;
    final lower = exerciseName.toLowerCase();
    switch (category) {
      case 'Chest':
        return lower.contains('bench') || lower.contains('chest') || lower.contains('pushup') || lower.contains('fly');
      case 'Back':
        return lower.contains('row') || lower.contains('pull') || lower.contains('lat') || lower.contains('deadlift');
      case 'Legs':
        return lower.contains('squat') || lower.contains('leg') || lower.contains('lunge') || lower.contains('calf');
      case 'Shoulders':
        return lower.contains('press') || lower.contains('shoulder') || lower.contains('raise') || lower.contains('arnold');
      case 'Arms':
        return lower.contains('curl') || lower.contains('tricep') || lower.contains('dip') || lower.contains('bicep');
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.background,
      appBar: AppBar(
        backgroundColor: ColorManager.background,
        elevation: 0,
        iconTheme: IconThemeData(color: ColorManager.textPrimary),
        title: Text(
          'Strength Analytics',
          style: TextStyle(
            color: ColorManager.textPrimary,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            key: const Key('strength_glossary_button'),
            tooltip: 'What do these words mean?',
            icon: Icon(Icons.help_outline_rounded, color: ColorManager.textPrimary),
            onPressed: () => showGymGlossary(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: ColorManager.primary,
          labelColor: ColorManager.primary,
          unselectedLabelColor: ColorManager.textTertiary,
          labelStyle: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Personal Bests'),
            Tab(text: 'Progress'),
            Tab(text: 'Insights'),
          ],
        ),
      ),
      body: StreamBuilder<List<WorkoutSession>>(
        stream: _logService.getSessions(),
        builder: (context, sessionSnapshot) {
          return StreamBuilder<List<WorkoutLog>>(
            stream: _logService.getLogs(),
            builder: (context, logSnapshot) {
              final sessions = sessionSnapshot.data ?? [];
              final logs = logSnapshot.data ?? [];
              final isLoading = sessionSnapshot.connectionState == ConnectionState.waiting &&
                  logSnapshot.connectionState == ConnectionState.waiting;

              if (isLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (sessions.isEmpty && logs.isEmpty) {
                return _buildEmptyState();
              }

              final allPRsMap = _strengthService.getAllTimePRs(
                sessions: sessions,
                legacyLogs: logs,
              );
              final prList = allPRsMap.values.toList();
              final insights = _strengthService.generateInsights(
                sessions: sessions,
                legacyLogs: logs,
              );

              return TabBarView(
                controller: _tabController,
                children: [
                  _buildPRVaultTab(prList),
                  _buildProgressTab(sessions, logs, prList),
                  _buildInsightsTab(insights),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 1. PR Vault Tab
  // ─────────────────────────────────────────────────────────────
  Widget _buildPRVaultTab(List<PersonalRecord> prs) {
    if (prs.isEmpty) return _buildEmptyState();

    final filteredPRs = prs
        .where((pr) => _matchesCategory(pr.exerciseName, _selectedCategory))
        .toList();

    // Sort based on current view metric
    filteredPRs.sort((a, b) {
      if (_showEstimated1RM) {
        return b.estimated1RM.compareTo(a.estimated1RM);
      }
      return b.weight.compareTo(a.weight);
    });

    return ListView(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      children: [
        // Metric Toggle: Heaviest Weight vs Estimated 1RM
        Container(
          padding: EdgeInsets.all(4.w),
          decoration: BoxDecoration(
            color: ColorManager.surface,
            boxShadow: ColorManager.cardShadow,
            borderRadius: BorderRadius.circular(AppRadius.small.r),
            border: Border.all(color: ColorManager.divider),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _showEstimated1RM = false),
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                    decoration: BoxDecoration(
                      color: !_showEstimated1RM ? ColorManager.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(9.r),
                    ),
                    child: Center(
                      child: Text(
                        'Heaviest Weight',
                        style: TextStyle(
                          color: !_showEstimated1RM ? ColorManager.onMint : ColorManager.textSecondary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _showEstimated1RM = true),
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                    decoration: BoxDecoration(
                      color: _showEstimated1RM ? ColorManager.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(9.r),
                    ),
                    child: Center(
                      child: Text(
                        'Estimated max',
                        style: TextStyle(
                          color: _showEstimated1RM ? ColorManager.onMint : ColorManager.textSecondary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),

        // Category Filter Chips
        SizedBox(
          height: 36.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, __) => SizedBox(width: 8.w),
            itemBuilder: (context, i) {
              final cat = _categories[i];
              final isSelected = _selectedCategory == cat;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = cat),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: isSelected ? ColorManager.surfaceLight : ColorManager.surface,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(
                      color: isSelected ? ColorManager.primary : ColorManager.divider,
                    ),
                  ),
                  child: Text(
                    cat,
                    style: TextStyle(
                      color: isSelected ? ColorManager.primaryText : ColorManager.textSecondary,
                      fontSize: 12.sp,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(height: 16.h),

        // Subtitle note
        Text(
          _showEstimated1RM
              ? 'Calculated via Epley formula (reps 1-12) for completed working sets.'
              : 'Absolute heaviest load lifted for at least 1 clean repetition.',
          style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
        ),
        SizedBox(height: 12.h),

        // PR List Cards
        if (filteredPRs.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 40.h),
            child: Center(
              child: Text(
                'No PRs found in $_selectedCategory',
                style: TextStyle(color: ColorManager.textTertiary, fontSize: 14.sp),
              ),
            ),
          )
        else
          ...filteredPRs.asMap().entries.map((entry) => _buildPRCard(entry.key, entry.value)),
      ],
    );
  }

  Widget _buildPRCard(int rank, PersonalRecord pr) {
    final medalColors = [
      ColorManager.premium,
      ColorManager.textSecondary,
      ColorManager.calorieText,
    ];
    final medalColor = rank < 3 ? medalColors[rank] : ColorManager.textTertiary;

    final displayVal = _showEstimated1RM ? pr.estimated1RM : pr.weight;
    final metricLabel = _showEstimated1RM ? 'Est. max' : '${pr.reps} rep${pr.reps > 1 ? 's' : ''}';

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        boxShadow: ColorManager.cardShadow,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(color: rank < 3 ? ColorManager.premium.withValues(alpha: 0.4) : ColorManager.divider),
      ),
      child: InkWell(
        onTap: () => context.push(
          '${Routes.exerciseTracker}?exerciseName=${Uri.encodeComponent(pr.exerciseName)}',
        ),
        child: Row(
          children: [
            Container(
              width: 32.w,
              height: 32.w,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: medalColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: rank < 3
                  ? Icon(
                      rank == 0 ? Icons.emoji_events_rounded : Icons.military_tech_rounded,
                      color: medalColor,
                      size: 18.sp,
                    )
                  : Text(
                      '${rank + 1}',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                        color: ColorManager.textSecondary,
                      ),
                    ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pr.exerciseName,
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.sp,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    'Achieved: ${DateFormat('MMM d, yyyy').format(pr.achievedAt)}',
                    style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${Units.fmtSmart(displayVal)} ${Units.label}',
                  style: TextStyle(
                    color: rank == 0 ? ColorManager.warningText : ColorManager.primaryText,
                    fontWeight: FontWeight.bold,
                    fontSize: 16.sp,
                  ),
                ),
                Text(
                  metricLabel,
                  style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
                ),
              ],
            ),
            SizedBox(width: 8.w),
            Icon(Icons.chevron_right_rounded, color: ColorManager.textTertiary, size: 18.sp),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 2. Progress Tab
  // ─────────────────────────────────────────────────────────────
  Widget _buildProgressTab(
    List<WorkoutSession> sessions,
    List<WorkoutLog> logs,
    List<PersonalRecord> prs,
  ) {
    if (prs.isEmpty) return _buildEmptyState();

    // Pick first exercise if none selected
    _selectedExerciseName ??= prs.first.exerciseName;

    // Collect historical chronological data points for selected exercise
    final key = ExerciseIdentity.canonicalKey(_selectedExerciseName!);
    final List<_ProgressDataPoint> points = [];

    for (final s in sessions) {
      for (final ex in s.exercises) {
        if (ExerciseIdentity.canonicalKey(ex.exerciseName) == key) {
          final validSets = ex.sets.where((st) => st.isCompleted && st.type != SetType.warmup && st.weight > 0);
          if (validSets.isNotEmpty) {
            double maxWeight = 0;
            double max1RM = 0;
            for (final st in validSets) {
              if (st.weight > maxWeight) maxWeight = st.weight;
              final e1rm = StrengthService.calculateEstimated1RM(st);
              if (e1rm > max1RM) max1RM = e1rm;
            }
            points.add(_ProgressDataPoint(
              date: s.completedAt ?? s.startedAt,
              weight: maxWeight,
              estimated1RM: max1RM,
            ));
          }
        }
      }
    }

    // Merge legacy logs if session points are sparse
    if (points.length < 2) {
      for (final l in logs) {
        if (ExerciseIdentity.canonicalKey(l.exerciseName) == key) {
          final validSets = l.sets.where((st) => st.isCompleted && st.type != SetType.warmup && st.weight > 0);
          if (validSets.isNotEmpty) {
            double maxWeight = 0;
            double max1RM = 0;
            for (final st in validSets) {
              if (st.weight > maxWeight) maxWeight = st.weight;
              final e1rm = StrengthService.calculateEstimated1RM(st);
              if (e1rm > max1RM) max1RM = e1rm;
            }
            points.add(_ProgressDataPoint(
              date: l.date,
              weight: maxWeight,
              estimated1RM: max1RM,
            ));
          }
        }
      }
    }

    points.sort((a, b) => a.date.compareTo(b.date));

    return ListView(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      children: [
        // Exercise Selector Scroll Row
        SizedBox(
          height: 38.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: prs.length,
            separatorBuilder: (_, __) => SizedBox(width: 8.w),
            itemBuilder: (context, i) {
              final ex = prs[i];
              final isSelected = ex.exerciseName == _selectedExerciseName;
              return GestureDetector(
                onTap: () => setState(() => _selectedExerciseName = ex.exerciseName),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: isSelected ? ColorManager.primary : ColorManager.surface,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: isSelected ? ColorManager.primary : ColorManager.divider,
                    ),
                  ),
                  child: Text(
                    ex.exerciseName,
                    style: TextStyle(
                      color: isSelected ? ColorManager.onMint : ColorManager.textSecondary,
                      fontSize: 12.sp,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(height: 16.h),

        // Chart Card
        Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: ColorManager.surface,
            boxShadow: ColorManager.cardShadow,
            borderRadius: BorderRadius.circular(AppRadius.tile.r),
            border: Border.all(color: ColorManager.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedExerciseName ?? '',
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        _chartMetricIs1RM ? 'Progress (Estimated max)' : 'Progress (Heaviest set)',
                        style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
                      ),
                    ],
                  ),
                  // Metric Toggle Icon
                  GestureDetector(
                    onTap: () => setState(() => _chartMetricIs1RM = !_chartMetricIs1RM),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: ColorManager.surfaceDark,
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(color: ColorManager.divider),
                      ),
                      child: Text(
                        _chartMetricIs1RM ? 'Switch to heaviest set' : 'Switch to estimated max',
                        style: TextStyle(color: ColorManager.primaryText, fontSize: 12.sp, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h),

              // fl_chart
              if (points.length < 2)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 40.h),
                  child: Center(
                    child: Text(
                      'Log at least 2 sessions to see the progression chart',
                      style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 180.h,
                  child: LineChart(
                    _buildChartData(points),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 20.h),

        // Full Progression Button
        ElevatedButton.icon(
          onPressed: () => context.push(
            '${Routes.exerciseTracker}?exerciseName=${Uri.encodeComponent(_selectedExerciseName ?? '')}',
          ),
          icon: const Icon(Icons.analytics_outlined, size: 18),
          label: Text('Open Full Tracker for ${_selectedExerciseName ?? ""}'),
          style: ElevatedButton.styleFrom(
            backgroundColor: ColorManager.surface,
            foregroundColor: ColorManager.primary,
            side: BorderSide(color: ColorManager.primary.withValues(alpha: 0.4)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button.r)),
            padding: EdgeInsets.symmetric(vertical: 12.h),
          ),
        ),
      ],
    );
  }

  LineChartData _buildChartData(List<_ProgressDataPoint> points) {
    final spots = points.asMap().entries.map((e) {
      final val = _chartMetricIs1RM ? e.value.estimated1RM : e.value.weight;
      return FlSpot(e.key.toDouble(), val);
    }).toList();

    final values = spots.map((s) => s.y).toList();
    final minY = (values.reduce((a, b) => a < b ? a : b) - 5).clamp(0.0, double.infinity);
    final maxY = values.reduce((a, b) => a > b ? a : b) + 5;

    return LineChartData(
      minY: minY,
      maxY: maxY,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) => FlLine(
          color: ColorManager.divider.withValues(alpha: 0.4),
          strokeWidth: 1,
        ),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36.w,
            getTitlesWidget: (v, _) => Text(
              '${Units.intOf(v)}${Units.label}',
              style: TextStyle(color: ColorManager.textTertiary, fontSize: 11.sp),
            ),
          ),
        ),
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: ColorManager.primary,
          barWidth: 2.5,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
              radius: 3.5.r,
              color: ColorManager.primary,
              strokeColor: Colors.white,
              strokeWidth: 1.5,
            ),
          ),
          belowBarData: BarAreaData(
            show: true,
            color: ColorManager.primary.withValues(alpha: 0.08),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 3. Adaptive Insights Tab (deterministic, rule-based)
  // ─────────────────────────────────────────────────────────────
  Widget _buildInsightsTab(List<ExerciseInsight> insights) {
    if (insights.isEmpty) return _buildEmptyState();

    return ListView(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      children: [
        Text(
          'Adaptive Strength Insights',
          style: TextStyle(
            color: ColorManager.white,
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          'Transparent, rule-based feedback analyzing your progressive overload.',
          style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
        ),
        SizedBox(height: 14.h),

        ...insights.map((insight) => _buildInsightCard(insight)),
      ],
    );
  }

  Widget _buildInsightCard(ExerciseInsight insight) {
    Color badgeColor;
    String badgeLabel;
    IconData badgeIcon;

    switch (insight.status) {
      case StrengthStatus.newPR:
        badgeColor = ColorManager.success;
        badgeLabel = 'New PR';
        badgeIcon = Icons.military_tech_rounded;
        break;
      case StrengthStatus.improving:
        badgeColor = ColorManager.info;
        badgeLabel = 'Improving';
        badgeIcon = Icons.trending_up_rounded;
        break;
      case StrengthStatus.stalled:
        badgeColor = ColorManager.warning;
        badgeLabel = 'Stalled';
        badgeIcon = Icons.pause_circle_outline_rounded;
        break;
      case StrengthStatus.stable:
        badgeColor = ColorManager.textTertiary;
        badgeLabel = 'Stable';
        badgeIcon = Icons.check_circle_outline_rounded;
        break;
    }


    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        boxShadow: ColorManager.cardShadow,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(
          color: insight.status == StrengthStatus.stalled
              ? ColorManager.warning.withValues(alpha: 0.4)
              : ColorManager.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                insight.exerciseName,
                style: TextStyle(
                  color: ColorManager.textPrimary,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, color: badgeColor, size: 12.sp),
                    SizedBox(width: 4.w),
                    Text(
                      badgeLabel,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),

          // Message
          Text(
            insight.message,
            style: TextStyle(
              color: ColorManager.textSecondary,
              fontSize: 12.sp,
              height: 1.3,
            ),
          ),
          SizedBox(height: 8.h),

          // Quick Specs: Latest Weight & Est 1RM
          Row(
            children: [
              Text(
                'Top Set: ${Units.fmt(insight.latestWeight, 1)} ${Units.label}',
                style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
              ),
              SizedBox(width: 12.w),
              Text(
                'Estimated max: ${Units.fmt(insight.latestEstimated1RM, 1)} ${Units.label}',
                style: TextStyle(color: ColorManager.primaryText, fontSize: 12.sp, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.fitness_center_outlined, size: 64.sp, color: ColorManager.textTertiary),
            SizedBox(height: 16.h),
            Text(
              'No Strength Data Yet',
              style: TextStyle(color: ColorManager.textPrimary, fontSize: 18.sp, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8.h),
            Text(
              'Complete your workouts to automatically unlock your personal bests and see your progress over time.',
              textAlign: TextAlign.center,
              style: TextStyle(color: ColorManager.textSecondary, fontSize: 13.sp),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressDataPoint {
  final DateTime date;
  final double weight;
  final double estimated1RM;

  _ProgressDataPoint({
    required this.date,
    required this.weight,
    required this.estimated1RM,
  });
}
