import 'package:fitness_app/data/plan_templates.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

/// One workout split, day by day, with the real exercises the plan builder
/// will create (from [PlanTemplates]). A Gym / Home switch shows the home
/// swaps. "Use this split" opens the plan builder with the same day count.
class SplitOverviewPage extends StatefulWidget {
  const SplitOverviewPage({
    super.key,
    required this.title,
    required this.days,
    required this.intro,
  });

  final String title;
  final int days;
  final String intro;

  @override
  State<SplitOverviewPage> createState() => _SplitOverviewPageState();
}

class _SplitOverviewPageState extends State<SplitOverviewPage> {
  bool _home = false;

  static String _roleLabel(SlotRole role) => switch (role) {
        SlotRole.main => 'Main lift',
        SlotRole.secondary => 'Big lift',
        SlotRole.accessory => 'Extra',
        SlotRole.core => 'Core',
      };

  @override
  Widget build(BuildContext context) {
    final templates = PlanTemplates.forDays(widget.days);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: ColorManager.textPrimary),
        title: Text(
          widget.title,
          style: TextStyle(
            color: ColorManager.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 24.h),
        children: [
          Text(
            widget.intro,
            style: TextStyle(
              color: ColorManager.textSecondary,
              fontSize: 13.sp,
              height: 1.4,
            ),
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              for (final home in [false, true]) ...[
                ChoiceChip(
                  key: Key(home ? 'split_home_toggle' : 'split_gym_toggle'),
                  label: Text(home ? 'Home' : 'Gym'),
                  selected: _home == home,
                  onSelected: (_) => setState(() => _home = home),
                  selectedColor: ColorManager.primarySoft,
                  backgroundColor: ColorManager.surface,
                  side: BorderSide(
                    color: _home == home
                        ? ColorManager.primary
                        : ColorManager.divider,
                  ),
                  labelStyle: TextStyle(
                    color: _home == home
                        ? ColorManager.primaryText
                        : ColorManager.textSecondary,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                  showCheckmark: false,
                ),
                SizedBox(width: 8.w),
              ],
            ],
          ),
          SizedBox(height: 14.h),
          for (var i = 0; i < templates.length; i++) ...[
            _DayCard(
              index: i,
              template: templates[i],
              home: _home,
              roleLabel: _roleLabel,
            ),
            SizedBox(height: 10.h),
          ],
          SizedBox(height: 4.h),
          Text(
            'Rest on the other days. Sets and reps change with your goal when '
            'you build the plan.',
            style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h),
        child: SizedBox(
          height: 48.h,
          child: ElevatedButton(
            key: const Key('use_this_split_button'),
            onPressed: () =>
                context.push('${Routes.workoutGeneratorRoute}?days=${widget.days}'),
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorManager.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.button.r),
              ),
            ),
            child: Text(
              'Use this split',
              style: TextStyle(
                color: ColorManager.onMint,
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.index,
    required this.template,
    required this.home,
    required this.roleLabel,
  });

  final int index;
  final PlanDayTemplate template;
  final bool home;
  final String Function(SlotRole) roleLabel;

  @override
  Widget build(BuildContext context) {
    final seen = <String>{};
    final slots = template.slots
        .where((s) => seen.add(s.nameFor(home: home)))
        .toList();
    return Container(
      key: Key('split_day_$index'),
      padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 6.h),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Day ${index + 1}',
                style: TextStyle(
                  color: ColorManager.primaryText,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  template.title,
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${slots.length} exercises',
                style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          for (final slot in slots)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 5.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      slot.nameFor(home: home),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 13.sp,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    roleLabel(slot.role),
                    style: TextStyle(
                      color: slot.role == SlotRole.main
                          ? ColorManager.primaryText
                          : ColorManager.textTertiary,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
