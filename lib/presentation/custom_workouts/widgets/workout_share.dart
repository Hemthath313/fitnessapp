import 'dart:ui' as ui;

import 'package:fitness_app/config/app_update_config.dart';
import 'package:fitness_app/model/personal_record_model.dart';
import 'package:fitness_app/model/workout_session_model.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/units.dart';
import 'package:fitness_app/utils/workout_focus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

/// What goes on the shareable workout picture.
class WorkoutShareData {
  const WorkoutShareData({
    required this.title,
    required this.date,
    required this.minutes,
    required this.sets,
    required this.exercises,
    this.volume = 0,
    this.bestLift,
    this.extraBests = 0,
    this.streak = 0,
    this.partial = false,
  });

  /// Built from a saved session, e.g. "Chest day", 45 min, 18 sets.
  factory WorkoutShareData.fromSession(
    WorkoutSession session, {
    int streak = 0,
    List<PersonalRecord> newPRs = const [],
  }) {
    final names = session.exercises.map((e) => e.exerciseName).toList();
    final sets =
        session.exercises.fold<int>(0, (n, e) => n + e.completedSetsCount);
    String? best;
    if (newPRs.isNotEmpty) {
      final pr = newPRs.first;
      best =
          '${pr.exerciseName} ${Units.fmtSmart(pr.weight)} ${Units.label} × ${pr.reps}';
    }
    return WorkoutShareData(
      title: workoutFocusLabel(names, session.dayName),
      date: session.completedAt ?? session.startedAt,
      minutes: (session.durationSeconds / 60).round(),
      sets: sets,
      exercises: session.exercises.length,
      volume: session.totalVolume,
      bestLift: best,
      extraBests: newPRs.isEmpty ? 0 : newPRs.length - 1,
      streak: streak,
      partial: session.isPartial,
    );
  }

  final String title;
  final DateTime date;
  final int minutes;
  final int sets;
  final int exercises;
  final double volume;
  final String? bestLift;
  final int extraBests;
  final int streak;
  final bool partial;

  /// Text sent with the picture. The store link is added on Android only.
  String caption({bool withLink = true}) {
    final parts = <String>[
      'Finished $title in $minutes min 💪',
      if (streak > 1) '$streak-day streak 🔥',
    ];
    final line = parts.join(' · ');
    if (!withLink) return '$line\nTracked with Gym Buddy';
    return '$line\nTracked with Gym Buddy: ${AppUpdateConfig.webPlayStoreUrl}';
  }
}

/// The picture itself: a fixed 360 × 450 card (4:5, good for WhatsApp and
/// Instagram). Always uses the dark brand look so it reads the same in any
/// app theme.
class WorkoutShareCard extends StatelessWidget {
  const WorkoutShareCard({super.key, required this.data});

  static const double width = 360;
  static const double height = 450;

  static const Color _bg = Color(0xFF0E1420);
  static const Color _tile = Color(0xFF1A2232);
  static const Color _blue = Color(0xFF2563EB);
  static const Color _blueText = Color(0xFF93B4F8);
  static const Color _muted = Color(0xFFA3ABBA);
  static const Color _gold = Color(0xFFF5B83D);
  static const Color _orange = Color(0xFFFF8A4C);

  final WorkoutShareData data;

  @override
  Widget build(BuildContext context) {
    final volumeTile = data.volume > 0
        ? _stat('Volume', '${Units.fmt(data.volume, 0)} ${Units.label}')
        : _stat('Exercises', '${data.exercises}');
    return SizedBox(
      width: width,
      height: height,
      child: DefaultTextStyle(
        style: const TextStyle(color: Colors.white, decoration: TextDecoration.none),
        child: Container(
          color: _bg,
          child: Stack(
            children: [
              Positioned(
                right: -70,
                top: -70,
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _blue.withValues(alpha: 0.22),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset('assets/images/applogo.png',
                              width: 28, height: 28, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 8),
                        const Text('Gym Buddy',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Text(DateFormat('d MMM yyyy').format(data.date),
                            style: const TextStyle(fontSize: 12, color: _muted)),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      data.partial ? 'Workout saved' : 'Workout complete',
                      style: const TextStyle(
                          fontSize: 13,
                          color: _blueText,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data.title,
                      key: const Key('share_card_title'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          height: 1.1),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _stat('Time', '${data.minutes} min'),
                        const SizedBox(width: 8),
                        _stat('Sets', '${data.sets}'),
                        const SizedBox(width: 8),
                        volumeTile,
                      ],
                    ),
                    if (data.bestLift != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        key: const Key('share_card_best'),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _gold.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.emoji_events_rounded,
                                color: _gold, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data.extraBests > 0
                                        ? 'New personal best (+${data.extraBests} more)'
                                        : 'New personal best',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: _gold,
                                        fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    data.bestLift!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (data.streak > 0)
                      Row(
                        key: const Key('share_card_streak'),
                        children: [
                          const Icon(Icons.local_fire_department_rounded,
                              color: _orange, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            data.streak == 1
                                ? '1-day streak'
                                : '${data.streak}-day streak',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    const SizedBox(height: 12),
                    Container(height: 1, color: Colors.white.withValues(alpha: 0.1)),
                    const SizedBox(height: 10),
                    const Text('Track your workouts free with Gym Buddy',
                        style: TextStyle(fontSize: 12, color: _muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _stat(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _tile,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: _muted)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet with a preview of the picture and a Share button.
class WorkoutShareSheet {
  WorkoutShareSheet._();

  /// Tests replace the system share sheet with this.
  @visibleForTesting
  static Future<void> Function(Uint8List png, String text)? debugShare;

  static Future<void> open(BuildContext context, WorkoutShareData data) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ColorManager.surface,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.hero.r)),
      ),
      builder: (_) => _WorkoutShareSheetBody(data: data),
    );
  }
}

class _WorkoutShareSheetBody extends StatefulWidget {
  const _WorkoutShareSheetBody({required this.data});
  final WorkoutShareData data;

  @override
  State<_WorkoutShareSheetBody> createState() => _WorkoutShareSheetBodyState();
}

class _WorkoutShareSheetBodyState extends State<_WorkoutShareSheetBody> {
  final GlobalKey _cardKey = GlobalKey();
  bool _busy = false;

  Future<Uint8List> _capture() async {
    final boundary =
        _cardKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  Future<void> _share(BuildContext buttonContext) async {
    if (_busy) return;
    setState(() => _busy = true);
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    try {
      final png = await _capture();
      final text = widget.data.caption(
          withLink: defaultTargetPlatform == TargetPlatform.android);
      final override = WorkoutShareSheet.debugShare;
      if (override != null) {
        await override(png, text);
      } else {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(png, mimeType: 'image/png')],
            fileNameOverrides: const ['gym-buddy-workout.png'],
            text: text,
            sharePositionOrigin: origin,
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Workout share failed: $e');
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text("Couldn't share right now. Try again.")),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxPreviewHeight = MediaQuery.of(context).size.height * 0.55;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 16.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: ColorManager.textTertiary.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 14.h),
            Text(
              'Share your workout',
              style: TextStyle(
                color: ColorManager.textPrimary,
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 14.h),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxPreviewHeight),
              child: AspectRatio(
                aspectRatio: WorkoutShareCard.width / WorkoutShareCard.height,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.tile.r),
                  child: FittedBox(
                    child: RepaintBoundary(
                      key: _cardKey,
                      child: WorkoutShareCard(data: widget.data),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              width: double.infinity,
              child: Builder(
                builder: (buttonContext) => ElevatedButton.icon(
                  key: const Key('share_sheet_button'),
                  onPressed: _busy ? null : () => _share(buttonContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColorManager.primary,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button.r),
                    ),
                  ),
                  icon: _busy
                      ? SizedBox(
                          width: 16.w,
                          height: 16.w,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: ColorManager.onMint),
                        )
                      : Icon(Icons.ios_share_rounded,
                          color: ColorManager.onMint, size: 18.sp),
                  label: Text(
                    'Share',
                    style: TextStyle(
                      color: ColorManager.onMint,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                    ),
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
