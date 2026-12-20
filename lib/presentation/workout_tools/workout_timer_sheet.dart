import 'dart:async';

import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vibration/vibration.dart';

/// Lightweight bottom-sheet timer (Countdown + Stopwatch) opened from
/// Train › Tools and guides.
class WorkoutTimerSheet extends StatefulWidget {
  const WorkoutTimerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ColorManager.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => const WorkoutTimerSheet(),
    );
  }

  @override
  State<WorkoutTimerSheet> createState() => _WorkoutTimerSheetState();
}

class _WorkoutTimerSheetState extends State<WorkoutTimerSheet> {
  static const List<int> _presets = [30, 60, 90, 120, 180];

  bool _isStopwatch = false;
  bool _isRunning = false;
  bool _soundEnabled = true;
  int _selectedPreset = 60;
  int _countdownRemaining = 60;
  int _countdownTotal = 60;
  int _stopwatchElapsed = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startOrPause() {
    Haptics.light();
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }

    if (!_isStopwatch && _countdownRemaining <= 0) {
      setState(() {
        _countdownRemaining = _selectedPreset;
        _countdownTotal = _selectedPreset;
      });
    }

    setState(() => _isRunning = true);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isRunning) return;
      if (_isStopwatch) {
        setState(() => _stopwatchElapsed++);
      } else {
        if (_countdownRemaining > 1) {
          setState(() => _countdownRemaining--);
        } else {
          _timer?.cancel();
          _alertDone();
          setState(() {
            _countdownRemaining = 0;
            _isRunning = false;
          });
        }
      }
    });
  }

  void _alertDone() {
    Haptics.medium();
    if (_soundEnabled) {
      try {
        SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
    try {
      Vibration.hasVibrator().then((has) {
        if (has == true) Vibration.vibrate(duration: 300);
      });
    } catch (_) {}
  }

  void _reset() {
    Haptics.light();
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      if (_isStopwatch) {
        _stopwatchElapsed = 0;
      } else {
        _countdownRemaining = _selectedPreset;
        _countdownTotal = _selectedPreset;
      }
    });
  }

  void _selectPreset(int seconds) {
    Haptics.light();
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _selectedPreset = seconds;
      _countdownTotal = seconds;
      _countdownRemaining = seconds;
    });
  }

  void _adjustCountdown(int delta) {
    Haptics.light();
    setState(() {
      final next = (_countdownRemaining + delta).clamp(5, 3600);
      _countdownRemaining = next;
      if (next > _countdownTotal) _countdownTotal = next;
    });
  }

  void _switchMode(bool stopwatch) {
    if (_isStopwatch == stopwatch) return;
    Haptics.light();
    _timer?.cancel();
    setState(() {
      _isStopwatch = stopwatch;
      _isRunning = false;
    });
  }

  String _fmt(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _presetLabel(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final mins = seconds ~/ 60;
    final rem = seconds % 60;
    return rem == 0 ? '${mins}m' : '${mins}m ${rem}s';
  }

  @override
  Widget build(BuildContext context) {
    final displaySeconds =
        _isStopwatch ? _stopwatchElapsed : _countdownRemaining;
    final progress = _isStopwatch
        ? ((_stopwatchElapsed % 60) / 60).clamp(0.0, 1.0)
        : (_countdownTotal > 0
            ? (_countdownRemaining / _countdownTotal).clamp(0.0, 1.0)
            : 0.0);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: ColorManager.divider,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              SizedBox(height: 14.h),

              // Header
              Row(
                children: [
                  Text(
                    'Timer',
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    key: const Key('timer_sound_toggle'),
                    tooltip: _soundEnabled ? 'Mute alert' : 'Unmute alert',
                    onPressed: () {
                      Haptics.light();
                      setState(() => _soundEnabled = !_soundEnabled);
                    },
                    icon: Icon(
                      _soundEnabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      color: _soundEnabled
                          ? ColorManager.primaryText
                          : ColorManager.textTertiary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: ColorManager.textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),

              // 2-mode switch: Countdown | Stopwatch
              Container(
                padding: EdgeInsets.all(4.w),
                decoration: BoxDecoration(
                  color: ColorManager.background,
                  borderRadius: BorderRadius.circular(AppRadius.pill.r),
                  border: Border.all(color: ColorManager.divider),
                ),
                child: Row(
                  children: [
                    _modeButton(
                      key: const Key('timer_mode_countdown'),
                      label: 'Countdown',
                      selected: !_isStopwatch,
                      onTap: () => _switchMode(false),
                    ),
                    _modeButton(
                      key: const Key('timer_mode_stopwatch'),
                      label: 'Stopwatch',
                      selected: _isStopwatch,
                      onTap: () => _switchMode(true),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 18.h),

              // Presets (Countdown only)
              if (!_isStopwatch) ...[
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  alignment: WrapAlignment.center,
                  children: _presets.map((p) {
                    final selected = _selectedPreset == p;
                    return ChoiceChip(
                      key: Key('timer_preset_$p'),
                      label: Text(_presetLabel(p)),
                      selected: selected,
                      onSelected: (_) => _selectPreset(p),
                      showCheckmark: false,
                      selectedColor: ColorManager.primary,
                      backgroundColor: ColorManager.background,
                      labelStyle: TextStyle(
                        color: selected
                            ? ColorManager.onMint
                            : ColorManager.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                      ),
                      side: BorderSide(
                        color: selected
                            ? ColorManager.primary
                            : ColorManager.divider,
                      ),
                    );
                  }).toList(),
                ),
                SizedBox(height: 18.h),
              ],

              // Progress ring & digits
              SizedBox(
                width: 176.w,
                height: 176.w,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 9.w,
                        strokeCap: StrokeCap.round,
                        backgroundColor: ColorManager.background,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _countdownRemaining == 0 && !_isStopwatch
                              ? ColorManager.successText
                              : ColorManager.primary,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _fmt(displaySeconds),
                          key: const Key('timer_display'),
                          style: TextStyle(
                            color: ColorManager.textPrimary,
                            fontSize: 38.sp,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (!_isStopwatch && _countdownRemaining == 0)
                          Text(
                            'Done!',
                            style: TextStyle(
                              color: ColorManager.successText,
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),

              // -15s / +15s adjusters (Countdown only)
              if (!_isStopwatch) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                      key: const Key('timer_minus_15'),
                      onPressed: () => _adjustCountdown(-15),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ColorManager.textPrimary,
                        side: BorderSide(color: ColorManager.divider),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill.r),
                        ),
                      ),
                      child: const Text('-15s'),
                    ),
                    SizedBox(width: 12.w),
                    OutlinedButton(
                      key: const Key('timer_plus_15'),
                      onPressed: () => _adjustCountdown(15),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ColorManager.textPrimary,
                        side: BorderSide(color: ColorManager.divider),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill.r),
                        ),
                      ),
                      child: const Text('+15s'),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
              ],

              // Primary Start/Pause + Reset
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46.h,
                      child: OutlinedButton(
                        key: const Key('timer_reset_btn'),
                        onPressed: _reset,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ColorManager.textPrimary,
                          side: BorderSide(color: ColorManager.divider),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadius.button.r),
                          ),
                        ),
                        child: Text(
                          'Reset',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 46.h,
                      child: ElevatedButton.icon(
                        key: const Key('timer_start_pause_btn'),
                        onPressed: _startOrPause,
                        icon: Icon(
                          _isRunning
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 20.sp,
                        ),
                        label: Text(
                          _isRunning ? 'Pause' : 'Start',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ColorManager.primary,
                          foregroundColor: ColorManager.onMint,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadius.button.r),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeButton({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        key: key,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 9.h),
          decoration: BoxDecoration(
            color: selected ? ColorManager.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.pill.r),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? ColorManager.onMint
                  : ColorManager.textSecondary,
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
