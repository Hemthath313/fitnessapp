import 'package:fitness_app/utils/units.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitness_app/data/exercise_data.dart';
import 'package:fitness_app/data/plan_templates.dart';
import 'package:fitness_app/model/workout_model.dart';
import 'package:fitness_app/model/personal_record_model.dart';
import 'package:fitness_app/model/workout_log.dart';
import 'package:fitness_app/model/workout_session_model.dart';
import 'package:fitness_app/presentation/custom_workouts/widgets/workout_reward_view.dart';
import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/home/widgets/achievements_widget.dart';
import 'package:fitness_app/presentation/home/widgets/next_badge_card.dart';
import 'package:fitness_app/presentation/widgets/gym_glossary.dart';
import 'package:fitness_app/presentation/widgets/interactive_exercise_detail.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/interstitial_ads/interstitial_ad_service.dart';
import 'package:fitness_app/presentation/workout_tools/plate_calculator_sheet.dart';
import 'package:fitness_app/presentation/workouts/providers/workout_provider.dart';
import 'package:fitness_app/services/exercise_substitution_service.dart';
import 'package:fitness_app/services/plan_today.dart';
import 'package:fitness_app/services/progression_service.dart';
import 'package:fitness_app/services/session_reward_service.dart';
import 'package:fitness_app/services/update_service.dart';
import 'package:fitness_app/services/workout_log_service.dart';
import 'package:fitness_app/services/repeat_workout.dart';
import 'package:fitness_app/presentation/workout_logs/widgets/repeat_workout_widgets.dart';
import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/widgets/exercise_video_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/utils/transformation_equipment_adapter.dart';

class DayWorkoutSessionPage extends StatefulWidget {
  final String dayName;
  final List<dynamic> workouts; // List of WorkoutModel, Exercise, or maps
  final String? planId;
  final int? planDay;

  /// Shown in the top bar instead of "<day> Routine", e.g. the programme
  /// day's workout "Back and biceps thickness". Display only.
  final String? title;
  final VideoControllerFactory? videoControllerFactory;
  final VideoViewBuilder? videoViewBuilder;

  const DayWorkoutSessionPage({
    super.key,
    required this.dayName,
    required this.workouts,
    this.planId,
    this.planDay,
    this.title,
    this.videoControllerFactory,
    this.videoViewBuilder,
  });

  /// Name used for a workout started from scratch (no plan or routine).
  static const String quickWorkoutName = 'Quick workout';

  /// Opens a live workout from scratch: rest timer, tick sets, add exercises.
  /// [exercises] (catalog Exercise objects) start it pre-filled, e.g. from
  /// "+ Add to workout" on an exercise.
  static Future<void> startQuickWorkout(BuildContext context,
      {List<dynamic> exercises = const []}) {
    return Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DayWorkoutSessionPage(
        dayName: quickWorkoutName,
        workouts: List<dynamic>.from(exercises),
      ),
    ));
  }

  @override
  State<DayWorkoutSessionPage> createState() => _DayWorkoutSessionPageState();
}

class _DayWorkoutSessionPageState extends State<DayWorkoutSessionPage>
    with WidgetsBindingObserver {
  late final WorkoutLogService _logService = WorkoutLogService();
  late List<_SessionExerciseState> _exercises;
  
  bool _isSaving = false;
  bool _isSessionFinished = false;
  bool _isDetailSheetOpen = false;
  WorkoutSession? _finishedSession;
  WorkoutRewardData _reward = const WorkoutRewardData();

  // Elapsed Session Timer
  Timer? _sessionTimer;
  int _elapsedSeconds = 0;
  DateTime _startedAt = DateTime.now();
  // Set when the app goes to the background. Timers stop there, so the gap is
  // added back when the app returns.
  DateTime? _backgroundedAt;
  // Created once so a retry after a failed save writes the same session id.
  String? _sessionId;

  // An unfinished session is kept here so a crash or a closed app loses nothing.
  static const String _draftKey = 'active_workout_draft_v1';
  static const String _warmupOpenKey = 'session_warmup_expanded';
  static const String _cooldownOpenKey = 'session_cooldown_expanded';
  static const String _howToSeenKey = 'session_howto_seen';

  /// One-time "how logging works" card for people new to the app.
  bool _showHowTo = false;
  List<WorkoutSession> _recentQuickSessions = const [];

  // Non-blocking Persistent Rest Timer
  Timer? _restTimer;
  int _restSecondsRemaining = 0;
  bool _isRestTimerActive = false;

  // Warm-up & Cooldown Routines (Non-volume-contributing preparation & recovery)
  late final List<String> _warmupRoutines;
  late final List<String> _cooldownRoutines;
  final Set<int> _completedWarmups = {};
  final Set<int> _completedCooldowns = {};
  bool _isWarmupExpanded = false;
  bool _isCooldownExpanded = false;

  // One exercise at a time: only the current exercise is open. Done ones fold
  // into a short ticked row, the rest wait as compact rows.
  /// Exercise the user opened by tapping its row. null = the first exercise
  /// that still has sets to do, so the workout moves on by itself.
  int? _openIndex;
  final Map<int, GlobalKey> _cardKeys = {};

  /// Same workout logged earlier today (shown as a note at the top).
  DateTime? _earlierAt;
  bool _earlierWasComplete = false;

  /// Exercises done in an unfinished session earlier today, with set counts.
  /// They start folded so the user carries on with the rest.
  final Map<String, int> _doneEarlier = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    UpdateService().setWorkoutSessionActive(true);
    _startSessionTimer();
    _warmupRoutines = TransformationEquipmentAdapter.getWarmupExercises(widget.dayName);
    _cooldownRoutines = TransformationEquipmentAdapter.getCooldownExercises(widget.dayName);
    _initExercises();
    _loadHistoryAndProgression();
    _loadSectionPrefs();
    _loadEarlierToday();
    _loadRecentQuickSessions();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _offerResumeIfDraft();
      // A quick workout starts empty: go straight to picking an exercise.
      if (mounted && _exercises.isEmpty) _showAddExerciseSheet();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _backgroundedAt ??= DateTime.now();
      _saveDraft();
    } else if (state == AppLifecycleState.resumed) {
      final since = _backgroundedAt;
      _backgroundedAt = null;
      if (since == null || !mounted || _isSessionFinished) return;
      final away = DateTime.now().difference(since).inSeconds;
      if (away <= 1) return;
      var restFinished = false;
      setState(() {
        _elapsedSeconds += away;
        if (_isRestTimerActive) {
          final remaining = _restSecondsRemaining - away;
          if (remaining <= 0) {
            _restTimer?.cancel();
            _isRestTimerActive = false;
            _restSecondsRemaining = 0;
            restFinished = true;
          } else {
            _restSecondsRemaining = remaining;
          }
        }
      });
      if (restFinished) _notifyRestFinished();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    UpdateService().setWorkoutSessionActive(false);
    _sessionTimer?.cancel();
    _restTimer?.cancel();
    for (var ex in _exercises) {
      ex.dispose();
    }
    super.dispose();
  }

  void _startSessionTimer() {
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_isSessionFinished) {
        setState(() {
          _elapsedSeconds++;
        });
      }
    });
  }

  void _initExercises() {
    _exercises = widget.workouts.asMap().entries.map((entry) {
      final index = entry.key;
      final w = entry.value;

      String rawName;
      int totalSets = 3;
      int targetReps = 8;
      String? planReps; // "8-12", "5", "10 min" when the plan saved it
      String? customVideoPath;
      String? customDescription;
      String? customTarget;
      String? customEquipment;
      String? customDifficulty;
      List<String>? customInstructions;

      if (w is Map) {
        rawName = (w['name'] as String?) ?? (w['workoutName'] as String?) ?? '';
        totalSets = (w['setNumber'] as num?)?.toInt() ?? 3;
        targetReps = (w['repNumber'] as num?)?.toInt() ?? 8;
        planReps = w['reps']?.toString();
        customVideoPath = w['videoPath'] as String?;
        customDescription = w['description'] as String?;
        customTarget = w['target'] as String?;
        customEquipment = w['equipment'] as String?;
        customDifficulty = w['difficulty'] as String?;
        if (w['instructions'] is List) {
          customInstructions =
              (w['instructions'] as List).map((e) => e.toString()).toList();
        }
      } else if (w is Exercise) {
        rawName = w.name;
        customVideoPath = w.videoPath;
        customDescription = w.description;
        customTarget = w.target;
        customEquipment = w.equipment;
        customDifficulty = w.difficulty;
        customInstructions = w.instructions;
      } else {
        rawName = w.name as String;
        totalSets = (w.setNumber as num?)?.toInt() ?? 3;
        targetReps = (w.repNumber as num?)?.toInt() ?? 8;
        if (w is WorkoutModel) planReps = w.reps;
      }

      final cleanName = ExerciseData.normalizeExerciseName(rawName);
      final planRange = PlanTemplates.parseRepRange(planReps);
      // Timed cardio ("10 min"). Plans saved before minutes were kept
      // stored the fat-loss finisher as 1 set of a cardio exercise.
      int? timedMinutes = PlanTemplates.parseMinutes(planReps);
      if (timedMinutes == null &&
          planReps == null &&
          w is WorkoutModel &&
          totalSets == 1 &&
          _isCardioExercise(cleanName)) {
        timedMinutes = targetReps > 0 ? targetReps : 10;
      }
      if (timedMinutes != null) totalSets = 1;
      final cachedLog = WorkoutLogService.getCachedLastLog(cleanName);
      final initialProgression = timedMinutes != null
          ? null
          : ProgressionService.calculateNextTarget(
              exerciseName: cleanName,
              previousLog: cachedLog,
              defaultTargetReps: planRange?.min ?? targetReps,
              equipment: customEquipment,
              category: widget.dayName,
              planMinReps: planRange?.min,
              planMaxReps: planRange?.max,
            );
      final defaultWeightStr = initialProgression?.formattedWeight ?? '';
      if (planRange != null) targetReps = planRange.min;

      return _SessionExerciseState(
        exerciseName: cleanName,
        order: index,
        defaultSets: totalSets,
        defaultReps: targetReps,
        planMinReps: planRange?.min,
        planMaxReps: planRange?.max,
        timedMinutes: timedMinutes,
        customVideoPath: customVideoPath,
        customDescription: customDescription,
        customTarget: customTarget,
        customEquipment: customEquipment,
        customDifficulty: customDifficulty,
        customInstructions: customInstructions,
        previousLog: cachedLog,
        progression: initialProgression,
        weightControllers: List.generate(
          totalSets,
          (_) => TextEditingController(text: defaultWeightStr),
        ),
        repControllers: List.generate(
          totalSets,
          (i) {
            if (timedMinutes != null) {
              return TextEditingController(text: '$timedMinutes');
            }
            if (initialProgression != null &&
                cachedLog != null &&
                cachedLog.sets.isNotEmpty) {
              if (initialProgression.type == ProgressionType.increaseWeight) {
                return TextEditingController(
                  text: '${initialProgression.targetMinReps}',
                );
              }
              if (i < cachedLog.sets.length && cachedLog.sets[i].reps > 0) {
                return TextEditingController(text: '${cachedLog.sets[i].reps}');
              }
            }
            return TextEditingController(text: '$targetReps');
          },
        ),
        setTypes: List.generate(totalSets, (_) => SetType.normal),
        isCompleted: List.generate(totalSets, (_) => false),
      );
    }).toList();
  }

  Future<void> _loadHistoryAndProgression() async {
    for (var ex in _exercises) {
      // Timed cardio has no weight or reps to suggest.
      if (ex.isTimed) {
        if (mounted) setState(() => ex.isLoadingHistory = false);
        continue;
      }
      WorkoutLog? previousLog;
      try {
        previousLog = await _logService.getLastExerciseLog(ex.exerciseName);
      } catch (_) {
        previousLog = null;
      }
      final progression = ProgressionService.calculateNextTarget(
        exerciseName: ex.exerciseName,
        previousLog: previousLog,
        defaultTargetReps: ex.defaultReps,
        equipment: ex.customEquipment,
        category: widget.dayName,
        planMinReps: ex.planMinReps,
        planMaxReps: ex.planMaxReps,
      );

      if (mounted) {
        setState(() {
          ex.previousLog = previousLog;
          ex.progression = progression;
          ex.isLoadingHistory = false;

          // Auto-seed unedited sets with progression target / sensible default
          final seedWeightStr = progression.formattedWeight;
          final seedRepsStr = '${progression.targetMinReps}';

          for (int i = 0; i < ex.weightControllers.length; i++) {
            if (ex.isCompleted[i]) continue;

            if (!ex.isWeightUserEdited[i]) {
              ex.setProgrammaticWeight(i, seedWeightStr);
            }
            if (!ex.isRepsUserEdited[i]) {
              if (progression.type == ProgressionType.increaseWeight) {
                ex.setProgrammaticReps(i, seedRepsStr);
              } else if (previousLog != null &&
                  i < previousLog.sets.length &&
                  previousLog.sets[i].reps > 0) {
                ex.setProgrammaticReps(i, '${previousLog.sets[i].reps}');
              } else {
                ex.setProgrammaticReps(i, seedRepsStr);
              }
            }
          }
        });
      }
    }
  }

  // Rest Timer Controls (Non-blocking)
  void _triggerRestTimer(bool isCompound) {
    _restTimer?.cancel();
    final duration = isCompound ? 120 : 90;
    setState(() {
      _restSecondsRemaining = duration;
      _isRestTimerActive = true;
    });

    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_restSecondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _isRestTimerActive = false;
          _restSecondsRemaining = 0;
        });
        _notifyRestFinished();
      } else {
        setState(() {
          _restSecondsRemaining--;
        });
      }
    });
  }

  /// Rest is over: buzz so it is felt with the phone in a pocket or locked.
  Future<void> _notifyRestFinished() async {
    Haptics.heavy();
    try {
      if (await Vibration.hasVibrator() == true) {
        await Vibration.vibrate(pattern: [0, 300, 150, 300]);
      }
    } catch (_) {}
  }

  void _adjustRestTimer(int deltaSeconds) {
    setState(() {
      _restSecondsRemaining = (_restSecondsRemaining + deltaSeconds).clamp(5, 600);
      _isRestTimerActive = true;
    });
  }

  void _skipRestTimer() {
    _restTimer?.cancel();
    setState(() {
      _isRestTimerActive = false;
      _restSecondsRemaining = 0;
    });
  }

  Exercise _resolveExerciseForSession(_SessionExerciseState ex) {
    final cleanName = ExerciseData.normalizeExerciseName(ex.exerciseName);
    final catalogExercise = ExerciseData.findByName(ex.exerciseName);
    final setsRepsLabel = '${ex.isCompleted.length} sets × ${ex.defaultReps} reps';

    if (catalogExercise != null) {
      return Exercise(
        name: catalogExercise.name,
        videoPath: (ex.customVideoPath != null && ex.customVideoPath!.trim().isNotEmpty)
            ? ex.customVideoPath!
            : catalogExercise.videoPath,
        description: ex.customDescription ?? catalogExercise.description,
        target: ex.customTarget ?? catalogExercise.target,
        equipment: ex.customEquipment ?? catalogExercise.equipment,
        difficulty: ex.customDifficulty ?? catalogExercise.difficulty,
        setsReps: setsRepsLabel,
        instructions: (ex.customInstructions != null &&
                ex.customInstructions!.isNotEmpty)
            ? ex.customInstructions!
            : catalogExercise.instructions,
      );
    }

    // Fallback: search across catalog for keyword match
    Exercise? fallbackCatalog;
    for (final candidate in ExerciseData.all) {
      if (ExerciseData.matchesSearchQuery(candidate, ex.exerciseName)) {
        fallbackCatalog = candidate;
        break;
      }
    }

    if (fallbackCatalog != null) {
      return Exercise(
        name: cleanName.isNotEmpty ? cleanName : fallbackCatalog.name,
        videoPath: (ex.customVideoPath != null && ex.customVideoPath!.trim().isNotEmpty)
            ? ex.customVideoPath!
            : fallbackCatalog.videoPath,
        description: ex.customDescription ?? fallbackCatalog.description,
        target: ex.customTarget ?? fallbackCatalog.target,
        equipment: ex.customEquipment ?? fallbackCatalog.equipment,
        difficulty: ex.customDifficulty ?? fallbackCatalog.difficulty,
        setsReps: setsRepsLabel,
        instructions: (ex.customInstructions != null &&
                ex.customInstructions!.isNotEmpty)
            ? ex.customInstructions!
            : fallbackCatalog.instructions,
      );
    }

    return Exercise(
      name: cleanName.isNotEmpty ? cleanName : ex.exerciseName,
      videoPath: ex.customVideoPath ?? '',
      description: ex.customDescription ??
          'Perform this exercise with controlled form and full range of motion.',
      target: ex.customTarget ??
          (ProgressionService.isCompound(ex.exerciseName)
              ? 'Main lift'
              : 'Target muscles'),
      equipment: ex.customEquipment ?? 'Gym equipment',
      difficulty: ex.customDifficulty ?? 'Intermediate',
      setsReps: setsRepsLabel,
      instructions: (ex.customInstructions != null &&
              ex.customInstructions!.isNotEmpty)
          ? ex.customInstructions!
          : const [
              'Set up with proper posture and engage your core before starting the movement.',
              'Control the eccentric (lowering) phase and avoid using momentum.',
              'Complete your target reps while maintaining strict technique.',
            ],
    );
  }

  Future<void> _showExerciseDetails(_SessionExerciseState ex) async {
    if (_isDetailSheetOpen || !mounted) return;
    _isDetailSheetOpen = true;

    final resolvedExercise = _resolveExerciseForSession(ex);
    final category = ExerciseData.categoryFor(ex.exerciseName) ?? widget.dayName;

    try {
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (sheetContext) => InteractiveExerciseDetailWidget(
          name: resolvedExercise.name,
          videoPath: resolvedExercise.videoPath,
          description: resolvedExercise.description,
          target: resolvedExercise.target,
          equipment: resolvedExercise.equipment,
          instructions: resolvedExercise.instructions,
          difficulty: resolvedExercise.difficulty,
          setsReps: resolvedExercise.setsReps,
          category: category,
          videoControllerFactory: widget.videoControllerFactory,
          videoViewBuilder: widget.videoViewBuilder,
          initialSets: ex.toSetDrafts(),
          onSetsChanged: (drafts) {
            if (mounted) {
              final before = ex.completedSetsCount;
              setState(() {
                ex.applySetDrafts(drafts);
              });
              if (ex.completedSetsCount > before) {
                // One rest timer for the whole workout, started here too.
                if (_totalCompletedSets < _totalPlannedSets) {
                  _triggerRestTimer(ProgressionService.isCompound(ex.exerciseName));
                } else {
                  _skipRestTimer();
                }
                _advanceIfDone(ex);
              }
              _saveDraft();
            }
          },
        ),
      );
    } finally {
      _isDetailSheetOpen = false;
    }
  }

  // Exercise Substitution
  void _showSubstituteModal(_SessionExerciseState ex) {
    final alternatives = ExerciseSubstitutionService.getSubstitutions(ex.exerciseName);

    showModalBottomSheet(
      context: context,
      backgroundColor: ColorManager.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Substitute exercise',
                      style: TextStyle(
                        color: ColorManager.textPrimary,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(tooltip: 'Close', 
                    icon: Icon(Icons.close, color: ColorManager.textTertiary),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Text(
                'Select an alternative that targets the same muscle group:',
                style: TextStyle(color: ColorManager.textSecondary, fontSize: 12.sp),
              ),
              SizedBox(height: 12.h),
              ...alternatives.map((altName) {
                return Container(
                  margin: EdgeInsets.only(bottom: 8.h),
                  decoration: BoxDecoration(
                    color: ColorManager.surfaceDark,
                    borderRadius: BorderRadius.circular(AppRadius.small.r),
                    border: Border.all(color: ColorManager.divider),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: ListTile(
                      leading: Icon(Icons.swap_horiz_rounded, color: ColorManager.primaryText),
                      title: Text(
                        altName,
                        style: TextStyle(color: ColorManager.textPrimary, fontWeight: FontWeight.bold, fontSize: 14.sp),
                      ),
                      trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14.sp, color: ColorManager.textTertiary),
                      onTap: () async {
                        Navigator.pop(ctx);
                        await _applySubstitution(ex, altName);
                      },
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _applySubstitution(_SessionExerciseState ex, String newExerciseName) async {
    final catalogExercise = ExerciseData.findByName(newExerciseName);
    setState(() {
      ex.exerciseName = newExerciseName;
      ex.customVideoPath = catalogExercise?.videoPath;
      ex.customDescription = catalogExercise?.description;
      ex.customTarget = catalogExercise?.target;
      ex.customEquipment = catalogExercise?.equipment;
      ex.customDifficulty = catalogExercise?.difficulty;
      ex.customInstructions = catalogExercise?.instructions;
      ex.isLoadingHistory = true;
    });

    WorkoutLog? previousLog;
    try {
      previousLog = await _logService.getLastExerciseLog(newExerciseName);
    } catch (_) {
      previousLog = null;
    }
    final progression = ProgressionService.calculateNextTarget(
      exerciseName: newExerciseName,
      previousLog: previousLog,
      defaultTargetReps: ex.defaultReps,
      category: widget.dayName,
      planMinReps: ex.planMinReps,
      planMaxReps: ex.planMaxReps,
    );

    if (mounted) {
      setState(() {
        ex.previousLog = previousLog;
        ex.progression = progression;
        ex.isLoadingHistory = false;

        final seedWeightStr = progression.formattedWeight;

        for (int i = 0; i < ex.weightControllers.length; i++) {
          if (!ex.isCompleted[i]) {
            ex.isWeightUserEdited[i] = false;
            ex.isRepsUserEdited[i] = false;
            ex.setProgrammaticWeight(i, seedWeightStr);
            if (progression.type != ProgressionType.increaseWeight &&
                previousLog != null &&
                i < previousLog.sets.length &&
                previousLog.sets[i].reps > 0) {
              ex.setProgrammaticReps(i, '${previousLog.sets[i].reps}');
            } else {
              ex.setProgrammaticReps(i, '${progression.targetMinReps}');
            }
          }
        }
      });
    }
  }

  double get _totalSessionVolume {
    double vol = 0;
    for (var ex in _exercises) {
      vol += ex.volume;
    }
    return vol;
  }

  int get _totalCompletedSets {
    int count = 0;
    for (var ex in _exercises) {
      count += ex.completedSetsCount;
    }
    return count;
  }

  int get _totalPlannedSets {
    int count = 0;
    for (var ex in _exercises) {
      count += ex.isCompleted.length;
    }
    return count;
  }

  // ---- One exercise at a time ------------------------------------------

  bool _isDoneEarlier(_SessionExerciseState ex) =>
      ex.completedSetsCount == 0 &&
      _doneEarlier.containsKey(ex.exerciseName.toLowerCase());

  /// The exercise shown open. -1 when every set is done.
  int get _currentIndex {
    final o = _openIndex;
    if (o != null && o >= 0 && o < _exercises.length) return o;
    final next = _exercises
        .indexWhere((e) => !e.isAllCompleted && !_isDoneEarlier(e));
    if (next != -1) return next;
    return _exercises.indexWhere((e) => !e.isAllCompleted);
  }

  /// The exercise after the open one that still needs doing.
  int get _upNextIndex {
    final c = _currentIndex;
    if (c == -1) return -1;
    bool waiting(int j) =>
        !_exercises[j].isAllCompleted && !_isDoneEarlier(_exercises[j]);
    for (var j = c + 1; j < _exercises.length; j++) {
      if (waiting(j)) return j;
    }
    for (var j = 0; j < c; j++) {
      if (waiting(j)) return j;
    }
    return -1;
  }

  void _openExercise(int index) {
    setState(() => _openIndex = index);
    _scrollToCard(index);
  }

  void _scrollToCard(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _cardKeys[index]?.currentContext;
      if (ctx == null || !mounted) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        alignment: 0.05,
      );
    });
  }

  /// When the open exercise has every set ticked, fold it and open the next.
  void _advanceIfDone(_SessionExerciseState ex) {
    if (!ex.isAllCompleted || !mounted) return;
    final idx = _exercises.indexOf(ex);
    if (_openIndex != null && _openIndex != idx) return;
    setState(() => _openIndex = null);
    final next = _currentIndex;
    if (next != -1 && next != idx) _scrollToCard(next);
  }

  /// Looks for this workout logged earlier today, so coming back shows what
  /// is already done instead of starting from zero.
  Future<void> _loadEarlierToday() async {
    if (widget.dayName == DayWorkoutSessionPage.quickWorkoutName) return;
    try {
      final sessions = await _logService.getSessionsFuture(limit: 30);
      final now = DateTime.now();
      final today = sessions.where((s) {
        final d = s.startedAt.toLocal();
        return s.dayName == widget.dayName &&
            d.year == now.year &&
            d.month == now.month &&
            d.day == now.day;
      }).toList();
      if (today.isEmpty || !mounted) return;
      today.sort((a, b) => b.startedAt.compareTo(a.startedAt));
      final latest = today.first;
      final done = <String, int>{};
      for (final s in today) {
        for (final e in s.exercises) {
          final n = e.completedSetsCount;
          final key = e.exerciseName.toLowerCase();
          if (n > (done[key] ?? 0)) done[key] = n;
        }
      }
      setState(() {
        _earlierAt = latest.startedAt.toLocal();
        _earlierWasComplete = latest.status == 'completed';
        _doneEarlier.clear();
        if (!_earlierWasComplete) _doneEarlier.addAll(done);
      });
    } catch (_) {}
  }

  Widget _buildEarlierTodayNote() {
    final at = _earlierAt;
    if (at == null) return const SizedBox.shrink();
    final time = TimeOfDay.fromDateTime(at).format(context);
    final text = _earlierWasComplete
        ? 'You finished this workout today at $time. Doing it again saves a second session.'
        : 'You did part of this workout today at $time. Done exercises are ticked, carry on with the rest.';
    return Container(
      key: const Key('session_earlier_today_note'),
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: ColorManager.success.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, size: 18.sp, color: ColorManager.successText),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: ColorManager.textSecondary, fontSize: 12.sp, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  /// Best ticked set, e.g. "4 sets · 88 lb × 6".
  String _doneSummary(_SessionExerciseState ex) {
    if (ex.isTimed) return '${_timedMinutesOf(ex)} min';
    double best = -1;
    String bestText = '';
    String bestReps = '';
    for (var i = 0; i < ex.isCompleted.length; i++) {
      if (!ex.isCompleted[i]) continue;
      final w = double.tryParse(ex.weightControllers[i].text.trim()) ?? 0;
      if (w > best) {
        best = w;
        bestText = ex.weightControllers[i].text.trim();
        bestReps = ex.repControllers[i].text.trim();
      }
    }
    final sets = ex.completedSetsCount;
    final setsText = '$sets ${sets == 1 ? 'set' : 'sets'}';
    if (best > 0) return '$setsText · $bestText ${Units.label} × $bestReps';
    if (bestReps.isNotEmpty) return '$setsText · $bestReps reps';
    return setsText;
  }

  Widget _buildExerciseSlot(_SessionExerciseState ex, int index) {
    final key = _cardKeys.putIfAbsent(index, () => GlobalKey());
    final child = index == _currentIndex
        ? _buildExerciseCard(ex, index)
        : _buildExerciseRow(ex, index);
    return KeyedSubtree(key: key, child: child);
  }

  /// Folded exercise: a ticked summary when done, a short preview otherwise.
  Widget _buildExerciseRow(_SessionExerciseState ex, int index) {
    final done = ex.isAllCompleted;
    final someDone = !done && ex.completedSetsCount > 0;
    final earlier = !done && _isDoneEarlier(ex);
    final upNext = index == _upNextIndex;
    final target = ex.progression?.targetSummary.replaceFirst('Target: ', '');

    final String subtitle;
    if (done) {
      subtitle = _doneSummary(ex);
    } else if (someDone) {
      subtitle = '${ex.completedSetsCount} of ${ex.isCompleted.length} sets done';
    } else if (earlier) {
      final n = _doneEarlier[ex.exerciseName.toLowerCase()] ?? 0;
      subtitle = 'Done earlier today · $n ${n == 1 ? 'set' : 'sets'}';
    } else if (ex.isTimed) {
      subtitle = '${_timedMinutesOf(ex)} min';
    } else {
      subtitle = target == null
          ? '${ex.isCompleted.length} sets'
          : '${ex.isCompleted.length} sets · $target';
    }
    final ticked = done || earlier;

    final Widget leading;
    if (ticked) {
      leading = Container(
        width: 28.w,
        height: 28.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? ColorManager.success : ColorManager.success.withValues(alpha: 0.18),
        ),
        child: Icon(Icons.check_rounded,
            size: 16.sp, color: done ? Colors.white : ColorManager.successText),
      );
    } else {
      leading = Container(
        width: 28.w,
        height: 28.w,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ColorManager.surfaceDark,
          border: someDone
              ? Border.all(color: ColorManager.successText, width: 1.5)
              : null,
        ),
        child: Text(
          '${index + 1}',
          style: TextStyle(
            color: ColorManager.textSecondary,
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    return Padding(
      key: Key('session_exercise_card_${ex.order}'),
      padding: EdgeInsets.only(bottom: 8.h),
      child: Material(
        color: ColorManager.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile.r),
          side: BorderSide(
            color: upNext
                ? ColorManager.primary.withValues(alpha: 0.35)
                : ColorManager.divider,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('session_exercise_open_${ex.order}'),
          onTap: () => _openExercise(index),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            child: Row(
              children: [
                leading,
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ex.exerciseName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ticked ? ColorManager.textSecondary : ColorManager.textPrimary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ticked ? ColorManager.successText : ColorManager.textTertiary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                if (upNext) ...[
                  SizedBox(width: 8.w),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                    decoration: BoxDecoration(
                      color: ColorManager.primarySoft,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      'Up next',
                      style: TextStyle(
                        color: ColorManager.primaryText,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                SizedBox(width: 6.w),
                done
                    ? Text(
                        'Edit',
                        style: TextStyle(
                          color: ColorManager.primaryText,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : Icon(Icons.chevron_right_rounded,
                        size: 20.sp, color: ColorManager.textTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTimer(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  /// Gathers what the reward screen celebrates. Every lookup is best-effort:
  /// a failure only means that card is left out, never that saving fails.
  Future<WorkoutRewardData> _collectRewards(
      WorkoutSession session, int streakBefore) async {
    if (!mounted) {
      return WorkoutRewardData(
          streakBefore: streakBefore, streakAfter: streakBefore);
    }
    int streakAfter = streakBefore;
    int longest = 0;
    int thisWeek = 0;
    int target = 3;
    List<AchievementDef> unlocked = const [];
    BadgeProgress? next;

    try {
      final stats = Provider.of<StatisticsProvider?>(context, listen: false);
      if (stats != null) {
        streakAfter = stats.currentStreak;
        longest = stats.longestStreak;
        thisWeek = stats.workoutsCompletedThisWeek;
        target = stats.weeklyTarget;

        final ids = stats.consumeNewlyUnlocked();
        unlocked = [
          for (final id in ids)
            ...allAchievements.where((a) => a.id == id),
        ];
        next = nextBadgeProgress(
          unlocked: stats.unlockedAchievements,
          totalWorkouts: stats.totalWorkouts,
          currentStreak: stats.currentStreak,
        );
      }
    } catch (_) {}

    // What comes next in the weekly plan (best effort).
    String? nextUp;
    try {
      final wp = Provider.of<WorkoutProvider?>(context, listen: false);
      if (wp != null) {
        final grouped = wp.groupedSplitWorkouts;
        final split = splitPlanDays(grouped.keys, DateTime.now());
        // Today's plan day is the one just finished, so look past it.
        final next = widget.dayName == split.today
            ? (split.later.isEmpty ? null : split.later.first)
            : split.nextUp;
        if (next != null && next != widget.dayName) {
          final n = grouped[next]?.length ?? 0;
          nextUp = n > 0 ? '$next · $n exercise${n == 1 ? '' : 's'}' : next;
        }
      }
    } catch (_) {}

    var prs = const <PersonalRecord>[];
    try {
      final all = await _logService
          .getSessionsFuture(limit: 200)
          .timeout(const Duration(seconds: 3));
      prs = SessionRewards.meaningfulPRs(session: session, allSessions: all);
    } catch (_) {}

    return WorkoutRewardData(
      streakBefore: streakBefore,
      streakAfter: streakAfter,
      longestStreak: longest,
      newPRs: prs,
      unlockedBadges: unlocked,
      workoutsThisWeek: thisWeek,
      weeklyTarget: target,
      nextBadge: next,
      nextUp: nextUp,
    );
  }

  // Finish Workout (Full or Partial)
  Future<void> _finishWorkout({required bool isPartial}) async {
    if (_isSaving || _isSessionFinished) return;
    setState(() => _isSaving = true);

    try {
      String uid = '';
      try {
        uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      } catch (_) {}

      final workoutProvider =
          Provider.of<WorkoutProvider?>(context, listen: false);
      final now = workoutProvider?.currentNow ?? DateTime.now();

      final List<SessionExercise> sessionExercises = [];
      for (var ex in _exercises) {
        final List<WorkoutSet> sets = [];
        for (int i = 0; i < ex.isCompleted.length; i++) {
          final w = Units.parseToKg(ex.weightControllers[i].text) ?? 0.0;
          final r = int.tryParse(ex.repControllers[i].text) ?? ex.defaultReps;
          sets.add(WorkoutSet(
            weight: w,
            reps: r,
            type: ex.setTypes[i],
            isCompleted: ex.isCompleted[i],
          ));
        }

        final bool hasAnyCompleted = ex.isCompleted.any((c) => c);
        if (hasAnyCompleted || !isPartial) {
          sessionExercises.add(SessionExercise(
            exerciseName: ex.exerciseName,
            order: ex.order,
            sets: sets,
            isCompleted: ex.isCompleted.every((c) => c),
          ));
        }
      }

      final session = WorkoutSession(
        id: _sessionId ??= 'session_${now.millisecondsSinceEpoch}',
        userId: uid,
        workoutName: widget.dayName == DayWorkoutSessionPage.quickWorkoutName
            ? DayWorkoutSessionPage.quickWorkoutName
            : '${widget.dayName} Routine',
        dayName: widget.dayName,
        startedAt: _startedAt,
        completedAt: now,
        durationSeconds: () {
          final wall = DateTime.now().difference(_startedAt).inSeconds;
          return wall > _elapsedSeconds ? wall : _elapsedSeconds;
        }(),
        status: isPartial ? 'partial' : 'completed',
        totalVolume: _totalSessionVolume,
        exercises: sessionExercises,
        planId: widget.planId,
        planDay: widget.planDay,
      );

      // Atomic Batch Save. This is the one step that must succeed.
      await _logService.saveWorkoutSession(session);
      await _clearDraft();

      // Everything below is best effort. The workout is already saved, so a
      // failure here must never show "Failed to save" or invite a second save.
      int streakBefore = 0;
      var reward = const WorkoutRewardData();
      try {
        if (mounted) {
          final statsProvider =
              Provider.of<StatisticsProvider?>(context, listen: false);
          try {
            streakBefore = statsProvider?.currentStreak ?? 0;
          } catch (_) {}
          await statsProvider?.updateStreak();
        }
        reward = await _collectRewards(session, streakBefore);
      } catch (e) {
        debugPrint('Post-save streak/reward step failed: $e');
      }

      try {
        // Mark day-specific SharedPreferences flag (never mark a shared "any routine" flag for today)
        final prefs = await SharedPreferences.getInstance();
        final todayKey = DateFormat('yyyy-MM-dd').format(now);
        await prefs.setBool(
            'completed_routine_${widget.dayName}_$todayKey', true);

        // Notify WorkoutProvider with day-specific completion
        if (mounted) {
          Provider.of<WorkoutProvider?>(context, listen: false)
              ?.markWorkoutDayCompleted(widget.dayName, completedAt: now);
        }
      } catch (e) {
        debugPrint('Post-save completion flag step failed: $e');
      }

      // If this session is part of an active Transformation Plan, synchronize day completion
      if (mounted && widget.planDay != null) {
        try {
          final transformationProvider =
              Provider.of<TransformationProvider?>(context, listen: false);
          if (transformationProvider != null &&
              transformationProvider.hasActiveTransformation) {
            final active = transformationProvider.activeTransformation!;
            if (widget.planId == null || active.planId == widget.planId) {
              // Keep a short result for the home card: sets, minutes, PRs.
              final setsDone = session.exercises
                  .fold<int>(0, (n, e) => n + e.completedSetsCount);
              await transformationProvider.markDayCompleted(
                widget.planDay!,
                summary: {
                  'sets': setsDone,
                  'minutes': (session.durationSeconds / 60).round(),
                  'prs': reward.newPRs.length,
                },
              );
            }
          }
        } catch (tpError) {
          debugPrint('TransformationProvider synchronization error: $tpError');
        }
      }

      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _isSessionFinished = true;
        _finishedSession = session;
        _reward = reward;
      });
      UpdateService().setWorkoutSessionActive(false);
      unawaited(InterstitialAdService.onWorkoutFinished(isPremium: _isPremiumUser()));
    } catch (e) {
      debugPrint('Error saving workout session: $e');
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                "Couldn't save your workout. Check your connection and try again.", style: TextStyle(color: Colors.white)),
            backgroundColor: ColorManager.error,
          ),
        );
      }
    }
  }

  // ---- Draft: survive a crash, a call or the app being closed ------------

  Future<void> _saveDraft() async {
    if (_isSessionFinished) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_totalCompletedSets == 0) {
        await prefs.remove(_draftKey);
        return;
      }
      final data = <String, dynamic>{
        'dayName': widget.dayName,
        'planId': widget.planId,
        'planDay': widget.planDay,
        'elapsedSeconds': _elapsedSeconds,
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'exercises': [
          for (final ex in _exercises)
            {
              'name': ex.exerciseName,
              'weights': ex.weightControllers.map((c) => c.text).toList(),
              'reps': ex.repControllers.map((c) => c.text).toList(),
              'types': ex.setTypes.map((t) => t.name).toList(),
              'done': ex.isCompleted.toList(),
            },
        ],
      };
      await prefs.setString(_draftKey, jsonEncode(data));
    } catch (_) {}
  }

  Future<void> _clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
    } catch (_) {}
  }

  Future<void> _offerResumeIfDraft() async {
    Map<String, dynamic>? draft;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftKey);
      if (raw == null) return;
      draft = jsonDecode(raw) as Map<String, dynamic>;
      final savedAt =
          DateTime.fromMillisecondsSinceEpoch((draft['savedAt'] as num).toInt());
      if (DateTime.now().difference(savedAt) > const Duration(hours: 12)) {
        await prefs.remove(_draftKey);
        return;
      }
    } catch (_) {
      return;
    }
    final map = draft;

    try {
      if (map['dayName'] != widget.dayName) return;
      final saved = (map['exercises'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (saved.length < _exercises.length) return;
      final doneCount = saved.fold<int>(
          0,
          (sum, e) =>
              sum + (e['done'] as List).where((d) => d == true).length);
      if (doneCount == 0 || !mounted) return;

      final resume = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          backgroundColor: ColorManager.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.r)),
          title: Text('Resume workout?',
              style: TextStyle(
                  color: ColorManager.textPrimary,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold)),
          content: Text(
            'You have an unfinished ${widget.dayName} workout with $doneCount logged sets. Pick up where you left off?',
            style: TextStyle(color: ColorManager.textSecondary, fontSize: 13.sp),
          ),
          actions: [
            TextButton(
              key: const Key('session_resume_start_fresh'),
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Start fresh'),
            ),
            ElevatedButton(
              key: const Key('session_resume_confirm'),
              onPressed: () => Navigator.pop(c, true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: ColorManager.primary),
              child: Text('Resume',
                  style: TextStyle(
                      color: ColorManager.onMint, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      if (resume != true) {
        await _clearDraft();
        return;
      }

      // Exercises added during the workout are added back first.
      while (_exercises.length < saved.length) {
        final found =
            ExerciseData.findByName(saved[_exercises.length]['name'] as String? ?? '');
        if (found == null) return;
        _addExercise(found);
      }
      for (var i = 0; i < saved.length; i++) {
        final name = saved[i]['name'] as String? ?? _exercises[i].exerciseName;
        if (name != _exercises[i].exerciseName) {
          await _applySubstitution(_exercises[i], name);
        }
      }
      if (!mounted) return;
      setState(() {
        final elapsed = (map['elapsedSeconds'] as num?)?.toInt() ?? 0;
        _elapsedSeconds = elapsed;
        _startedAt = DateTime.now().subtract(Duration(seconds: elapsed));
        for (var i = 0; i < saved.length; i++) {
          final ex = _exercises[i];
          final weights = List<String>.from(saved[i]['weights'] as List);
          final reps = List<String>.from(saved[i]['reps'] as List);
          final types = List<String>.from(saved[i]['types'] as List);
          final done = List<bool>.from(saved[i]['done'] as List);
          while (ex.weightControllers.length < weights.length) {
            ex.addSet();
          }
          while (ex.weightControllers.length > weights.length &&
              ex.weightControllers.length > 1) {
            ex.removeSet(ex.weightControllers.length - 1);
          }
          for (var j = 0; j < ex.weightControllers.length && j < weights.length; j++) {
            ex.setProgrammaticWeight(j, weights[j]);
            ex.setProgrammaticReps(j, reps[j]);
            ex.isWeightUserEdited[j] = true;
            ex.isRepsUserEdited[j] = true;
            ex.setTypes[j] = SetType.values.firstWhere(
              (t) => t.name == types[j],
              orElse: () => SetType.normal,
            );
            ex.isCompleted[j] = done[j];
          }
        }
        _openIndex = null;
      });
    } catch (e) {
      debugPrint('Could not restore workout draft: $e');
    }
  }

  Future<void> _loadSectionPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final warm = prefs.getBool(_warmupOpenKey);
      final cool = prefs.getBool(_cooldownOpenKey);
      final howToSeen = prefs.getBool(_howToSeenKey) ?? false;
      if (!mounted) return;
      if (!howToSeen) setState(() => _showHowTo = true);
      if (warm != null || cool != null) {
        setState(() {
          _isWarmupExpanded = warm ?? _isWarmupExpanded;
          // Keep Cool-down collapsed on an empty Quick workout so the user can
          // focus on picking or repeating exercises first.
          _isCooldownExpanded =
              _exercises.isEmpty ? false : (cool ?? _isCooldownExpanded);
        });
      }
    } catch (_) {}
  }

  Future<void> _loadRecentQuickSessions() async {
    if (widget.dayName != DayWorkoutSessionPage.quickWorkoutName &&
        _exercises.isNotEmpty) {
      return;
    }
    try {
      final sessions = await _logService.getSessionsFuture(limit: 20);
      final quickName = DayWorkoutSessionPage.quickWorkoutName.toLowerCase();
      final quickOnly = sessions
          .where((s) =>
              s.exercises.isNotEmpty &&
              (s.dayName.trim().toLowerCase() == quickName ||
                  s.workoutName.trim().toLowerCase() == quickName))
          .toList()
        ..sort((a, b) =>
            RepeatWorkout.dateOf(b).compareTo(RepeatWorkout.dateOf(a)));
      if (!mounted) return;
      setState(() => _recentQuickSessions = quickOnly.take(10).toList());
    } catch (_) {}
  }

  String _quickSessionTitle(WorkoutSession session) {
    final names = session.exercises
        .map((e) => e.exerciseName.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    if (names.isEmpty) return DayWorkoutSessionPage.quickWorkoutName;
    if (names.length == 1) return names.first;
    if (names.length == 2) return '${names[0]}, ${names[1]}';
    return '${names.first} + ${names.length - 1} more';
  }

  String _quickDateHeader(DateTime dt) {
    final now = DateTime.now();
    final day = DateTime(dt.year, dt.month, dt.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('EEE, d MMM').format(dt);
  }

  Future<void> _rememberSection(String key, bool open) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, open);
    } catch (_) {}
  }

  Future<bool> _onWillPop() async {
    if (_isSessionFinished) return true;

    final hasCompletedSets = _totalCompletedSets > 0;
    if (!hasCompletedSets) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: ColorManager.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
          title: Text('Exit workout?', style: TextStyle(color: ColorManager.textPrimary)),
          content: Text('No sets have been logged yet.', style: TextStyle(color: ColorManager.textSecondary)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(c, true),
              style: ElevatedButton.styleFrom(backgroundColor: ColorManager.error),
              child: const Text('Exit', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      return discard ?? false;
    }

    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ColorManager.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.r)),
        title: Row(
          children: [
            Icon(Icons.save_outlined, color: ColorManager.primaryText, size: 22.sp),
            SizedBox(width: 8.w),
            Text('Finish early?', style: TextStyle(color: ColorManager.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'You completed $_totalCompletedSets sets. Would you like to save your completed sets or discard the session?',
          style: TextStyle(color: ColorManager.textSecondary, fontSize: 13.sp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, 'continue'),
            child: Text('Continue workout', style: TextStyle(color: ColorManager.textTertiary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, 'discard'),
            child: Text('Discard', style: TextStyle(color: ColorManager.errorText)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, 'save'),
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorManager.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button.r)),
            ),
            child: Text('Save & finish', style: TextStyle(color: ColorManager.onMint, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (result == 'save') {
      await _finishWorkout(isPartial: true);
      return false; // Handled by completion screen
    } else if (result == 'discard') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: ColorManager.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.r)),
          title: Text('Discard workout?',
              style: TextStyle(
                  color: ColorManager.textPrimary,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold)),
          content: Text(
            "Your $_totalCompletedSets logged sets will be deleted. This can't be undone.",
            style: TextStyle(color: ColorManager.textSecondary, fontSize: 13.sp),
          ),
          actions: [
            TextButton(
              key: const Key('session_keep_workout'),
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep workout'),
            ),
            ElevatedButton(
              key: const Key('session_confirm_discard'),
              onPressed: () => Navigator.pop(c, true),
              style: ElevatedButton.styleFrom(backgroundColor: ColorManager.error),
              child: const Text('Discard', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await _clearDraft();
        return true;
      }
      return false;
    }
    return false;
  }

  bool _isPremiumUser() {
    try {
      // No provider (tests, previews): treat as premium so no ad is shown.
      return Provider.of<SubscriptionProvider?>(context, listen: false)
              ?.isPremium ??
          true;
    } catch (_) {
      return true;
    }
  }

  /// Done on the workout summary: leave first, then show an ad if one is due
  /// (free users, every few workouts). Never shown mid-workout.
  void _closeAfterSummary() {
    final isPremium = _isPremiumUser();
    // Don't spoil a celebration: on a PR or new-badge day the due ad moves
    // to the next workout instead.
    final celebrated =
        _reward.newPRs.isNotEmpty || _reward.unlockedBadges.isNotEmpty;
    _closeSession();
    if (!celebrated) {
      unawaited(InterstitialAdService.showIfDueAfterWorkout(isPremium: isPremium));
    }
  }

  void _closeSession() {
    if (!mounted) return;
    final goRouter = GoRouter.maybeOf(context);
    if (goRouter != null && goRouter.canPop()) {
      goRouter.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (goRouter != null) {
      goRouter.go(Routes.mainRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSessionFinished && _finishedSession != null) {
      return _buildCompletionView();
    }

    // Back asks before leaving a workout in progress (same as the close button).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await _onWillPop();
        if (leave && mounted) _closeSession();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: ColorManager.surface,
          elevation: 0,
          leading: IconButton(tooltip: 'Close', 
            icon: Icon(Icons.close_rounded, color: ColorManager.textPrimary),
            onPressed: () async {
              final pop = await _onWillPop();
              if (pop && mounted) _closeSession();
            },
          ),
          centerTitle: true,
          title: Column(
            children: [
              Text(
                widget.title ??
                    (widget.dayName == DayWorkoutSessionPage.quickWorkoutName
                        ? DayWorkoutSessionPage.quickWorkoutName
                        : '${widget.dayName} Routine'),
                key: const Key('session_title'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ColorManager.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16.sp,
                ),
              ),
              // Top bar: title and the timer only. Sets and volume sit in
              // the slim progress row underneath.
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.timer_outlined, size: 14.sp, color: ColorManager.primaryText),
                  SizedBox(width: 4.w),
                  Text(_formatTimer(_elapsedSeconds), style: TextStyle(color: ColorManager.primaryText, fontSize: 14.sp, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(30.h),
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text('$_totalCompletedSets/$_totalPlannedSets sets', style: TextStyle(color: ColorManager.textSecondary, fontSize: 12.sp, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Text('${Units.fmt(_totalSessionVolume, 0)} ${Units.label} lifted', style: TextStyle(color: ColorManager.textSecondary, fontSize: 12.sp)),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3.r),
                    child: LinearProgressIndicator(
                      value: _totalPlannedSets > 0
                          ? (_totalCompletedSets / _totalPlannedSets).clamp(0.0, 1.0)
                          : 0.0,
                      minHeight: 3.h,
                      color: ColorManager.primary,
                      backgroundColor: ColorManager.divider,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.fitness_center_rounded, color: ColorManager.primaryText, size: 20.sp),
              tooltip: 'Plate calculator',
              onPressed: () => PlateCalculatorSheet.show(context),
            ),
            Padding(
              padding: EdgeInsets.only(right: 8.w),
              child: TextButton(
                onPressed: _totalCompletedSets > 0 && !_isSaving
                    ? () => _finishWorkout(isPartial: _totalCompletedSets < _totalPlannedSets)
                    : null,
                child: _isSaving
                    ? SizedBox(width: 16.w, height: 16.h, child: const CircularProgressIndicator(strokeWidth: 2))
                    : Text(
                        'Finish',
                        style: TextStyle(
                          color: _totalCompletedSets > 0 ? ColorManager.primaryText : ColorManager.textTertiary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.sp,
                        ),
                      ),
              ),
            ),
          ],
        ),
        body: Stack(
          children: [
            // Single Scrollable Table of Warmup, Exercises, and Cooldown
            ListView.builder(
              cacheExtent: 600,
              padding: EdgeInsets.only(
                left: 14.w,
                right: 14.w,
                top: 14.h,
                bottom: (_isRestTimerActive || _allSetsDone) ? 90.h : 30.h,
              ),
              itemCount: _exercises.length + 3 + (_showHowTo ? 1 : 0),
              itemBuilder: (context, rawIndex) {
                if (_showHowTo && rawIndex == 0) return _buildHowToCard();
                final index = _showHowTo ? rawIndex - 1 : rawIndex;
                if (index == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildEarlierTodayNote(),
                      _buildWarmupCard(),
                    ],
                  );
                } else if (index <= _exercises.length) {
                  return _buildExerciseSlot(_exercises[index - 1], index - 1);
                } else if (index == _exercises.length + 1) {
                  return _buildAddExerciseButton();
                } else {
                  return _buildCooldownCard();
                }
              },
            ),

            // Persistent Non-Blocking Rest Timer (Slides up from bottom)
            if (_isRestTimerActive)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildPersistentRestBar(),
              ),

            // Once every set is ticked the next step is obvious and within
            // thumb reach: a full-width Finish bar at the bottom.
            if (_allSetsDone && !_isRestTimerActive)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildFinishBar(),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _dismissHowTo() async {
    setState(() => _showHowTo = false);
    await _rememberSection(_howToSeenKey, true);
  }

  /// Shown once, above the first exercise: the three things a beginner
  /// needs to know to log a set.
  Widget _buildHowToCard() {
    Widget line(String text) => Padding(
          padding: EdgeInsets.only(top: 3.h),
          child: Text(
            text,
            style: TextStyle(
              color: ColorManager.textSecondary,
              fontSize: 12.sp,
              height: 1.3,
            ),
          ),
        );
    return Container(
      key: const Key('session_howto_card'),
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 6.h),
      decoration: BoxDecoration(
        color: ColorManager.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: ColorManager.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded,
                  size: 18.sp, color: ColorManager.primaryText),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  'First time? Here is how it works',
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          line('1. Type the weight and reps you did.'),
          line('2. Tap the ✓ to finish the set. Your rest timer starts.'),
          line('Not sure what weight? Start light: the last 2 reps should '
              'feel hard, not impossible. For push-ups and other bodyweight '
              'moves, leave the weight empty.'),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8.w,
              runSpacing: 4.h,
              children: [
                TextButton(
                  key: const Key('session_howto_terms'),
                  onPressed: () => showGymGlossary(context),
                  child: const Text('What do the words mean?'),
                ),
                TextButton(
                  key: const Key('session_howto_dismiss'),
                  onPressed: _dismissHowTo,
                  child: const Text('Got it'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(_SessionExerciseState ex, int exerciseIndex) {
    final bool isCompound = ProgressionService.isCompound(ex.exerciseName);

    return Container(
      key: Key('session_exercise_card_${ex.order}'),
      margin: EdgeInsets.only(bottom: 8.h),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(
          color: ex.isAllCompleted
              ? ColorManager.successText.withValues(alpha: 0.5)
              : ColorManager.primary.withValues(alpha: 0.45),
        ),
      ),
      padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 4.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Title Row: Tappable Exercise Name + Guide Button + Swap Button
          Row(
            children: [
              Expanded(
                child: InkWell(
                  key: Key('session_exercise_tap_${ex.order}'),
                  onTap: () => _showExerciseDetails(ex),
                  borderRadius: BorderRadius.circular(8.r),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 2.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '${exerciseIndex + 1}. ${ex.exerciseName}',
                                style: TextStyle(
                                  color: ColorManager.textPrimary,
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Icon(
                              Icons.play_circle_outline_rounded,
                              size: 16.sp,
                              color: ColorManager.primaryText,
                            ),
                          ],
                        ),
                        SizedBox(height: 2.h),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: isCompound ? 'Main lift' : 'Extra',
                                style: TextStyle(
                                  color: isCompound ? ColorManager.primaryText : ColorManager.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              TextSpan(
                                text: ' · ${ex.completedSetsCount}/${ex.isCompleted.length} sets'
                                    '${ex.previousLog != null && ex.previousLog!.sets.isNotEmpty ? ' · Last ${Units.fmtSmart(ex.previousLog!.sets.reduce((a, b) => a.weight >= b.weight ? a : b).weight)} ${Units.label}×${ex.previousLog!.sets.reduce((a, b) => a.weight >= b.weight ? a : b).reps}' : ''}',
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: 6.w),
              // Guide and Swap as small icon buttons: less text on the card.
              _buildCardIconButton(
                key: Key('session_exercise_guide_${ex.order}'),
                icon: Icons.ondemand_video_rounded,
                tooltip: 'How to do it',
                onTap: () => _showExerciseDetails(ex),
              ),
              SizedBox(width: 6.w),
              _buildCardIconButton(
                key: Key('session_exercise_swap_${ex.order}'),
                icon: Icons.swap_horiz_rounded,
                tooltip: 'Swap exercise',
                onTap: () => _showSubstituteModal(ex),
              ),
            ],
          ),
          SizedBox(height: 8.h),

          // Timed cardio: minutes and one tick, no weight or reps.
          if (ex.isTimed) _buildTimedRow(ex),

          // 2. Progressive Overload Target Banner (Deterministic Double Progression)
          if (ex.progression != null && !ex.isTimed)
            Container(
              margin: EdgeInsets.only(bottom: 8.h),
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: ColorManager.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Row(
                children: [
                  Icon(Icons.bolt_rounded, color: ColorManager.primaryText, size: 16.sp),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                ex.progression!.badgeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: ColorManager.primaryText, fontSize: 12.sp, fontWeight: FontWeight.bold),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Flexible(
                              child: Text(
                                ex.progression!.targetSummary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: TextStyle(color: ColorManager.textPrimary, fontSize: 12.sp, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          ex.progression!.reason,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: ColorManager.textSecondary, fontSize: 12.sp, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // 3. Minimal Pill Table Headers: [SET] | [WEIGHT] | [REPS] | [DONE]
          if (!ex.isTimed)
          Padding(
            padding: EdgeInsets.only(bottom: 2.h),
            child: Row(
              children: [
                SizedBox(
                  width: 30.w,
                  child: Center(
                    child: Text(
                      'SET',
                      style: TextStyle(
                        color: ColorManager.textTertiary,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  flex: 5,
                  child: Center(
                    child: Text(
                      Units.label.toUpperCase(),
                      style: TextStyle(
                        color: ColorManager.textTertiary,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  flex: 4,
                  child: Center(
                    child: Text(
                      'REPS',
                      style: TextStyle(
                        color: ColorManager.textTertiary,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                SizedBox(
                  width: 40.w,
                  child: Center(
                    child: Text(
                      'DONE',
                      style: TextStyle(
                        color: ColorManager.textTertiary,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 4. Pill-Style Set Rows
          if (!ex.isTimed)
            ...List.generate(ex.isCompleted.length, (setIdx) {
              return _buildSetRow(ex, setIdx, isCompound);
            }),

          // 5. Clean Card Footer: [+ Add Set] & [- Remove Set]
          SizedBox(height: 2.h),
          if (!ex.isTimed)
          Row(
            children: [
              TextButton.icon(
                key: Key('session_add_set_${ex.order}'),
                onPressed: () {
                  setState(() {
                    ex.addSet();
                  });
                  _saveDraft();
                },
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                icon: Icon(Icons.add_rounded, size: 16.sp, color: ColorManager.primaryText),
                label: Text('Add set', style: TextStyle(color: ColorManager.primaryText, fontSize: 12.sp, fontWeight: FontWeight.bold)),
              ),
              const Spacer(),
              if (ex.isCompleted.length > 1)
                TextButton(
                  key: Key('session_remove_set_${ex.order}'),
                  onPressed: () {
                    setState(() {
                      ex.removeSet(ex.isCompleted.length - 1);
                    });
                    _saveDraft();
                  },
                  // Quiet grey (not red) so it isn't mistaken for the main action
                  // mid-workout; it removes the last set only.
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  child: Text('Remove last set', style: TextStyle(color: ColorManager.textSecondary, fontSize: 12.sp)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static bool _isCardioExercise(String name) {
    final n = name.toLowerCase();
    return ExerciseData.cardio.any((e) => e.name.toLowerCase() == n);
  }

  int _timedMinutesOf(_SessionExerciseState ex) =>
      int.tryParse(ex.repControllers.first.text.trim()) ?? ex.timedMinutes ?? 10;

  /// One row for timed cardio: "10 min" with − / + and a done tick.
  Widget _buildTimedRow(_SessionExerciseState ex) {
    final done = ex.isCompleted.first;
    final minutes = _timedMinutesOf(ex);
    void setMinutes(int m) {
      setState(() => ex.setProgrammaticReps(0, '${m.clamp(1, 180)}'));
      _saveDraft();
    }

    Widget stepButton(String key, IconData icon, VoidCallback? onTap) =>
        InkWell(
          key: Key(key),
          onTap: onTap,
          borderRadius: BorderRadius.circular(18.r),
          child: Container(
            width: 34.w,
            height: 34.w,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ColorManager.surfaceDark,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18.sp, color: ColorManager.primaryText),
          ),
        );

    return Padding(
      key: Key('session_timed_row_${ex.order}'),
      padding: EdgeInsets.only(top: 4.h, bottom: 8.h),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 20.sp, color: ColorManager.primaryText),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              '$minutes min',
              key: Key('session_timed_minutes_${ex.order}'),
              style: TextStyle(
                color: ColorManager.textPrimary,
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          stepButton('session_timed_less_${ex.order}', Icons.remove_rounded,
              done || minutes <= 1 ? null : () => setMinutes(minutes - 1)),
          SizedBox(width: 8.w),
          stepButton('session_timed_more_${ex.order}', Icons.add_rounded,
              done ? null : () => setMinutes(minutes + 1)),
          SizedBox(width: 12.w),
          InkWell(
            key: Key('session_timed_done_${ex.order}'),
            onTap: () {
              setState(() => ex.isCompleted[0] = !ex.isCompleted[0]);
              if (ex.isCompleted[0]) {
                Haptics.light();
                _skipRestTimer();
                _advanceIfDone(ex);
              }
              _saveDraft();
            },
            borderRadius: BorderRadius.circular(22.r),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? ColorManager.success : ColorManager.surfaceDark,
              ),
              child: Icon(
                Icons.check_rounded,
                size: 20.sp,
                color: done ? Colors.white : ColorManager.textTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardIconButton({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(8.r),
        child: Container(
          width: 34.w,
          height: 34.w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ColorManager.surfaceDark,
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Icon(icon, size: 18.sp, color: ColorManager.primaryText),
        ),
      ),
    );
  }

  Widget _buildSetRow(_SessionExerciseState ex, int setIdx, bool isCompound) {
    final isDone = ex.isCompleted[setIdx];
    final firstOpenIdx = ex.isCompleted.indexOf(false);
    final bool isActiveNext = !isDone && setIdx == firstOpenIdx;
    final resolvedExercise = _resolveExerciseForSession(ex);
    final isBarbell = PlateCalculatorSheet.isBarbellExercise(
      name: resolvedExercise.name,
      equipment: resolvedExercise.equipment,
    );
    final pillColor = isDone
        ? ColorManager.success.withValues(alpha: 0.14)
        : ColorManager.surfaceDark;

    final row = Padding(
      padding: EdgeInsets.symmetric(vertical: 2.h),
      child: Row(
        children: [
          // 1. Minimal Set Number / Active Dot / Set-Type Trigger
          SizedBox(
            width: 30.w,
            height: 34.h,
            child: Tooltip(
              message: 'Tap to mark as warm-up, drop set or to failure',
              child: InkWell(
                key: Key('session_set_type_${ex.order}_$setIdx'),
                onTap: () => _showSetTypeSheet(ex, setIdx),
                borderRadius: BorderRadius.circular(14.r),
                child: Center(
                  child: ex.setTypes[setIdx] != SetType.normal
                      ? Container(
                          width: 22.w,
                          height: 22.w,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _setTypeColor(ex.setTypes[setIdx]).withValues(alpha: 0.18),
                            border: Border.all(color: _setTypeColor(ex.setTypes[setIdx]), width: 1),
                          ),
                          child: Center(
                            child: Text(
                              _setTypeLabel(ex.setTypes[setIdx], setIdx),
                              style: TextStyle(
                                color: _setTypeColor(ex.setTypes[setIdx]),
                                fontSize: 11.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      : isActiveNext
                          ? Container(
                              width: 7.w,
                              height: 7.w,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: ColorManager.calorie,
                              ),
                            )
                          : Text(
                              '${setIdx + 1}',
                              style: TextStyle(
                                color: isDone ? ColorManager.successText : ColorManager.textSecondary,
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                ),
              ),
            ),
          ),
          SizedBox(width: 8.w),

          // 2. Weight Stadium Pill ([ 80 kg ]) — tap to type, long-press for quick +/- stepper
          Expanded(
            flex: 5,
            child: GestureDetector(
              onLongPress: isDone ? null : () => _showQuickSetAdjustSheet(ex, setIdx, isCompound),
              child: Container(
                height: 34.h,
                padding: EdgeInsets.symmetric(horizontal: isBarbell ? 6.w : 10.w),
                decoration: BoxDecoration(
                  color: pillColor,
                  borderRadius: BorderRadius.circular(22.r),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: TextField(
                        key: Key('session_weight_input_${ex.order}_$setIdx'),
                        controller: ex.weightControllers[setIdx],
                        enabled: !isDone,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          hintText: '0',
                          hintStyle: TextStyle(color: ColorManager.textTertiary, fontSize: 14.sp),
                          isDense: true,
                          filled: false,
                          contentPadding: EdgeInsets.symmetric(vertical: 8.h),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                        ),
                      ),
                    ),
                    Text(
                      Units.label,
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (isBarbell) ...[
                      SizedBox(width: 4.w),
                      _buildPlateCalcButton(ex, setIdx, isDone),
                    ],
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 8.w),

          // 3. Reps Stadium Pill ([ 6x ]) — tap to type, long-press for quick +/- stepper
          Expanded(
            flex: 4,
            child: GestureDetector(
              onLongPress: isDone ? null : () => _showQuickSetAdjustSheet(ex, setIdx, isCompound),
              child: Container(
                height: 34.h,
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                decoration: BoxDecoration(
                  color: pillColor,
                  borderRadius: BorderRadius.circular(22.r),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: TextField(
                        key: Key('session_reps_input_${ex.order}_$setIdx'),
                        controller: ex.repControllers[setIdx],
                        enabled: !isDone,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          hintText: '${ex.defaultReps}',
                          hintStyle: TextStyle(color: ColorManager.textTertiary, fontSize: 14.sp),
                          isDense: true,
                          filled: false,
                          contentPadding: EdgeInsets.symmetric(vertical: 8.h),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                        ),
                      ),
                    ),
                    Text(
                      'x',
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 8.w),

          // 4. Clean Circular Check Toggle (Green filled circle when completed)
          SizedBox(
            width: 40.w,
            height: 40.h,
            child: InkWell(
              key: Key('session_set_done_${ex.order}_$setIdx'),
              onTap: () {
                setState(() {
                  ex.isCompleted[setIdx] = !ex.isCompleted[setIdx];
                });

                if (ex.isCompleted[setIdx]) {
                  Haptics.light();
                  if (_totalCompletedSets < _totalPlannedSets) {
                    _triggerRestTimer(isCompound);
                  } else {
                    _skipRestTimer();
                  }
                  _advanceIfDone(ex);
                }
                _saveDraft();
              },
              borderRadius: BorderRadius.circular(22.r),
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 32.w,
                  height: 32.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone ? ColorManager.success : ColorManager.surfaceDark,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 18.sp,
                    color: isDone ? Colors.white : ColorManager.textTertiary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    // Swipe a row left to delete that set (a workout keeps at least one).
    return Dismissible(
      key: ObjectKey(ex.weightControllers[setIdx]),
      direction: ex.isCompleted.length > 1
          ? DismissDirection.endToStart
          : DismissDirection.none,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: 16.w),
        decoration: BoxDecoration(
          color: ColorManager.error.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(22.r),
        ),
        child: Icon(Icons.delete_outline_rounded,
            color: ColorManager.errorText, size: 20.sp),
      ),
      onDismissed: (_) {
        setState(() => ex.removeSet(setIdx));
        _saveDraft();
      },
      child: row,
    );
  }

  Future<void> _showQuickSetAdjustSheet(
    _SessionExerciseState ex,
    int setIdx,
    bool isCompound,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: ColorManager.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (_, setModalState) {
            final weightText = ex.weightControllers[setIdx].text.isEmpty
                ? '0'
                : ex.weightControllers[setIdx].text;
            final repsText = ex.repControllers[setIdx].text.isEmpty
                ? '${ex.defaultReps}'
                : ex.repControllers[setIdx].text;
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 20.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Set ${setIdx + 1} · ${ex.exerciseName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ColorManager.textPrimary,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Weight (${Units.label})', style: TextStyle(color: ColorManager.textSecondary, fontSize: 14.sp)),
                        Row(
                          children: [
                            _buildStepperButton(
                              icon: Icons.remove,
                              onTap: () {
                                final curr = double.tryParse(ex.weightControllers[setIdx].text) ?? 0.0;
                                final next = (curr - _stepFor(ex, isCompound)).clamp(0.0, 500.0);
                                ex.weightControllers[setIdx].text = _fmtKg(next);
                                setState(() {});
                                setModalState(() {});
                              },
                            ),
                            SizedBox(width: 12.w),
                            Text('$weightText ${Units.label}', style: TextStyle(color: ColorManager.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                            SizedBox(width: 12.w),
                            _buildStepperButton(
                              icon: Icons.add,
                              onTap: () {
                                final curr = double.tryParse(ex.weightControllers[setIdx].text) ?? 0.0;
                                final next = (curr + _stepFor(ex, isCompound)).clamp(0.0, 500.0);
                                ex.weightControllers[setIdx].text = _fmtKg(next);
                                setState(() {});
                                setModalState(() {});
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Reps', style: TextStyle(color: ColorManager.textSecondary, fontSize: 14.sp)),
                        Row(
                          children: [
                            _buildStepperButton(
                              icon: Icons.remove,
                              onTap: () {
                                final curr = int.tryParse(ex.repControllers[setIdx].text) ?? ex.defaultReps;
                                final next = (curr - 1).clamp(1, 100);
                                ex.repControllers[setIdx].text = '$next';
                                setState(() {});
                                setModalState(() {});
                              },
                            ),
                            SizedBox(width: 12.w),
                            Text('${repsText}x', style: TextStyle(color: ColorManager.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                            SizedBox(width: 12.w),
                            _buildStepperButton(
                              icon: Icons.add,
                              onTap: () {
                                final curr = int.tryParse(ex.repControllers[setIdx].text) ?? ex.defaultReps;
                                final next = curr + 1;
                                ex.repControllers[setIdx].text = '$next';
                                setState(() {});
                                setModalState(() {});
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    TextButton(
                      onPressed: () {
                        _cycleWeightStep(ex, isCompound);
                        setModalState(() {});
                      },
                      child: Text(
                        'Step size: ± ${_fmtKg(_stepFor(ex, isCompound))} ${Units.label} (tap to change)',
                        style: TextStyle(color: ColorManager.primaryText, fontSize: 12.sp),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    _saveDraft();
  }

  Widget _buildStepperButton({required IconData icon, VoidCallback? onTap}) {
    // 22 x 28 button inside a 28 x 44 tap box (the width is capped by the
    // row, so it grows only as far as the layout allows).
    // Tap to step once; press and hold to keep stepping (dumbbell jumps, reps).
    return _HoldRepeat(
      onStep: onTap,
      child: SizedBox(
        width: 28.w,
        height: 44.h,
        child: Center(
          child: Container(
            width: 22.w,
            height: 28.h,
            decoration: BoxDecoration(
              color: ColorManager.surfaceDark,
              borderRadius: BorderRadius.circular(4.r),
            ),
            child: Icon(
              icon,
              size: 14.sp,
              color: onTap != null
                  ? ColorManager.textSecondary
                  : ColorManager.textTertiary.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlateCalcButton(_SessionExerciseState ex, int setIdx, bool isDone) {
    return Tooltip(
      message: 'Barbell plate calculator',
      child: InkWell(
        key: Key('session_plate_calc_${ex.order}_$setIdx'),
        onTap: isDone ? null : () => _openPlateCalculator(ex, setIdx),
        borderRadius: BorderRadius.circular(8.r),
        child: SizedBox(
          width: 24.w,
          height: 44.h,
          child: Center(
            child: Container(
              width: 20.w,
              height: 24.h,
              decoration: BoxDecoration(
                color: isDone
                    ? ColorManager.surfaceDark
                    : ColorManager.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4.r),
                border: Border.all(
                  color: isDone
                      ? ColorManager.divider
                      : ColorManager.primary.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.calculate_outlined,
                  size: 13.sp,
                  color: isDone
                      ? ColorManager.textTertiary.withValues(alpha: 0.4)
                      : ColorManager.primaryText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openPlateCalculator(_SessionExerciseState ex, int setIdx) {
    final currWeight =
        double.tryParse(ex.weightControllers[setIdx].text) ?? 0.0;
    final initialWeight = currWeight > 0 ? currWeight : 60.0;

    PlateCalculatorSheet.show(
      context,
      initialWeight: initialWeight,
      onWeightApplied: (appliedWeight) {
        final formatted = appliedWeight % 1 == 0
            ? appliedWeight.toInt().toString()
            : appliedWeight.toStringAsFixed(1);
        setState(() {
          ex.setProgrammaticWeight(setIdx, formatted);
          ex.isWeightUserEdited[setIdx] = true;
        });
      },
    );
  }

  // ---- Weight step ----------------------------------------------------------

  static const List<double> _weightSteps = [1.0, 1.25, 2.0, 2.5, 5.0];

  /// Compound lifts step 2.5 kg and other exercises 1 kg until the lifter
  /// picks a step for that exercise (for example 1.25 kg micro-plates).
  /// +/- step in the user's unit: 2.5 / 1 kg, or 5 / 2.5 lb.
  double _stepFor(_SessionExerciseState ex, bool isCompound) =>
      ex.weightStep ??
      (Units.useLb ? (isCompound ? 5.0 : 2.5) : (isCompound ? 2.5 : 1.0));

  /// 100, 102.5 and 101.25 all print without padding zeros.
  String _fmtKg(double v) {
    if (v % 1 == 0) return v.toStringAsFixed(0);
    if ((v * 10) % 1 == 0) return v.toStringAsFixed(1);
    return v.toStringAsFixed(2);
  }

  void _cycleWeightStep(_SessionExerciseState ex, bool isCompound) {
    final current = _stepFor(ex, isCompound);
    final i = _weightSteps.indexOf(current);
    setState(() {
      ex.weightStep = _weightSteps[(i + 1) % _weightSteps.length];
    });
  }

  // ---- Set types ----------------------------------------------------------

  Color _setTypeColor(SetType t) {
    switch (t) {
      case SetType.warmup:
        return ColorManager.premium;
      case SetType.drop:
        return ColorManager.violetText;
      case SetType.failure:
        return ColorManager.error;
      case SetType.normal:
        return ColorManager.surfaceDark;
    }
  }

  String _setTypeLabel(SetType t, int setIdx) {
    switch (t) {
      case SetType.warmup:
        return 'W';
      case SetType.drop:
        return 'D';
      case SetType.failure:
        return 'F';
      case SetType.normal:
        return '${setIdx + 1}';
    }
  }

  static const Map<SetType, (String, String)> _setTypeInfo = {
    SetType.normal: (
      'Normal set',
      'A regular set. Counts toward your totals and personal bests.'
    ),
    SetType.warmup: (
      'Warm-up',
      'A light set to get ready. Not counted in your totals or personal bests.'
    ),
    SetType.drop: (
      'Drop set',
      'Lower the weight right after a hard set and keep going.'
    ),
    SetType.failure: (
      'To failure',
      'You could not do another rep with good form.'
    ),
  };

  /// Pick what kind of set this is, with a plain-words explanation, instead
  /// of silently cycling through types on every tap.
  Future<void> _showSetTypeSheet(_SessionExerciseState ex, int setIdx) async {
    Haptics.light();
    final picked = await showModalBottomSheet<SetType>(
      context: context,
      backgroundColor: ColorManager.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(8.w, 12.h, 8.w, 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 8.h),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'What kind of set is this?',
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              for (final t in SetType.values)
                ListTile(
                  key: Key('session_set_type_option_${t.name}'),
                  onTap: () => Navigator.pop(sheetContext, t),
                  title: Text(
                    _setTypeInfo[t]!.$1,
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    _setTypeInfo[t]!.$2,
                    style: TextStyle(color: ColorManager.textSecondary, fontSize: 12.sp),
                  ),
                  trailing: ex.setTypes[setIdx] == t
                      ? Icon(Icons.check_rounded, color: ColorManager.primaryText)
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted || picked == ex.setTypes[setIdx]) return;
    setState(() => ex.setTypes[setIdx] = picked);
    _saveDraft();
  }

  // ---- Add an exercise during the workout -----------------------------------

  void _addExercise(Exercise picked) {
    const sets = 3;
    const reps = 8;
    final cleanName = ExerciseData.normalizeExerciseName(picked.name);
    final cachedLog = WorkoutLogService.getCachedLastLog(cleanName);
    final progression = ProgressionService.calculateNextTarget(
      exerciseName: cleanName,
      previousLog: cachedLog,
      defaultTargetReps: reps,
      equipment: picked.equipment,
      category: widget.dayName,
    );
    final ex = _SessionExerciseState(
      exerciseName: cleanName,
      order: _exercises.length,
      defaultSets: sets,
      defaultReps: reps,
      customVideoPath: picked.videoPath,
      customDescription: picked.description,
      customTarget: picked.target,
      customEquipment: picked.equipment,
      customDifficulty: picked.difficulty,
      customInstructions: picked.instructions,
      previousLog: cachedLog,
      progression: progression,
      weightControllers: List.generate(
          sets, (_) => TextEditingController(text: progression.formattedWeight)),
      repControllers: List.generate(sets,
          (_) => TextEditingController(text: '${progression.targetMinReps}')),
      setTypes: List.generate(sets, (_) => SetType.normal),
      isCompleted: List.generate(sets, (_) => false),
    );
    setState(() {
      _exercises.add(ex);
      _openIndex = _exercises.length - 1;
    });
    _scrollToCard(_exercises.length - 1);
    _loadHistoryAndProgression();
  }

  Future<void> _showAddExerciseSheet() async {
    final picked = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ColorManager.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        var query = '';
        var group = 'All';
        // Easiest first, so a beginner sees the approachable moves on top.
        int level(Exercise e) {
          switch (e.difficulty.toLowerCase()) {
            case 'beginner':
              return 0;
            case 'intermediate':
              return 1;
            default:
              return 2;
          }
        }

        final groups = <String, List<Exercise>>{
          'All': ExerciseData.all,
          'Chest': ExerciseData.chest,
          'Back': ExerciseData.back,
          'Legs': ExerciseData.legs,
          'Shoulders': ExerciseData.shoulders,
          'Arms': ExerciseData.arms,
          'Abs': ExerciseData.abs,
          'Cardio': ExerciseData.cardio,
        };
        return StatefulBuilder(builder: (ctx, setSheetState) {
          final source = groups[group] ?? ExerciseData.all;
          final filtered = query.trim().isEmpty
              ? source
              : source.where((e) => ExerciseData.matchesSearchQuery(e, query));
          // Stable: same level keeps the catalogue order.
          final ranked = filtered.toList().asMap().entries.toList()
            ..sort((a, b) {
              final byLevel = level(a.value).compareTo(level(b.value));
              return byLevel != 0 ? byLevel : a.key.compareTo(b.key);
            });
          final matches = ranked.map((e) => e.value).take(60).toList();
          return Padding(
            padding: EdgeInsets.only(
              left: 16.w,
              right: 16.w,
              top: 16.h,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16.h,
            ),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Add exercise',
                            style: TextStyle(
                                color: ColorManager.textPrimary,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold)),
                      ),
                      if (GoRouter.maybeOf(context) != null)
                        TextButton.icon(
                          key: const Key('session_browse_muscles_button'),
                          onPressed: () {
                            final go = GoRouter.maybeOf(context);
                            final emptyStart = _exercises.isEmpty;
                            Navigator.pop(ctx);
                            if (emptyStart && Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            }
                            go?.push(Routes.bodypartsPage);
                          },
                          icon: Icon(Icons.grid_view_rounded,
                              size: 16.sp, color: ColorManager.primaryText),
                          label: Text(
                            'Browse muscles',
                            style: TextStyle(
                              color: ColorManager.primaryText,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      IconButton(
                        key: const Key('session_add_exercise_close'),
                        tooltip: 'Close',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.close_rounded,
                            color: ColorManager.textSecondary),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  Text(
                    'Search or pick a muscle group, then tap + to add it to your workout.',
                    style: TextStyle(
                      color: ColorManager.textSecondary,
                      fontSize: 12.sp,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  TextField(
                    key: const Key('session_add_exercise_search'),
                    autofocus: false,
                    onChanged: (v) => setSheetState(() => query = v),
                    style: TextStyle(color: ColorManager.textPrimary, fontSize: 14.sp),
                    decoration: InputDecoration(
                      hintText: 'Search exercises',
                      hintStyle: TextStyle(color: ColorManager.textTertiary),
                      prefixIcon: Icon(Icons.search_rounded,
                          color: ColorManager.textTertiary),
                      filled: true,
                      fillColor: ColorManager.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide(color: ColorManager.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide(color: ColorManager.divider),
                      ),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  SizedBox(
                    height: 36.h,
                    child: ListView(
                      key: const Key('session_add_exercise_groups'),
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final g in groups.keys)
                          Padding(
                            padding: EdgeInsets.only(right: 8.w),
                            child: ChoiceChip(
                              key: Key('session_add_exercise_group_$g'),
                              label: Text(g),
                              selected: group == g,
                              showCheckmark: false,
                              selectedColor: ColorManager.primary,
                              backgroundColor: ColorManager.background,
                              side: BorderSide(
                                color: group == g
                                    ? ColorManager.primary
                                    : ColorManager.divider,
                              ),
                              labelStyle: TextStyle(
                                color: group == g
                                    ? ColorManager.onMint
                                    : ColorManager.textSecondary,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) => setSheetState(() => group = g),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Expanded(
                    child: matches.isEmpty
                        ? Center(
                            child: Text('No exercise found',
                                style: TextStyle(
                                    color: ColorManager.textSecondary)))
                        : ListView.builder(
                            itemCount: matches.length,
                            itemBuilder: (_, i) {
                              final e = matches[i];
                              return ListTile(
                                key: Key('session_add_exercise_option_$i'),
                                contentPadding: EdgeInsets.zero,
                                title: Text(e.name,
                                    style: TextStyle(
                                        color: ColorManager.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14.sp)),
                                subtitle: Text('${e.target} · ${e.difficulty}',
                                    style: TextStyle(
                                        color: ColorManager.textTertiary,
                                        fontSize: 12.sp)),
                                trailing: Icon(Icons.add_circle_outline_rounded,
                                    color: ColorManager.primaryText),
                                onTap: () => Navigator.pop(ctx, e),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
    if (picked != null && mounted) {
      _addExercise(picked);
      _saveDraft();
    }
  }

  Widget _buildAddExerciseButton() {
    final bool isEmptyQuickStart = _exercises.isEmpty;
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isEmptyQuickStart)
            Container(
              key: const Key('session_empty_quick_hint'),
              margin: EdgeInsets.only(bottom: 12.h),
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: ColorManager.surface,
                borderRadius: BorderRadius.circular(AppRadius.tile.r),
                border: Border.all(color: ColorManager.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Build your session as you go',
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'Add an exercise below to start logging sets and rest timers, or browse exercises by muscle group.',
                    style: TextStyle(
                      color: ColorManager.textSecondary,
                      fontSize: 12.sp,
                      height: 1.35,
                    ),
                  ),
                  if (GoRouter.maybeOf(context) != null) ...[
                    SizedBox(height: 10.h),
                    TextButton.icon(
                      key: const Key('session_empty_browse_muscles_button'),
                      onPressed: () {
                        final go = GoRouter.maybeOf(context);
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                        go?.push(Routes.bodypartsPage);
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(Icons.grid_view_rounded,
                          size: 16.sp, color: ColorManager.primaryText),
                      label: Text(
                        'Browse by muscle group',
                        style: TextStyle(
                          color: ColorManager.primaryText,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          OutlinedButton.icon(
            key: const Key('session_add_exercise_button'),
            onPressed: _showAddExerciseSheet,
            icon: Icon(Icons.add_rounded,
                color: ColorManager.primaryText, size: 18.sp),
            label: Text('Add exercise',
                style: TextStyle(
                    color: ColorManager.primaryText,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(
              minimumSize: Size.fromHeight(48.h),
              side: BorderSide(color: ColorManager.primary.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button.r)),
            ),
          ),
          if (isEmptyQuickStart && _recentQuickSessions.isNotEmpty) ...[
            SizedBox(height: 16.h),
            Text(
              'Previous quick workouts',
              key: const Key('session_recent_workouts_header'),
              style: TextStyle(
                color: ColorManager.textPrimary,
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.h),
            ...() {
              final grouped = <String, List<WorkoutSession>>{};
              for (final s in _recentQuickSessions) {
                final header = _quickDateHeader(RepeatWorkout.dateOf(s));
                grouped.putIfAbsent(header, () => []).add(s);
              }
              final widgets = <Widget>[];
              for (final entry in grouped.entries) {
                widgets.add(
                  Padding(
                    padding: EdgeInsets.only(top: 6.h, bottom: 6.h, left: 2.w),
                    child: Text(
                      entry.key,
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
                for (final session in entry.value) {
                  final title = _quickSessionTitle(session);
                  final count = session.exercises.length;
                  final countLabel =
                      count == 1 ? '1 exercise' : '$count exercises';
                  final timeLabel =
                      DateFormat('h:mm a').format(RepeatWorkout.dateOf(session));
                  widgets.add(
                    Container(
                      margin: EdgeInsets.only(bottom: 8.h),
                      padding: EdgeInsets.symmetric(
                          horizontal: 12.w, vertical: 10.h),
                      decoration: BoxDecoration(
                        color: ColorManager.surface,
                        borderRadius: BorderRadius.circular(AppRadius.tile.r),
                        border: Border.all(color: ColorManager.divider),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.w),
                            decoration: BoxDecoration(
                              color:
                                  ColorManager.primary.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.fitness_center_rounded,
                              size: 16.sp,
                              color: ColorManager.primaryText,
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: ColorManager.textPrimary,
                                    fontSize: 13.5.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '$countLabel · $timeLabel',
                                  style: TextStyle(
                                    color: ColorManager.textTertiary,
                                    fontSize: 11.5.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),
                          TextButton.icon(
                            key: Key('quick_repeat_${session.id}'),
                            onPressed: () =>
                                launchRepeatWorkout(context, session),
                            style: TextButton.styleFrom(
                              backgroundColor:
                                  ColorManager.primary.withValues(alpha: 0.14),
                              foregroundColor: ColorManager.primaryText,
                              padding: EdgeInsets.symmetric(
                                  horizontal: 10.w, vertical: 6.h),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            icon: Icon(Icons.replay_rounded, size: 14.sp),
                            label: Text(
                              'Repeat',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
              }
              return widgets;
            }(),
          ],
        ],
      ),
    );
  }

  bool get _allSetsDone =>
      _totalPlannedSets > 0 && _totalCompletedSets >= _totalPlannedSets;

  Widget _buildFinishBar() {
    return Container(
      key: const Key('session_finish_bar'),
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 10.h),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
        border: Border(
            top: BorderSide(
                color: ColorManager.primary.withValues(alpha: 0.4), width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 48.h,
          child: ElevatedButton(
            key: const Key('session_finish_workout_button'),
            onPressed: _isSaving ? null : () => _finishWorkout(isPartial: false),
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorManager.primary,
              foregroundColor: ColorManager.onMint,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button.r)),
            ),
            child: _isSaving
                ? SizedBox(
                    width: 20.w,
                    height: 20.h,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: ColorManager.onMint))
                : Text('Finish workout',
                    style: TextStyle(
                        fontSize: 16.sp, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }

  // Persistent Non-blocking Rest Bar
  Widget _buildPersistentRestBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
        border: Border(top: BorderSide(color: ColorManager.primary.withValues(alpha: 0.4), width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Icon(Icons.timer_outlined, color: ColorManager.primaryText, size: 20.sp),
            SizedBox(width: 8.w),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rest timer',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: ColorManager.primaryText, fontSize: 11.sp, fontWeight: FontWeight.bold, letterSpacing: 0.6),
                  ),
                  Text(
                    _formatTimer(_restSecondsRemaining),
                    style: TextStyle(color: ColorManager.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            // [-30s]
            TextButton(
              onPressed: () => _adjustRestTimer(-30),
              style: TextButton.styleFrom(
                minimumSize: const Size(40, 36),
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                backgroundColor: ColorManager.surfaceDark,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
              ),
              child: Text('-30s', style: TextStyle(color: ColorManager.textSecondary, fontSize: 12.sp)),
            ),
            SizedBox(width: 4.w),
            // [+30s]
            TextButton(
              onPressed: () => _adjustRestTimer(30),
              style: TextButton.styleFrom(
                minimumSize: const Size(40, 36),
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                backgroundColor: ColorManager.surfaceDark,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
              ),
              child: Text('+30s', style: TextStyle(color: ColorManager.primaryText, fontSize: 12.sp, fontWeight: FontWeight.bold)),
            ),
            SizedBox(width: 4.w),
            // [Skip]
            ElevatedButton(
              onPressed: _skipRestTimer,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(44, 36),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                backgroundColor: ColorManager.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
              ),
              child: Text('Skip', style: TextStyle(color: ColorManager.onMint, fontSize: 12.sp, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // Dynamic Warm-up Routine Card (5–10 min)
  Widget _buildWarmupCard() {
    return Container(
      key: const Key('session_warmup_card'),
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        boxShadow: ColorManager.cardShadow,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(
          color: ColorManager.warning.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() => _isWarmupExpanded = !_isWarmupExpanded);
              _rememberSection(_warmupOpenKey, _isWarmupExpanded);
            },
            borderRadius: BorderRadius.circular(16.r),
            child: Padding(
              padding: EdgeInsets.all(14.w),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(6.w),
                    decoration: BoxDecoration(
                      color: ColorManager.warning.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.whatshot_rounded, color: ColorManager.warningText, size: 16),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dynamic warm-up (5–10 min)',
                          style: TextStyle(
                            color: ColorManager.textPrimary,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          '5 minutes of easy moves to warm up your body before lifting',
                          style: TextStyle(
                            color: ColorManager.textSecondary,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _isWarmupExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: ColorManager.textSecondary,
                    size: 20.sp,
                  ),
                ],
              ),
            ),
          ),
          if (_isWarmupExpanded) ...[
            Divider(height: 1, color: ColorManager.divider),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              child: Column(
                children: _warmupRoutines.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final routine = entry.value;
                  final isDone = _completedWarmups.contains(idx);

                  return InkWell(
                    onTap: () {
                      setState(() {
                        if (isDone) {
                          _completedWarmups.remove(idx);
                        } else {
                          _completedWarmups.add(idx);
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(8.r),
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 5.h),
                      child: Row(
                        children: [
                          Icon(
                            isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            color: isDone ? ColorManager.successText : ColorManager.textTertiary,
                            size: 18.sp,
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Text(
                              routine,
                              style: TextStyle(
                                color: isDone ? ColorManager.textTertiary : ColorManager.textPrimary,
                                fontSize: 12.sp,
                                decoration: isDone ? TextDecoration.lineThrough : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Cool-Down & Recovery Card (5 min)
  Widget _buildCooldownCard() {
    return Container(
      key: const Key('session_cooldown_card'),
      margin: EdgeInsets.only(bottom: 20.h),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        boxShadow: ColorManager.cardShadow,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        border: Border.all(
          color: ColorManager.info.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() => _isCooldownExpanded = !_isCooldownExpanded);
              _rememberSection(_cooldownOpenKey, _isCooldownExpanded);
            },
            borderRadius: BorderRadius.circular(16.r),
            child: Padding(
              padding: EdgeInsets.all(14.w),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(6.w),
                    decoration: BoxDecoration(
                      color: ColorManager.info.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.self_improvement_rounded, color: ColorManager.infoText, size: 16),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cool-down & recovery (5 min)',
                          style: TextStyle(
                            color: ColorManager.textPrimary,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'A few gentle stretches to relax and feel less stiff tomorrow',
                          style: TextStyle(
                            color: ColorManager.textSecondary,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _isCooldownExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: ColorManager.textSecondary,
                    size: 20.sp,
                  ),
                ],
              ),
            ),
          ),
          if (_isCooldownExpanded) ...[
            Divider(height: 1, color: ColorManager.divider),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              child: Column(
                children: _cooldownRoutines.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final routine = entry.value;
                  final isDone = _completedCooldowns.contains(idx);

                  return InkWell(
                    onTap: () {
                      setState(() {
                        if (isDone) {
                          _completedCooldowns.remove(idx);
                        } else {
                          _completedCooldowns.add(idx);
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(8.r),
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 5.h),
                      child: Row(
                        children: [
                          Icon(
                            isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            color: isDone ? ColorManager.successText : ColorManager.textTertiary,
                            size: 18.sp,
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Text(
                              routine,
                              style: TextStyle(
                                color: isDone ? ColorManager.textTertiary : ColorManager.textPrimary,
                                fontSize: 12.sp,
                                decoration: isDone ? TextDecoration.lineThrough : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Completion Screen
  Widget _buildCompletionView() {
    return WorkoutRewardView(
      session: _finishedSession!,
      dayName: widget.dayName,
      data: _reward,
      onDone: _closeAfterSummary,
      onViewSession: GoRouter.maybeOf(context) == null
          ? null
          : () => context.push(
                Routes.workoutSessionDetailRoute,
                extra: _finishedSession,
              ),
    );
  }
}

class _SessionExerciseState {
  String exerciseName;
  final int order;
  final int defaultSets;
  final int defaultReps;

  /// The plan's rep range ("8-12" → 8 and 12); null uses the defaults.
  final int? planMinReps;
  final int? planMaxReps;

  /// Minutes for timed cardio ("10 min"); null for normal sets.
  final int? timedMinutes;
  bool get isTimed => timedMinutes != null;
  String? customVideoPath;
  String? customDescription;
  String? customTarget;
  String? customEquipment;
  String? customDifficulty;
  List<String>? customInstructions;
  WorkoutLog? previousLog;
  ProgressionRecommendation? progression;
  bool isLoadingHistory = true;
  // null = default (2.5 kg compound, 1 kg other); set from the Step button.
  double? weightStep;
  List<TextEditingController> weightControllers;
  List<TextEditingController> repControllers;
  List<SetType> setTypes;
  List<bool> isCompleted;
  late List<bool> isWeightUserEdited;
  late List<bool> isRepsUserEdited;
  late List<String> _lastWeightTexts;
  late List<String> _lastRepTexts;
  bool _isProgrammaticUpdate = false;

  _SessionExerciseState({
    required this.exerciseName,
    required this.order,
    required this.defaultSets,
    required this.defaultReps,
    this.planMinReps,
    this.planMaxReps,
    this.timedMinutes,
    this.customVideoPath,
    this.customDescription,
    this.customTarget,
    this.customEquipment,
    this.customDifficulty,
    this.customInstructions,
    this.previousLog,
    this.progression,
    required this.weightControllers,
    required this.repControllers,
    required this.setTypes,
    required this.isCompleted,
  }) {
    isWeightUserEdited = List.generate(weightControllers.length, (_) => false);
    isRepsUserEdited = List.generate(repControllers.length, (_) => false);
    _lastWeightTexts = weightControllers.map((c) => c.text).toList();
    _lastRepTexts = repControllers.map((c) => c.text).toList();
    for (int i = 0; i < weightControllers.length; i++) {
      _attachListeners(i);
    }
  }

  void _attachListeners(int index) {
    final wCtrl = weightControllers[index];
    final rCtrl = repControllers[index];
    wCtrl.addListener(() {
      if (_isProgrammaticUpdate) return;
      final idx = weightControllers.indexOf(wCtrl);
      if (idx != -1 && wCtrl.text != _lastWeightTexts[idx]) {
        _lastWeightTexts[idx] = wCtrl.text;
        isWeightUserEdited[idx] = true;
      }
    });
    rCtrl.addListener(() {
      if (_isProgrammaticUpdate) return;
      final idx = repControllers.indexOf(rCtrl);
      if (idx != -1 && rCtrl.text != _lastRepTexts[idx]) {
        _lastRepTexts[idx] = rCtrl.text;
        isRepsUserEdited[idx] = true;
      }
    });
  }

  void setProgrammaticWeight(int index, String value) {
    if (index < 0 || index >= weightControllers.length) return;
    _isProgrammaticUpdate = true;
    _lastWeightTexts[index] = value;
    weightControllers[index].text = value;
    _isProgrammaticUpdate = false;
  }

  void setProgrammaticReps(int index, String value) {
    if (index < 0 || index >= repControllers.length) return;
    _isProgrammaticUpdate = true;
    _lastRepTexts[index] = value;
    repControllers[index].text = value;
    _isProgrammaticUpdate = false;
  }

  List<ExerciseSetDraft> toSetDrafts() {
    return List.generate(weightControllers.length, (i) {
      return ExerciseSetDraft(
        weight: weightControllers[i].text,
        reps: repControllers[i].text,
        isCompleted: isCompleted[i],
        isWeightUserEdited: isWeightUserEdited[i],
        isRepsUserEdited: isRepsUserEdited[i],
      );
    });
  }

  void applySetDrafts(List<ExerciseSetDraft> drafts) {
    while (weightControllers.length < drafts.length) {
      addSet();
    }
    while (weightControllers.length > drafts.length && weightControllers.length > 1) {
      removeSet(weightControllers.length - 1);
    }
    for (int i = 0; i < drafts.length && i < weightControllers.length; i++) {
      final d = drafts[i];
      if (d.isWeightUserEdited || weightControllers[i].text != d.weight) {
        setProgrammaticWeight(i, d.weight);
        isWeightUserEdited[i] = d.isWeightUserEdited;
      }
      if (d.isRepsUserEdited || repControllers[i].text != d.reps) {
        setProgrammaticReps(i, d.reps);
        isRepsUserEdited[i] = d.isRepsUserEdited;
      }
      isCompleted[i] = d.isCompleted;
    }
  }

  void dispose() {
    for (var c in weightControllers) {
      c.dispose();
    }
    for (var c in repControllers) {
      c.dispose();
    }
  }

  void addSet() {
    final fallbackWeight = progression != null
        ? progression!.formattedWeight
        : ProgressionService.formatInitialWeight(
            exerciseName,
            equipment: customEquipment,
          );
    final lastWeight =
        weightControllers.isNotEmpty ? weightControllers.last.text : fallbackWeight;
    final lastReps =
        repControllers.isNotEmpty ? repControllers.last.text : '$defaultReps';
    final newIndex = weightControllers.length;
    weightControllers.add(TextEditingController(text: lastWeight));
    repControllers.add(TextEditingController(text: lastReps));
    setTypes.add(SetType.normal);
    isCompleted.add(false);
    isWeightUserEdited.add(false);
    isRepsUserEdited.add(false);
    _lastWeightTexts.add(lastWeight);
    _lastRepTexts.add(lastReps);
    _attachListeners(newIndex);
  }

  void removeSet(int index) {
    if (weightControllers.length > 1) {
      weightControllers[index].dispose();
      weightControllers.removeAt(index);
      repControllers[index].dispose();
      repControllers.removeAt(index);
      setTypes.removeAt(index);
      isCompleted.removeAt(index);
      isWeightUserEdited.removeAt(index);
      isRepsUserEdited.removeAt(index);
      _lastWeightTexts.removeAt(index);
      _lastRepTexts.removeAt(index);
    }
  }

  double get volume {
    double vol = 0;
    for (int i = 0; i < isCompleted.length; i++) {
      if (isCompleted[i] && setTypes[i] != SetType.warmup) {
        final w = Units.parseToKg(weightControllers[i].text) ?? 0.0;
        final r = int.tryParse(repControllers[i].text) ?? 0;
        vol += w * r;
      }
    }
    return vol;
  }

  int get completedSetsCount => isCompleted.where((c) => c).length;
  bool get isAllCompleted => isCompleted.isNotEmpty && isCompleted.every((c) => c);
}

/// Tap once to step; press and hold to repeat. Used by the +/- steppers.
class _HoldRepeat extends StatefulWidget {
  const _HoldRepeat({required this.onStep, required this.child});

  final VoidCallback? onStep;
  final Widget child;

  @override
  State<_HoldRepeat> createState() => _HoldRepeatState();
}

class _HoldRepeatState extends State<_HoldRepeat> {
  Timer? _timer;

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.onStep;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: step,
      onLongPressStart: step == null
          ? null
          : (_) {
              step();
              _timer = Timer.periodic(
                const Duration(milliseconds: 140),
                (_) => widget.onStep?.call(),
              );
            },
      onLongPressEnd: (_) => _stop(),
      onLongPressCancel: _stop,
      child: widget.child,
    );
  }
}
