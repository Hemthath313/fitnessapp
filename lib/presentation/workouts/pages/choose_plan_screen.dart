import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_ad_widgets.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/presentation/workouts/providers/workout_provider.dart';
import 'package:fitness_app/services/starter_plan.dart';
import 'package:fitness_app/utils/managers/app_font.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// "Choose your plan": the one place to pick how to train. Every "no plan
/// yet" card and every "Re-plan" button opens it.
///
/// 1. Free starter plan (3 full-body days)
/// 2. Build your own (Plan Builder)
/// 3. A proven split (Workout Splits)
/// 4. A guided programme (Transformation programmes)
class ChoosePlanScreen extends StatelessWidget {
  const ChoosePlanScreen({super.key});

  static T? _maybe<T>(BuildContext context, {bool listen = true}) {
    try {
      return Provider.of<T?>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _startStarterPlan(BuildContext context) async {
    final workout = _maybe<WorkoutProvider>(context, listen: false);
    final hasPlan = workout?.groupedSplitWorkouts.isNotEmpty ?? false;
    if (hasPlan) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: ColorManager.surface,
          title: Text('Replace your current plan?',
              style: TextStyle(color: ColorManager.textPrimary)),
          content: Text(
            'Your current weekly plan will be replaced by the free starter plan. '
            'Your workout history stays as it is.',
            style: TextStyle(color: ColorManager.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              key: const Key('choose_plan_confirm_replace'),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );
      if (replace != true || !context.mounted) return;
    }
    final ok = await activateFreeStarterPlan(context, replaceExisting: hasPlan);
    if (ok && context.mounted) Navigator.of(context).maybePop();
  }

  Future<void> _openSplits(BuildContext context, bool isPro) async {
    if (isPro || await ProPlansTrial.isActive()) {
      if (context.mounted) context.push(Routes.workoutSplitsRoute);
      return;
    }
    if (!context.mounted) return;
    // Weekly 24-hour trial by rewarded ad when available, else the paywall.
    if (await ProPlansTrial.offer(context) && context.mounted) {
      context.push(Routes.workoutSplitsRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPro = _maybe<SubscriptionProvider>(context)?.isPremium ?? false;
    final transformation = _maybe<TransformationProvider>(context);
    final programme = (transformation?.hasActiveTransformation ?? false)
        ? transformation?.activeTransformation?.planTitle
        : null;

    return Scaffold(
      backgroundColor: ColorManager.background,
      appBar: AppBar(
        backgroundColor: ColorManager.background,
        elevation: 0,
        iconTheme: IconThemeData(color: ColorManager.textPrimary),
        title: Text(
          'Choose your plan',
          style: TextStyle(
            color: ColorManager.textPrimary,
            fontSize: AppType.headline,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(
            'Pick how you want to train. You can switch any time.',
            style: TextStyle(color: ColorManager.textSecondary, fontSize: AppType.body),
          ),
          if (programme != null) ...[
            const SizedBox(height: 12),
            _Note(
              text: "You're on the $programme programme. It sets your workouts "
                  'until you finish or leave it.',
            ),
          ],
          const SizedBox(height: 16),
          _PlanOption(
            key: const Key('choose_plan_starter'),
            icon: Icons.play_circle_outline_rounded,
            title: 'Free starter plan',
            badge: isPro ? null : 'Free',
            description:
                '3 full-body workouts a week (Mon, Wed, Fri). Best if you are just starting out.',
            cta: 'Start free plan',
            onTap: () => _startStarterPlan(context),
          ),
          _PlanOption(
            key: const Key('choose_plan_build'),
            icon: Icons.tune_rounded,
            title: 'Build your own',
            badge: isPro ? null : 'Pro',
            description:
                'Pick your days, goal and equipment, and we build your week.',
            cta: 'Build my plan',
            onTap: () => context.push(Routes.workoutGeneratorRoute),
          ),
          _PlanOption(
            key: const Key('choose_plan_splits'),
            icon: Icons.view_week_rounded,
            title: 'A proven split',
            badge: isPro ? null : 'Pro',
            description:
                'Push/Pull/Legs, Upper/Lower or a Bro split: classic weekly structures to follow.',
            cta: 'See splits',
            onTap: () => _openSplits(context, isPro),
          ),
          _PlanOption(
            key: const Key('choose_plan_programme'),
            icon: Icons.flag_rounded,
            title: 'A guided programme',
            badge: isPro ? null : 'Pro',
            description:
                'Week-by-week programmes for fat loss, muscle or strength, with meals and check-ins.',
            cta: 'See programmes',
            onTap: () => context.push(Routes.transformationPlansRoute),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ColorManager.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Text(
        text,
        style: TextStyle(color: ColorManager.textPrimary, fontSize: AppType.small),
      ),
    );
  }
}

class _PlanOption extends StatelessWidget {
  const _PlanOption({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.cta,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String description;
  final String cta;
  final VoidCallback onTap;

  /// "Free" or "Pro" for free users; null for Pro members.
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final isFreeBadge = badge == 'Free';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ColorManager.surface,
          boxShadow: ColorManager.cardShadow,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: ColorManager.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: ColorManager.primaryText),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontSize: AppType.bodyLarge,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (isFreeBadge ? ColorManager.success : ColorManager.premium)
                          .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    child: Text(
                      badge!,
                      style: TextStyle(
                        color: isFreeBadge ? ColorManager.successDark : ColorManager.warningText,
                        fontSize: AppType.caption,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: TextStyle(color: ColorManager.textSecondary, fontSize: AppType.small),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onTap,
                child: Text(cta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
