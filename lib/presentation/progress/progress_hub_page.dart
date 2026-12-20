import 'package:fitness_app/presentation/custom_workouts/day_workout_session_page.dart';
import 'package:fitness_app/presentation/progress/progress_page.dart';
import 'package:fitness_app/presentation/workout_logs/strength_analytics_page.dart';
import 'package:fitness_app/presentation/workout_logs/workout_log_history_page.dart';
import 'package:fitness_app/utils/managers/app_font.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Progress tab: one place for "what I did" and "how I'm changing".
///
/// A three-way switch picks the section:
///  * Activity – streak, this month's numbers, calendar and workout history.
///  * Body – weight and body measurements.
///  * Strength – personal bests, estimated max and insights.
class ProgressHubPage extends StatefulWidget {
  const ProgressHubPage({super.key, this.initialSection = activity});

  static const int activity = 0;
  static const int body = 1;
  static const int strength = 2;

  final int initialSection;

  /// Lets other widgets open a section (e.g. the streak chip opens Activity).
  static final ValueNotifier<int?> sectionRequest = ValueNotifier<int?>(null);

  @override
  State<ProgressHubPage> createState() => _ProgressHubPageState();
}

class _ProgressHubPageState extends State<ProgressHubPage> {
  late int _section = widget.initialSection;

  static const List<String> _labels = ['Activity', 'Body', 'Strength'];

  @override
  void initState() {
    super.initState();
    ProgressHubPage.sectionRequest.addListener(_onSectionRequest);
    _onSectionRequest();
  }

  @override
  void dispose() {
    ProgressHubPage.sectionRequest.removeListener(_onSectionRequest);
    super.dispose();
  }

  void _onSectionRequest() {
    final requested = ProgressHubPage.sectionRequest.value;
    if (requested == null) return;
    ProgressHubPage.sectionRequest.value = null;
    if (mounted && requested >= 0 && requested < _labels.length) {
      setState(() => _section = requested);
    }
  }

  Widget _buildSection() {
    switch (_section) {
      case ProgressHubPage.body:
        return const ProgressPage(key: Key('progress_body_section'), bodyOnly: true);
      case ProgressHubPage.strength:
        // One scrolling page; muscle balance sits at its end.
        return const StrengthAnalyticsPage(
          key: Key('progress_strength_section'),
          embedded: true,
        );
      case ProgressHubPage.activity:
      default:
        return WorkoutLogHistoryPage(
          key: const Key('progress_activity_section'),
          embedded: true,
          onStartWorkout: () => DayWorkoutSessionPage.startQuickWorkout(context),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 0),
              child: Text(
                'PROGRESS',
                style: TextStyle(
                  fontFamily: AppFonts.displayFamily,
                  color: ColorManager.textPrimary,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 4.h),
              child: _SectionSwitch(
                labels: _labels,
                selected: _section,
                onChanged: (i) => setState(() => _section = i),
              ),
            ),
            Expanded(child: _buildSection()),
          ],
        ),
      ),
    );
  }
}

/// Flat three-way switch: the selected section is filled with the action
/// colour, the others are plain text on one tonal track.
class _SectionSwitch extends StatelessWidget {
  const _SectionSwitch({
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.button.r),
      ),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selected,
                child: InkWell(
                  key: Key('progress_section_${labels[i].toLowerCase()}'),
                  onTap: () => onChanged(i),
                  borderRadius: BorderRadius.circular(AppRadius.small.r),
                  child: Container(
                    height: 36.h,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected ? ColorManager.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.small.r),
                    ),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        color: i == selected
                            ? ColorManager.onMint
                            : ColorManager.textSecondary,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
