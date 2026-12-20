import 'package:fitness_app/presentation/workout_splits/splits/split_overview_page.dart';
import 'package:flutter/material.dart';

/// Bro split split: the real exercises for each day (5 days a week).
class BroSplitPage extends StatelessWidget {
  const BroSplitPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SplitOverviewPage(
      title: 'Bro split',
      days: 5,
      intro: '5 days a week. One body part a day, for people who like long, focused sessions.',
    );
  }
}
