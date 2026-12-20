import 'dart:async';

import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vibration/vibration.dart';

/// Full-screen guided recovery routine player with auto-advancing stretch
/// timers, short transition countdowns, step-by-step form cues, and a
/// completion summary.
class RecoverySessionPage extends StatefulWidget {
  const RecoverySessionPage({
    super.key,
    required this.zone,
    this.initialIndex = 0,
  });

  final Map<String, dynamic> zone;
  final int initialIndex;

  @override
  State<RecoverySessionPage> createState() => _RecoverySessionPageState();
}

class _RecoverySessionPageState extends State<RecoverySessionPage> {
  static const int _transitionSeconds = 5;

  late final List<Map<String, dynamic>> _routines;
  late int _currentIndex;
  late int _remaining;
  late int _phaseTotal;
  bool _isTransition = false;
  bool _isRunning = true;
  bool _soundEnabled = true;
  bool _completed = false;
  int _elapsedSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _routines = (widget.zone['routines'] as List<dynamic>)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    _currentIndex = widget.initialIndex.clamp(0, _routines.length - 1);
    _loadCurrentStretch();
    _startTicker();
  }

  void _loadCurrentStretch() {
    final dur = (_routines[_currentIndex]['duration'] as num?)?.toInt() ?? 45;
    _isTransition = false;
    _phaseTotal = dur;
    _remaining = dur;
  }

  void _startTicker() {
    _timer?.cancel();
    _isRunning = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isRunning || _completed) return;
      if (_remaining > 1) {
        setState(() {
          _remaining--;
          if (!_isTransition) _elapsedSeconds++;
        });
      } else {
        _advancePhase();
      }
    });
  }

  void _vibrate() {
    Haptics.medium();
    if (_soundEnabled) {
      try {
        SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
    try {
      Vibration.hasVibrator().then((has) {
        if (has == true) Vibration.vibrate(duration: 200);
      });
    } catch (_) {}
  }

  void _advancePhase() {
    _vibrate();
    if (_isTransition) {
      setState(_loadCurrentStretch);
      return;
    }

    if (_currentIndex >= _routines.length - 1) {
      _timer?.cancel();
      setState(() {
        _remaining = 0;
        _isRunning = false;
        _completed = true;
      });
      return;
    }

    // Move to next stretch with a brief transition countdown.
    setState(() {
      _currentIndex++;
      _isTransition = true;
      _phaseTotal = _transitionSeconds;
      _remaining = _transitionSeconds;
    });
  }

  void _togglePause() {
    Haptics.light();
    setState(() => _isRunning = !_isRunning);
  }

  void _skipNext() {
    Haptics.light();
    if (_isTransition) {
      setState(_loadCurrentStretch);
    } else if (_currentIndex >= _routines.length - 1) {
      _timer?.cancel();
      setState(() {
        _completed = true;
        _isRunning = false;
      });
    } else {
      setState(() {
        _currentIndex++;
        _loadCurrentStretch();
      });
    }
  }

  void _skipPrev() {
    Haptics.light();
    setState(() {
      if (_currentIndex > 0) _currentIndex--;
      _loadCurrentStretch();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m > 0) return '$m:${s.toString().padLeft(2, '0')}';
    return '$s';
  }

  @override
  Widget build(BuildContext context) {
    final accent = (widget.zone['color'] as Color?) ?? ColorManager.primaryText;
    final title = (widget.zone['title'] ?? 'Recovery').toString();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: Icon(Icons.close_rounded, color: ColorManager.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: ColorManager.textPrimary,
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (!_completed)
              Text(
                'Stretch ${_currentIndex + 1} of ${_routines.length}',
                style: TextStyle(
                  color: ColorManager.textTertiary,
                  fontSize: 12.sp,
                ),
              ),
          ],
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            key: const Key('recovery_sound_toggle'),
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
        ],
      ),
      body: SafeArea(
        child: _completed
            ? _buildCompleteView(accent, title)
            : _buildPlayerView(accent),
      ),
    );
  }

  Widget _buildPlayerView(Color accent) {
    final routine = _routines[_currentIndex];
    final name = (routine['name'] ?? '').toString();
    final howTo = (routine['howTo'] ?? '').toString();
    final breathCue = (routine['breathCue'] ?? '').toString();
    final sideNote = (routine['sideNote'] ?? '').toString();
    final progress =
        _phaseTotal > 0 ? (_remaining / _phaseTotal).clamp(0.0, 1.0) : 0.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
      child: Column(
        children: [
          // Overall routine progress bar
          Row(
            children: [
              for (var i = 0; i < _routines.length; i++) ...[
                if (i > 0) SizedBox(width: 4.w),
                Expanded(
                  child: Container(
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: i < _currentIndex ||
                              (i == _currentIndex && !_isTransition)
                          ? accent
                          : ColorManager.divider,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
              ],
            ],
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(vertical: 16.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Phase label
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _isTransition
                            ? 'GET READY · NEXT UP'
                            : 'HOLD & BREATHE',
                        style: TextStyle(
                          color: accent,
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    SizedBox(height: 18.h),

                    // Big countdown ring
                    SizedBox(
                      width: 176.w,
                      height: 176.w,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 10.w,
                              strokeCap: StrokeCap.round,
                              backgroundColor: ColorManager.surface,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(accent),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _fmt(_remaining),
                                key: const Key('recovery_timer_value'),
                                style: TextStyle(
                                  color: ColorManager.textPrimary,
                                  fontSize: 44.sp,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                              Text(
                                _remaining >= 60 ? 'min' : 'sec',
                                style: TextStyle(
                                  color: ColorManager.textTertiary,
                                  fontSize: 13.sp,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20.h),

                    // Stretch title + optional side note
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ColorManager.textPrimary,
                        fontSize: 22.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (sideNote.isNotEmpty) ...[
                      SizedBox(height: 6.h),
                      Text(
                        sideNote,
                        style: TextStyle(
                          color: accent,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    SizedBox(height: 14.h),

                    // Step-by-step cue card
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: ColorManager.surface,
                        borderRadius: BorderRadius.circular(AppRadius.card.r),
                        border: Border.all(color: ColorManager.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (howTo.isNotEmpty)
                            Text(
                              howTo,
                              style: TextStyle(
                                color: ColorManager.textPrimary,
                                fontSize: 14.sp,
                                height: 1.4,
                              ),
                            ),
                          if (breathCue.isNotEmpty) ...[
                            SizedBox(height: 10.h),
                            Row(
                              children: [
                                Icon(Icons.air_rounded,
                                    size: 16.sp, color: ColorManager.infoText),
                                SizedBox(width: 6.w),
                                Expanded(
                                  child: Text(
                                    breathCue,
                                    style: TextStyle(
                                      color: ColorManager.textSecondary,
                                      fontSize: 12.5.sp,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: 12.h),

          // Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: 'Previous stretch',
                onPressed: _currentIndex > 0 ? _skipPrev : null,
                icon: const Icon(Icons.skip_previous_rounded),
                iconSize: 28.sp,
                style: IconButton.styleFrom(
                  backgroundColor: ColorManager.surface,
                  foregroundColor: ColorManager.textPrimary,
                  minimumSize: Size(54.w, 54.w),
                ),
              ),
              SizedBox(width: 20.w),
              ElevatedButton(
                key: const Key('recovery_pause_resume_btn'),
                onPressed: _togglePause,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorManager.primary,
                  foregroundColor: ColorManager.onMint,
                  shape: const CircleBorder(),
                  minimumSize: Size(70.w, 70.w),
                  elevation: 0,
                ),
                child: Icon(
                  _isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 36.sp,
                ),
              ),
              SizedBox(width: 20.w),
              IconButton.filledTonal(
                tooltip: 'Next stretch',
                onPressed: _skipNext,
                icon: const Icon(Icons.skip_next_rounded),
                iconSize: 28.sp,
                style: IconButton.styleFrom(
                  backgroundColor: ColorManager.surface,
                  foregroundColor: ColorManager.textPrimary,
                  minimumSize: Size(54.w, 54.w),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompleteView(Color accent, String title) {
    final mins = (_elapsedSeconds / 60).round().clamp(1, 99);
    return Padding(
      padding: EdgeInsets.all(24.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84.w,
            height: 84.w,
            decoration: BoxDecoration(
              color: ColorManager.success.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              color: ColorManager.successText,
              size: 46.sp,
            ),
          ),
          SizedBox(height: 20.h),
          Text(
            'Routine complete',
            style: TextStyle(
              color: ColorManager.textPrimary,
              fontSize: 24.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'You finished all ${_routines.length} stretches in $title (~$mins min).',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ColorManager.textSecondary,
              fontSize: 14.sp,
              height: 1.4,
            ),
          ),
          SizedBox(height: 28.h),
          SizedBox(
            width: double.infinity,
            height: 48.h,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorManager.primary,
                foregroundColor: ColorManager.onMint,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button.r),
                ),
              ),
              child: Text(
                'Done',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
