import 'package:fitness_app/presentation/workout_splits/splits/split_overview_page.dart';
import 'package:flutter/material.dart';

/// Push / pull / legs split: the real exercises for each day (6 days a week).
class PPLPage extends StatelessWidget {
  const PPLPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SplitOverviewPage(
      title: 'Push / pull / legs',
      days: 6,
      intro: '6 days a week. Push (chest, shoulders, triceps), pull (back, biceps) and legs, each twice with different exercises.',
    );
  }
}
