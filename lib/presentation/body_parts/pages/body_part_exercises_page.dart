import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/data/exercise_data.dart';
import 'package:fitness_app/widgets/exercise_video_player.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/presentation/widgets/interactive_exercise_detail.dart';
import 'package:fitness_app/presentation/custom_workouts/day_workout_session_page.dart';
import 'package:fitness_app/presentation/interstitial_ads/exercise_browse_ads.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// One exercise-library page for every body part (chest, back, legs, ...).
///
/// Search, difficulty and equipment filters, the exercise cards and the detail
/// sheet are shared here. Each body-part page only supplies its own title,
/// tagline, exercises and category, so a fix is made once.
class BodyPartExercisesPage extends StatefulWidget {
  const BodyPartExercisesPage({
    super.key,
    required this.title,
    required this.tagline,
    required this.exercises,
    required this.category,
    this.headerColors,
  });

  /// App bar title, e.g. "Chest Workouts".
  final String title;

  /// Headline above the search box, e.g. "Build a Powerful Chest".
  final String tagline;

  /// The catalog for this body part.
  final List<Exercise> exercises;

  /// Category passed to the detail sheet so logs are filed under it.
  final String category;

  /// Three colours for the app bar gradient. Defaults to black / dark grey.
  final List<Color>? headerColors;

  @override
  State<BodyPartExercisesPage> createState() => _BodyPartExercisesPageState();
}

class _BodyPartExercisesPageState extends State<BodyPartExercisesPage> {
  List<Exercise> get _allExercises => widget.exercises;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _appliedDifficulty = 'All';
  String _appliedEquipment = 'All';

  List<Exercise> get _filteredExercises => ExerciseData.filterExercises(
        _allExercises,
        query: _searchQuery,
        difficulty: _appliedDifficulty,
        equipment: _appliedEquipment,
      );

  bool get _hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _appliedDifficulty != 'All' ||
      _appliedEquipment != 'All';

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _appliedDifficulty = 'All';
      _appliedEquipment = 'All';
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredExercises = _filteredExercises;
    return ExerciseBrowseExit(
      child: Scaffold(
      backgroundColor: ColorManager.background,
      bottomNavigationBar: const ExerciseBrowseBanner(),
      body: CustomScrollView(
        slivers: [
          // Plain app bar: one title, no decoration.
          SliverAppBar(
            pinned: true,
            backgroundColor: ColorManager.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: false,
            title: Text(
              widget.title,
              style: TextStyle(
                color: ColorManager.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 20.sp,
              ),
            ),
            iconTheme: IconThemeData(color: ColorManager.textPrimary),
          ),

          // Header Section + Search & Filters
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSearchAndFilters(filteredExercises.length),
                ],
              ),
            ),
          ),

          // Exercises List or Empty State
          if (filteredExercises.isEmpty)
            SliverToBoxAdapter(
              child: _buildEmptyState(),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final exercise = filteredExercises[index];
                  return _buildExerciseCard(exercise, index);
                },
                childCount: filteredExercises.length,
              ),
            ),
        ],
      ),
      ),
    );
  }

  Widget _buildSearchAndFilters(int resultCount) {
    final bool hasFilterSelected =
        _appliedDifficulty != 'All' || _appliedEquipment != 'All';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('exercise_search_field'),
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                style: TextStyle(color: ColorManager.textPrimary, fontSize: 14.sp),
                decoration: InputDecoration(
                  hintText: 'Search exercises by name...',
                  hintStyle: TextStyle(
                    color: ColorManager.textSecondary,
                    fontSize: 14.sp,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: ColorManager.primaryText,
                    size: 20,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(tooltip: 'Close', 
                          key: const Key('clear_exercise_search_button'),
                          icon: Icon(
                            Icons.close_rounded,
                            color: ColorManager.textSecondary,
                            size: 18,
                          ),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: ColorManager.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: ColorManager.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: ColorManager.divider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: ColorManager.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              decoration: BoxDecoration(
                color: hasFilterSelected
                    ? ColorManager.primary.withValues(alpha: 0.15)
                    : ColorManager.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasFilterSelected
                      ? ColorManager.primary
                      : ColorManager.divider,
                  width: hasFilterSelected ? 1.5 : 1,
                ),
              ),
              child: IconButton(
                key: const Key('exercise_filter_button'),
                icon: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      color: hasFilterSelected
                          ? ColorManager.primaryText
                          : ColorManager.textSecondary,
                      size: 20,
                    ),
                    if (hasFilterSelected)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: ColorManager.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                tooltip: 'Filter exercises',
                onPressed: () => _showFilterBottomSheet(context),
              ),
            ),
          ],
        ),
        // Result count only matters while searching or filtering.
        if (_hasActiveFilters) ...[
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'Showing $resultCount of ${_allExercises.length} exercises',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ColorManager.textSecondary,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (_hasActiveFilters)
              TextButton(
                key: const Key('clear_all_filters_button'),
                onPressed: _resetFilters,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Clear filters',
                  style: TextStyle(
                    color: ColorManager.primaryText,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        ],
      ],
    );
  }

  void _showFilterBottomSheet(BuildContext context) {
    // Initialise draft from currently applied filters
    String draftDifficulty = _appliedDifficulty;
    String draftEquipment = _appliedEquipment;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ColorManager.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: ColorManager.divider,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Filter Exercises',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: ColorManager.textPrimary,
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        TextButton(
                          key: const Key('reset_sheet_filters_button'),
                          onPressed: () {
                            setModalState(() {
                              draftDifficulty = 'All';
                              draftEquipment = 'All';
                            });
                          },
                          child: Text(
                            'Reset',
                            style: TextStyle(
                              color: ColorManager.primaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'DIFFICULTY',
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ExerciseData.difficultyFilterOptions.map((option) {
                        final isSelected = draftDifficulty == option;
                        return ChoiceChip(
                          key: Key('difficulty_filter_$option'),
                          label: Text(option),
                          selected: isSelected,
                          onSelected: (_) =>
                              setModalState(() => draftDifficulty = option),
                          selectedColor: ColorManager.primary.withValues(alpha: 0.2),
                          backgroundColor: ColorManager.surfaceDark,
                          visualDensity: VisualDensity.compact,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? ColorManager.primaryText
                                : ColorManager.textSecondary,
                            fontSize: 12.sp,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w500,
                          ),
                          side: BorderSide(
                            color: isSelected
                                ? ColorManager.primary
                                : ColorManager.divider,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          showCheckmark: false,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'EQUIPMENT',
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ExerciseData.equipmentFilterOptions.map((option) {
                        final isSelected = draftEquipment == option;
                        return ChoiceChip(
                          key: Key('equipment_filter_$option'),
                          label: Text(option),
                          selected: isSelected,
                          onSelected: (_) =>
                              setModalState(() => draftEquipment = option),
                          selectedColor: ColorManager.primary.withValues(alpha: 0.2),
                          backgroundColor: ColorManager.surfaceDark,
                          visualDensity: VisualDensity.compact,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? ColorManager.primaryText
                                : ColorManager.textSecondary,
                            fontSize: 12.sp,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w500,
                          ),
                          side: BorderSide(
                            color: isSelected
                                ? ColorManager.primary
                                : ColorManager.divider,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          showCheckmark: false,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        key: const Key('apply_exercise_filters_button'),
                        onPressed: () {
                          setState(() {
                            _appliedDifficulty = draftDifficulty;
                            _appliedEquipment = draftEquipment;
                          });
                          Navigator.pop(bottomSheetContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ColorManager.primary,
                          foregroundColor: ColorManager.onMint,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.button),
                          ),
                          elevation: 0,
                        ),
                        child:  Text(
                          'Apply Filters',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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
  }

  Widget _buildEmptyState() {
    return Container(
      key: const Key('exercise_empty_state'),
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        boxShadow: ColorManager.cardShadow,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 44,
            color: ColorManager.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            'No exercises match your search or filters.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ColorManager.textPrimary,
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            key: const Key('reset_exercise_filters_button'),
            onPressed: _resetFilters,
            icon: Icon(Icons.refresh_rounded, color: ColorManager.primaryText, size: 18),
            label: Text(
              'Reset Filters',
              style: TextStyle(
                color: ColorManager.primaryText,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(Exercise exercise, int index) {
    final hasEquipment = exercise.equipment.trim().isNotEmpty;
    return Container(
      key: ValueKey('exercise_card_${exercise.name}'),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        boxShadow: ColorManager.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showExerciseDetails(context, exercise),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Video/Thumbnail preview
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 110,
                    height: 92,
                    child: ExerciseVideoPlayer(
                      videoPath: exercise.videoPath,
                      height: 92,
                      width: 110,
                      showThumbnailOnly: true,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Exercise details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        exercise.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ColorManager.textPrimary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        exercise.setsReps,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (hasEquipment) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.fitness_center_rounded,
                              size: 13,
                              color: ColorManager.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                exercise.equipment,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: ColorManager.textSecondary,
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: _levelColor(exercise.difficulty).withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                exercise.difficulty,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _levelTextColor(exercise.difficulty),
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              // Main muscle only; the full list is in the detail.
                              exercise.target.split(',').first.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ColorManager.textSecondary,
                                fontSize: 12.sp,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Start a live workout with this exercise.
                IconButton(
                  key: Key('add_to_workout_${exercise.name}'),
                  tooltip: 'Add to workout',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => DayWorkoutSessionPage.startQuickWorkout(
                      context,
                      exercises: [exercise]),
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: ColorManager.primary.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.add_rounded,
                        color: ColorManager.primaryText, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Level colours: green beginner, amber intermediate, coral advanced.
  static Color _levelColor(String level) {
    final l = level.toLowerCase();
    if (l.startsWith('beg')) return ColorManager.success;
    if (l.startsWith('adv')) return ColorManager.accent;
    return ColorManager.warning;
  }

  static Color _levelTextColor(String level) {
    final l = level.toLowerCase();
    if (l.startsWith('beg')) return ColorManager.successText;
    if (l.startsWith('adv')) return ColorManager.accentText;
    return ColorManager.warningText;
  }

  void _showExerciseDetails(BuildContext context, Exercise exercise) {
    noteExerciseViewed(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => InteractiveExerciseDetailWidget(
        name: exercise.name,
        videoPath: exercise.videoPath,
        description: exercise.description,
        target: exercise.target,
        equipment: exercise.equipment,
        instructions: exercise.instructions,
        difficulty: exercise.difficulty,
        setsReps: exercise.setsReps,
        category: widget.category,
      ),
    );
  }

}
