import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// All possible achievements in the app
class AchievementDef {
  final String id;
  final String emoji;
  final String title;
  final String desc;
  final Color color;

  const AchievementDef({
    required this.id,
    required this.emoji,
    required this.title,
    required this.desc,
    required this.color,
  });
}

/// All possible achievements in the app (public for use in other widgets)
const List<AchievementDef> allAchievements = [
  AchievementDef(
    id: 'First Workout',
    emoji: '🔥',
    title: 'First flame',
    desc: 'Log your first workout',
    color: Color(0xFFFF6B35),
  ),
  AchievementDef(
    id: 'Hat Trick',
    emoji: '🎯',
    title: 'Hat Trick',
    desc: 'Log 3 workouts',
    color: Color(0xFF26C6DA),
  ),
  AchievementDef(
    id: '3 Day Streak',
    emoji: '☀️',
    title: 'Warming up',
    desc: '3 active days in a row',
    color: Color(0xFFFFB300),
  ),
  AchievementDef(
    id: 'Strong Start',
    emoji: '💪',
    title: 'Strong Start',
    desc: 'Log 10 workouts total',
    color: ColorManager.success,
  ),
  AchievementDef(
    id: '7 Day Streak',
    emoji: '⚡',
    title: '7-day warrior',
    desc: '7 consecutive active days',
    color: Color(0xFFFFD700),
  ),
  AchievementDef(
    id: '14 Day Streak',
    emoji: '🥊',
    title: 'Fortnight fighter',
    desc: '14-day streak',
    color: Color(0xFFF97316),
  ),
  AchievementDef(
    id: '21 Day Streak',
    emoji: '🧱',
    title: 'Habit builder',
    desc: '21-day streak',
    color: Color(0xFF8D6E63),
  ),
  AchievementDef(
    id: '25 Workouts',
    emoji: '🥉',
    title: '25 Club',
    desc: 'Log 25 workouts',
    color: Color(0xFFCD7F32),
  ),
  AchievementDef(
    id: 'Half Century',
    emoji: '🥈',
    title: 'Half Century',
    desc: 'Log 50 workouts',
    color: Color(0xFFB0BEC5),
  ),
  AchievementDef(
    id: 'Monthly Warrior',
    emoji: '🏆',
    title: 'Monthly Warrior',
    desc: '30-day streak',
    color: Color(0xFF60A5FA),
  ),
  AchievementDef(
    id: '60 Day Streak',
    emoji: '🚀',
    title: 'Unstoppable',
    desc: '60-day streak',
    color: Color(0xFF60A5FA),
  ),
  AchievementDef(
    id: 'Centurion',
    emoji: '👑',
    title: 'Centurion',
    desc: '100 workouts logged',
    color: Color(0xFF60A5FA),
  ),
  AchievementDef(
    id: '100 Day Streak',
    emoji: '🌟',
    title: 'Legend',
    desc: '100-day streak',
    color: Color(0xFFFFC107),
  ),
  AchievementDef(
    id: 'Double Century',
    emoji: '🥇',
    title: 'Double Century',
    desc: 'Log 200 workouts',
    color: Color(0xFFFFD54F),
  ),
  AchievementDef(
    id: 'Iron Year',
    emoji: '🦾',
    title: 'Iron Year',
    desc: 'Log 365 workouts',
    color: Color(0xFF60A5FA),
  ),
];

/// Shows a full-screen celebration dialog when a new achievement is unlocked.
void showAchievementUnlockDialog(
    BuildContext context, AchievementDef achievement) {
  Haptics.heavy();
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (context) => Dialog(
      // Solid card underneath so the tinted gradient reads the same in
      // light and dark mode.
      backgroundColor: ColorManager.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      child: Container(
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // Flat tint: no gradients.
            colors: [
              achievement.color.withValues(alpha: 0.12),
              achievement.color.withValues(alpha: 0.12),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
              color: achievement.color.withValues(alpha: 0.5), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: achievement.color.withValues(alpha: 0.3),
              blurRadius: 24,
              spreadRadius: 2,
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              achievement.emoji,
              style: TextStyle(fontSize: 64.sp),
              textAlign: TextAlign.center,
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(begin: 0.9, end: 1.1, duration: 800.ms),
            SizedBox(height: 16.h),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.emoji_events_rounded,
                  color: achievement.color,
                  size: 16.sp,
                ),
                SizedBox(width: 6.w),
                Text(
                  'Achievement unlocked!',
                  style: TextStyle(
                    color: ColorManager.textSecondary,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              achievement.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ColorManager.textPrimary,
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              achievement.desc,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ColorManager.textSecondary,
                fontSize: 14.sp,
              ),
            ),
            SizedBox(height: 24.h),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: achievement.color,
                foregroundColor: Colors.white,
                padding:
                    EdgeInsets.symmetric(horizontal: 32.w, vertical: 12.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button.r)),
              ),
              child: Text(
                'Awesome!',
                style:
                    TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      )
          .animate()
          .scale(
            begin: const Offset(0.7, 0.7),
            end: const Offset(1.0, 1.0),
            duration: 400.ms,
            curve: Curves.elasticOut,
          )
          .fadeIn(duration: 250.ms),
    ),
  );
}
