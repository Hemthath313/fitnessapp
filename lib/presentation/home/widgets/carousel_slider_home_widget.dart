import 'package:fitness_app/presentation/challenges/challenge_progress.dart';
import 'package:fitness_app/presentation/home/widgets/carousel_home_box.dart';
import 'package:fitness_app/presentation/home/widgets/mini_challenge_cards.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Horizontal shelf for the dashboard Challenges section: [leading] cards
/// (e.g. the recommended programme), then the 30-Day Six-Pack, then [middle]
/// cards (other programmes), then the weekly technique. The next card peeks in
/// at the edge so the shelf reads as swipeable.
///
/// Home keeps the shelf to the three goal programmes: it passes
/// `showTechnique: false` and `sixPackOnlyWhenStarted: true`, so the Six-Pack
/// only appears (first) while someone is part-way through it. Both stay
/// reachable from Workouts > More ways to train.
class CarouselSliderHomeWidget extends StatefulWidget {
  const CarouselSliderHomeWidget({
    super.key,
    this.leading = const [],
    this.middle = const [],
    this.showTechnique = true,
    this.sixPackOnlyWhenStarted = false,
    this.sixPackStore = const FirestoreSixPackProgressStore(),
  });

  final List<Widget> leading;
  final List<Widget> middle;

  /// Show the weekly technique card at the end.
  final bool showTechnique;

  /// Show the Six-Pack card only while it is in progress (1 to 29 days done).
  /// When false the card is always shown, in its usual place.
  final bool sixPackOnlyWhenStarted;

  /// Where Six-Pack progress is read from (a fake in tests).
  final SixPackProgressStore sixPackStore;

  @override
  State<CarouselSliderHomeWidget> createState() => _CarouselSliderHomeWidgetState();
}

class _CarouselSliderHomeWidgetState extends State<CarouselSliderHomeWidget> {
  int _currentIndex = 0;
  final PageController _pageController = PageController(viewportFraction: 0.88);

  /// Only used when [CarouselSliderHomeWidget.sixPackOnlyWhenStarted].
  bool _sixPackStarted = false;

  @override
  void initState() {
    super.initState();
    if (widget.sixPackOnlyWhenStarted) _loadSixPackStarted();
  }

  Future<void> _loadSixPackStarted() async {
    try {
      final progress = await widget.sixPackStore.load();
      final started =
          progress.lastCompletedDay > 0 && progress.lastCompletedDay < 30;
      if (mounted && started != _sixPackStarted) {
        setState(() => _sixPackStarted = started);
      }
    } catch (_) {
      // Offline or signed out: treat as not started.
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const sixPack = SixPackChallengeCard();
    final List<Widget> carouselCards = widget.sixPackOnlyWhenStarted
        ? [
            // In progress: the first thing to see, so "Continue day N" is
            // one tap away.
            if (_sixPackStarted) sixPack,
            ...widget.leading,
            ...widget.middle,
            if (widget.showTechnique) const ExerciseOfWeekCard(),
          ]
        : [
            ...widget.leading,
            // 30-Day Six-Pack Challenge (genuine tracked progression challenge)
            sixPack,
            ...widget.middle,
            // Weekly Technique (single exercise form & tips)
            if (widget.showTechnique) const ExerciseOfWeekCard(),
          ];

    return Column(
      children: [
        SizedBox(
          height: CarouselHomeBox.heightOf(context) + 4.h,
          child: PageView.builder(
            controller: _pageController,
            itemCount: carouselCards.length,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemBuilder: (context, index) => Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
              child: carouselCards[index],
            ),
          ),
        ),
        SizedBox(height: 8.h),
        // Dot indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(carouselCards.length, (index) {
            final isSelected = _currentIndex == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isSelected ? 16.w : 6.w,
              height: 5.h,
              margin: EdgeInsets.symmetric(horizontal: 3.w),
              decoration: BoxDecoration(
                color: isSelected ? ColorManager.primary : ColorManager.textTertiary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4.r),
              ),
            );
          }),
        ),
      ],
    );
  }
}
