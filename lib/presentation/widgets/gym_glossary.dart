import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Plain-words meanings for the gym terms the app shows, so a first-time
/// user never has to look anything up. One list, used by every "What do
/// these mean?" link.
class GymTerm {
  const GymTerm(this.term, this.meaning);
  final String term;
  final String meaning;
}

const List<GymTerm> gymTerms = [
  GymTerm('Rep',
      'One full movement of an exercise, like one push-up or one squat.'),
  GymTerm('Set',
      'A group of reps done in a row. "3 sets of 10" means 10 reps, rest, '
      'then repeat 3 times.'),
  GymTerm('Main lift',
      'A big exercise that works many muscles at once, like squats or bench '
      'press. These are your most important sets.'),
  GymTerm('Extra',
      'A smaller exercise that adds to the main lifts, like bicep curls.'),
  GymTerm('Warm-up set',
      'A light set to get ready. It is not counted in your totals or '
      'personal bests.'),
  GymTerm('Personal best (PR)',
      'The heaviest weight you have lifted for an exercise so far.'),
  GymTerm('Estimated max (1RM)',
      'A guess at the heaviest weight you could lift for just 1 rep, worked '
      'out from your normal sets. You do not have to test it.'),
  GymTerm('Volume',
      'Weight × reps × sets added up. A simple way to see how much work '
      'you did.'),
];

/// Bottom sheet listing [gymTerms].
Future<void> showGymGlossary(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ColorManager.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (sheetContext) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
        ),
        child: ListView(
          key: const Key('gym_glossary_list'),
          shrinkWrap: true,
          padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 20.h),
          children: [
            Text(
              'What do these mean?',
              style: TextStyle(
                color: ColorManager.textPrimary,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12.h),
            for (final t in gymTerms)
              Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.term,
                      style: TextStyle(
                        color: ColorManager.primaryText,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      t.meaning,
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 13.sp,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
