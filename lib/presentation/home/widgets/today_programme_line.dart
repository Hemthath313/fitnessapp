import 'package:fitness_app/presentation/main/pages/main_page.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/presentation/widgets/icon_badge.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

/// One card on Today that leads to programmes and challenges (they live
/// in Train). Hidden while a programme runs: the hero already shows
/// the programme's day. Also hidden until the programme has loaded at app
/// start, so it never appears and then vanishes.
class TodayProgrammeLine extends StatelessWidget {
  const TodayProgrammeLine({super.key});

  @override
  Widget build(BuildContext context) {
    TransformationProvider? tp;
    try {
      tp = Provider.of<TransformationProvider?>(context);
    } on ProviderNotFoundException {
      tp = null;
    }
    if (tp != null && (!tp.isReady || tp.hasActiveTransformation)) {
      return const SizedBox.shrink();
    }

    final radius = BorderRadius.circular(AppRadius.card.r);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Material(
        color: ColorManager.surface,
        borderRadius: radius,
        child: InkWell(
          key: const Key('today_programmes_line'),
          borderRadius: radius,
          onTap: () => MainPage.tabRequest.value = MainPage.trainTab,
          child: Padding(
            padding: EdgeInsets.all(12.w),
            child: Row(
              children: [
                const IconBadge(
                    icon: Icons.emoji_events_rounded, size: 40, square: true),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Programmes and challenges',
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Guided 30 to 90 day plans for your goal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ColorManager.textTertiary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    color: ColorManager.textTertiary, size: 22.sp),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
