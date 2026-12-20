import 'package:fitness_app/utils/managers/layout_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:fitness_app/presentation/auth/providers/auth_provider.dart';
import 'package:fitness_app/services/home_widget_sync.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/profile/providers/profile_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:fitness_app/presentation/workouts/providers/workout_provider.dart';
import 'package:fitness_app/presentation/home/providers/statistics_provider.dart';
import 'package:fitness_app/presentation/home/widgets/achievements_widget.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/profile/profile_data.dart';
import 'package:fitness_app/presentation/theme/providers/theme_provider.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/value_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/utils/widgets/loading_overlay.dart';
import 'package:fitness_app/utils/units.dart';
import 'package:fitness_app/presentation/home/widgets/next_badge_card.dart';
import 'package:fitness_app/presentation/widgets/icon_badge.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fitness_app/presentation/widgets/feedback_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fitness_app/config/legal_links.dart';
import 'package:fitness_app/services/ad_consent_service.dart';

class MorePage extends StatefulWidget {
  const MorePage({super.key});

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  String _version = '';
  int? _reminderCount;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  /// One refresh of the profile data and the app version. This used to be a
  /// FutureBuilder inside build() under a Consumer<HomeProvider>: each fetch
  /// notified listeners, which rebuilt the page, which fetched again - an
  /// endless loop of Firestore reads.
  Future<void> _loadReminderCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final count = ReminderSummary.enabledCount(prefs.getBool);
      if (mounted) setState(() => _reminderCount = count);
    } catch (_) {
      // Summary is cosmetic; keep the generic subtitle if prefs fail.
    }
  }

  Future<void> _load() async {
    _loadReminderCount();
    try {
      await Provider.of<HomeProvider>(context, listen: false).fetchUserData();
    } catch (e) {
      debugPrint('Profile: could not refresh user data: $e');
    }
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _version = ProfileData.versionLabel(info.version, info.buildNumber);
        });
      }
    } catch (_) {
      // Version label is cosmetic; leave it blank if unavailable.
    }
  }

  @override
  Widget build(BuildContext context) {
    final subscription = Provider.of<SubscriptionProvider>(context);
    return Consumer3<HomeProvider, ThemeProvider, StatisticsProvider>(
      builder: (context, homeProvider, themeProvider, statsProvider, _) {
        return SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.gutter, vertical: SizeManager.s16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Header
                Builder(
                  builder: (context) {
                    final userData = homeProvider.userData;
                    final rawFirst = (userData['first name'] ?? '').toString().trim();
                    final firstName =
                        rawFirst.isEmpty ? ProfileData.fallbackName : rawFirst;
                    final surname = (userData['surname'] ?? '').toString().trim();
                    final email = FirebaseAuth.instance.currentUser?.email ?? '';

                    return Container(
                      padding: EdgeInsets.all(SizeManager.s20.w),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          // Flat tint: no gradients.
                          colors: [ColorManager.primarySoft, ColorManager.primarySoft],
                        ),
                        borderRadius: BorderRadius.circular(SizeManager.s20.r),
                        border: Border.all(
                          color: ColorManager.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          // Avatar with initials instead of generic icon
                          CircleAvatar(
                            radius: SizeManager.s40.r,
                            backgroundColor: ColorManager.primary.withValues(alpha: 0.25),
                            child: Text(
                              _getInitials(firstName, surname),
                              style: TextStyle(
                                color: ColorManager.primaryText,
                                fontSize: 20.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          SizedBox(width: SizeManager.s16.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$firstName $surname'.trim(),
                                  style: TextStyle(
                                    color: ColorManager.textPrimary,
                                    fontSize: 20.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: SizeManager.s4.h),
                                Text(
                                  email,
                                  style: TextStyle(
                                    color: ColorManager.textSecondary,
                                    fontSize: 14.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                SizedBox(height: SizeManager.s12.h),
                _buildStatsStrip(statsProvider),
                SizedBox(height: SizeManager.s12.h),
                // The next badge to earn sits with your stats.
                const NextBadgeCard(padded: false),
                SizedBox(height: SizeManager.s24.h),

                // Achievements Showcase
                _buildSectionTitle('Achievements'),
                SizedBox(height: SizeManager.s12.h),
                _buildAchievementsSection(statsProvider),
                SizedBox(height: SizeManager.s24.h),

                // Premium Section
                _buildSectionTitle('Gym Buddy Pro'),
                                _buildMenuCard(
                  context,
                  icon: Icons.workspace_premium,
                  title: subscription.isPremium ? 'Gym Buddy Pro is on' : 'Gym Buddy Pro',
                  subtitle: subscription.isPremium
                      ? (subscription.isLifetime
                          ? 'Lifetime access - thank you!'
                          : 'Manage your subscription')
                      : 'No ads, workout splits, meal plans and more',
                  color: ColorManager.warningText,
                  onTap: () => context.push(Routes.premiumScreen),
                ),
                // Cancel / change plan lives in the store; link straight to it.
                if (subscription.isPremium && !subscription.isLifetime) ...[
                                    _buildMenuCard(
                    context,
                    key: const Key('more_manage_subscription'),
                    icon: Icons.credit_card_rounded,
                    title: 'Manage subscription',
                    subtitle: 'Change plan or cancel in the store',
                    color: ColorManager.primaryText,
                    onTap: () => LegalLinks.open(
                        context, LegalLinks.manageSubscriptionUrl),
                  ),
                ],
                SizedBox(height: SizeManager.s24.h),

                // Preferences
                _buildSectionTitle('Preferences'),
                SizedBox(height: SizeManager.s12.h),
                // Units: one kg·cm / lb·ft setting for lifts, body weight,
                // height and measurements (values are stored in kg / cm).
                // First launch picks it from the phone's region.
                ValueListenableBuilder<bool>(
                  valueListenable: Units.useLbNotifier,
                  builder: (context, useLb, _) => Container(
                    key: const Key('settings_weight_unit_row'),
                    padding: EdgeInsets.symmetric(
                      horizontal: SizeManager.s16.w,
                      vertical: SizeManager.s8.h,
                    ),
                    decoration: BoxDecoration(
                      color: ColorManager.surface,
                      borderRadius: BorderRadius.circular(AppRadius.tile.r),
                      border: Border.all(color: ColorManager.divider),
                      boxShadow: ColorManager.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(SizeManager.s12.w),
                          decoration: BoxDecoration(
                            color: ColorManager.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(SizeManager.s12.r),
                          ),
                          child: Icon(Icons.straighten_rounded,
                              color: ColorManager.primaryText, size: SizeManager.s24.sp),
                        ),
                        SizedBox(width: SizeManager.s16.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Units',
                                style: TextStyle(
                                  color: ColorManager.textPrimary,
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'kg & cm (most countries) or lb & ft (US)',
                                style: TextStyle(
                                    color: ColorManager.textSecondary, fontSize: 12.sp),
                              ),
                            ],
                          ),
                        ),
                        SegmentedButton<bool>(
                          key: const Key('settings_weight_unit_toggle'),
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: false, label: Text('kg · cm')),
                            ButtonSegment(value: true, label: Text('lb · ft')),
                          ],
                          selected: {useLb},
                          onSelectionChanged: (s) => Units.setImperial(s.first),
                          style: ButtonStyle(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: WidgetStateProperty.resolveWith((st) =>
                                st.contains(WidgetState.selected)
                                    ? ColorManager.primary
                                    : Colors.transparent),
                            foregroundColor: WidgetStateProperty.resolveWith((st) =>
                                st.contains(WidgetState.selected)
                                    ? ColorManager.onMint
                                    : ColorManager.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: SizeManager.s12.h),

                // Theme: System (follows the phone) / Light / Dark.
                Container(
                  key: const Key('settings_theme_row'),
                  padding: EdgeInsets.all(SizeManager.s16.w),
                  decoration: BoxDecoration(
                    color: ColorManager.surface,
                    borderRadius: BorderRadius.circular(AppRadius.tile.r),
                    border: Border.all(color: ColorManager.divider),
                    boxShadow: ColorManager.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(SizeManager.s12.w),
                            decoration: BoxDecoration(
                              color: ColorManager.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(SizeManager.s12.r),
                            ),
                            child: Icon(
                              themeProvider.isDarkMode
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              color: ColorManager.primaryText,
                              size: SizeManager.s24.sp,
                            ),
                          ),
                          SizedBox(width: SizeManager.s16.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Theme',
                                  style: TextStyle(
                                    color: ColorManager.textPrimary,
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  themeProvider.choice == ThemeChoice.system
                                      ? 'Matches your phone (now ${themeProvider.isDarkMode ? 'dark' : 'light'})'
                                      : 'Always ${themeProvider.isDarkMode ? 'dark' : 'light'}',
                                  style: TextStyle(
                                      color: ColorManager.textSecondary, fontSize: 12.sp),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: SizeManager.s12.h),
                      SegmentedButton<ThemeChoice>(
                        key: const Key('settings_theme_toggle'),
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: ThemeChoice.system,
                            icon: Icon(Icons.phone_android_rounded),
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: ThemeChoice.light,
                            icon: Icon(Icons.light_mode_rounded),
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeChoice.dark,
                            icon: Icon(Icons.dark_mode_rounded),
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {themeProvider.choice},
                        onSelectionChanged: themeProvider.isProcessing
                            ? null
                            : (s) => themeProvider.setChoice(s.first),
                        style: ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: WidgetStateProperty.resolveWith((st) =>
                              st.contains(WidgetState.selected)
                                  ? ColorManager.primary
                                  : Colors.transparent),
                          foregroundColor: WidgetStateProperty.resolveWith((st) =>
                              st.contains(WidgetState.selected)
                                  ? ColorManager.onMint
                                  : ColorManager.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),

                                _buildMenuCard(
                  context,
                  icon: Icons.notifications_active_rounded,
                  title: 'Reminders',
                  subtitle: _reminderCount == null
                      ? 'Workouts, streaks, hydration and more'
                      : ReminderSummary.label(_reminderCount!),
                  color: ColorManager.warning,
                  onTap: () async {
                    await context.push(Routes.remindersRoute);
                    _loadReminderCount();
                  },
                ),
                SizedBox(height: SizeManager.s24.h),

                // Account
                _buildSectionTitle('Account'),
                                _buildMenuCard(
                  context,
                  icon: Icons.person_outline_rounded,
                  title: 'Edit profile',
                  subtitle: 'Name, age, height and gender',
                  color: ColorManager.info,
                  onTap: () => context.push(Routes.editProfileRoute),
                ),
                                _buildMenuCard(
                  context,
                  icon: Icons.email_outlined,
                  title: 'Change email',
                  subtitle: 'Update your email address',
                  color: ColorManager.waterText,
                  onTap: () => context.push(Routes.changeEmailRoute),
                ),
                                _buildMenuCard(
                  context,
                  icon: Icons.lock_outline,
                  title: 'Change password',
                  subtitle: 'Update your account password',
                  color: ColorManager.warning,
                  onTap: () => context.push(Routes.changePasswordRoute),
                ),
                _buildMenuCard(
                  context,
                  icon: Icons.delete_outline,
                  title: 'Delete account',
                  subtitle: 'Permanently remove your account',
                  color: ColorManager.red,
                  isDangerous: true,
                  onTap: () => context.push(Routes.deleteAccRoute),
                ),
                SizedBox(height: SizeManager.s24.h),

                // Help & legal (privacy and terms are required by Play / App Store).
                // Weigh-ins and body measurements live on the Progress tab.
                _buildSectionTitle('Help and legal'),
                                _buildMenuCard(
                  context,
                  icon: Icons.rate_review_outlined,
                  title: 'Feedback and support',
                  subtitle: 'Rate your experience or suggest features',
                  color: ColorManager.waterText,
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => const FeedbackDialog(),
                    );
                  },
                ),
                                _buildMenuCard(
                  context,
                  icon: Icons.support_agent_rounded,
                  title: 'Contact support',
                  subtitle: 'Email ${ProfileData.supportEmail}',
                  color: ColorManager.info,
                  onTap: () async {
                    final Uri emailLaunchUri = ProfileData.supportMailUri();
                    final fallbackMessage =
                        'Could not open email client. Please email ${ProfileData.supportEmail}';
                    try {
                      final bool launched = await launchUrl(
                        emailLaunchUri,
                        mode: LaunchMode.externalApplication,
                      );
                      if (!launched && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(fallbackMessage)),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(fallbackMessage)),
                        );
                      }
                    }
                  },
                ),
                                _buildMenuCard(
                  context,
                  key: const Key('more_privacy_policy'),
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy policy',
                  subtitle: 'How we handle your data',
                  color: ColorManager.textSecondary,
                  onTap: () =>
                      LegalLinks.open(context, LegalLinks.privacyPolicyUrl),
                ),
                                _buildMenuCard(
                  context,
                  key: const Key('more_terms'),
                  icon: Icons.description_outlined,
                  title: 'Terms of use',
                  subtitle: 'Subscription and usage terms',
                  color: ColorManager.textSecondary,
                  onTap: () => LegalLinks.open(context, LegalLinks.termsUrl),
                ),
                // EU/UK users: change their ad consent at any time.
                ValueListenableBuilder<bool>(
                  valueListenable: AdConsentService.privacyOptionsRequired,
                  builder: (context, needed, _) {
                    if (!needed || subscription.isPremium) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: EdgeInsets.only(top: SizeManager.s12.h),
                      child: _buildMenuCard(
                        context,
                        key: const Key('more_privacy_choices'),
                        icon: Icons.tune_rounded,
                        title: 'Privacy choices',
                        subtitle: 'Change your ad consent',
                        color: ColorManager.textSecondary,
                        onTap: AdConsentService.showPrivacyOptions,
                      ),
                    );
                  },
                ),
                // Debug builds only: switch Pro on and off for testing.
                if (kDebugMode) ...[
                  SizedBox(height: SizeManager.s12.h),
                  _buildDebugProSwitch(subscription),
                ],
                SizedBox(height: SizeManager.s24.h),

                SizedBox(height: SizeManager.s28.h),

                // Logout Button
                Center(
                  child: OutlinedButton.icon(
                    onPressed: () => _showLogoutDialog(context),
                    icon: Icon(Icons.logout, color: ColorManager.errorText),
                    label: Text(
                      'Log out',
                      style: TextStyle(
                        color: ColorManager.errorText,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: ColorManager.red, width: 2),
                      padding: EdgeInsets.symmetric(
                        horizontal: SizeManager.s28.w,
                        vertical: SizeManager.s16.h,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.button.r),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: SizeManager.s40.h),

                // App Info
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Gym Buddy',
                        style: TextStyle(
                          color: ColorManager.textSecondary,
                          fontSize: 14.sp,
                        ),
                      ),
                      if (_version.isNotEmpty)
                        Text(
                          'Version $_version',
                          style: TextStyle(
                            color: ColorManager.textTertiary,
                            fontSize: 12.sp,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _getInitials(String firstName, String surname) =>
      ProfileData.initials(firstName, surname);

  Widget _buildAchievementsSection(StatisticsProvider statsProvider) {
    final unlocked = statsProvider.unlockedAchievements;
    // Grow with the user's text size so two-line titles are never clipped.
    final textScale =
        (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(1.0, 1.6);
    return SizedBox(
      height: 90.h * textScale,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: allAchievements.length,
        separatorBuilder: (_, __) => SizedBox(width: 10.w),
        itemBuilder: (context, i) {
          final def = allAchievements[i];
          final isUnlocked = unlocked.contains(def.id);
          return Tooltip(
            message: isUnlocked ? def.desc : 'Locked: ${def.desc}',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              width: 72.w,
              padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 6.w),
              decoration: BoxDecoration(
                color: isUnlocked
                    ? def.color.withValues(alpha: 0.12)
                    : ColorManager.surfaceLight,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: isUnlocked
                      ? def.color.withValues(alpha: 0.4)
                      : ColorManager.divider,
                  width: 1.5,
                ),
                boxShadow: isUnlocked
                    ? [
                        BoxShadow(
                          color: def.color.withValues(alpha: 0.2),
                          blurRadius: 8,
                        )
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isUnlocked)
                    Text(
                      def.emoji,
                      style: TextStyle(fontSize: 24.sp),
                      textAlign: TextAlign.center,
                    )
                  else
                    Icon(
                      Icons.lock_outline_rounded,
                      color: ColorManager.textTertiary,
                      size: 24.sp,
                    ),
                  SizedBox(height: 4.h),
                  Text(
                    def.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isUnlocked
                          ? ColorManager.textPrimary
                          : ColorManager.textSecondary,
                      fontSize: 12.sp,
                      fontWeight: isUnlocked
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsStrip(StatisticsProvider stats) {
    DateTime? joined;
    try {
      joined = FirebaseAuth.instance.currentUser?.metadata.creationTime;
    } catch (_) {
      joined = null;
    }
    final streak = stats.currentStreak;
    Widget tile(String value, String label) => Expanded(
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 8.w),
            decoration: BoxDecoration(
              color: ColorManager.surface,
              borderRadius: BorderRadius.circular(AppRadius.tile.r),
              border: Border.all(color: ColorManager.divider),
              boxShadow: ColorManager.cardShadow,
            ),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  label,
                  style: TextStyle(
                    color: ColorManager.textSecondary,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
        );

    return Row(
      children: [
        tile(ProfileData.memberSinceLabel(joined), 'Member since'),
        SizedBox(width: 10.w),
        tile('${stats.totalWorkouts}', 'Workouts'),
        SizedBox(width: 10.w),
        tile(streak == 1 ? '1 day' : '$streak days', 'Streak'),
      ],
    );
  }

  /// Small grey label above a group of rows.
  Widget _buildDebugProSwitch(SubscriptionProvider subscription) {
    return Container(
      key: const Key('more_debug_simulate_pro'),
      padding: EdgeInsets.symmetric(vertical: 6.h),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ColorManager.divider, width: 0.8)),
      ),
      child: Row(
        children: [
          IconBadge(
            icon: Icons.bug_report_rounded,
            size: 40,
            color: ColorManager.warningText,
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Simulate Pro',
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  'Debug builds only. Unlocks Pro on this phone.',
                  style: TextStyle(
                    color: ColorManager.textTertiary,
                    fontSize: 13.sp,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            key: const Key('more_debug_simulate_pro_switch'),
            value: subscription.debugSimulatePro,
            onChanged: subscription.setDebugSimulatePro,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4.h),
      child: Text(
        title,
        style: TextStyle(
          color: ColorManager.textSecondary,
          fontSize: 13.sp,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    Key? key,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    bool isDangerous = false,
  }) {
    // A flat settings row (no card): icon, title, subtitle, chevron, with a
    // thin divider on top. Only "Delete account" is coloured.
    return InkWell(
      key: key,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 60.h),
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: ColorManager.divider, width: 0.8)),
        ),
        child: Row(
          children: [
            // Icon badge: red for delete, amber for Pro, brand blue for the
            // rest (colour means something; no rainbow of icons).
            IconBadge(
              icon: icon,
              size: 40,
              color: isDangerous
                  ? ColorManager.errorText
                  : (color == ColorManager.warningText
                      ? ColorManager.warningText
                      : ColorManager.primaryText),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isDangerous
                          ? ColorManager.errorText
                          : ColorManager.textPrimary,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: ColorManager.textTertiary,
                      fontSize: 13.sp,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: ColorManager.textTertiary,
              size: 20.sp,
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ColorManager.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SizeManager.s16.r),
        ),
        title: Text(
          'Log out',
          style: TextStyle(
            color: ColorManager.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(
            color: ColorManager.textSecondary,
            fontSize: 14.sp,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Cancel',
              style: TextStyle(color: ColorManager.textSecondary),
            ),
          ),
          _LogoutButton(parentContext: context),
        ],
      ),
    );
  }
}

class _LogoutButton extends StatefulWidget {
  final BuildContext parentContext;

  const _LogoutButton({required this.parentContext});

  @override
  State<_LogoutButton> createState() => _LogoutButtonState();
}

class _LogoutButtonState extends State<_LogoutButton> {
  bool _isLoading = false;

  Future<void> _handleLogout() async {
    if (_isLoading) return; // Prevent multiple clicks

    final parent = widget.parentContext;
    // Read the providers now: the page behind can rebuild once signed out.
    AuthProvider? auth;
    WorkoutProvider? workouts;
    ProfileProvider? profile;
    TransformationProvider? programme;
    try {
      auth = Provider.of<AuthProvider?>(parent, listen: false);
      workouts = Provider.of<WorkoutProvider?>(parent, listen: false);
      profile = Provider.of<ProfileProvider?>(parent, listen: false);
      programme = Provider.of<TransformationProvider?>(parent, listen: false);
    } catch (_) {}
    setState(() => _isLoading = true);

    // Close the confirmation dialog, then give it one beat to leave the tree
    // before the loading overlay opens on the same navigator.
    Navigator.of(context).pop();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (!parent.mounted) return;

    LoadingOverlay.show(parent, message: 'Logging out...');

    try {
      await FirebaseAuth.instance.signOut();
      // The sign-out event reaches AuthProvider a moment later. Until then
      // the router still sees the old user and sends /boarding straight
      // back to Home, which is why the first tap seemed to do nothing.
      // Clear it now, together with the last user's data in memory.
      auth?.clearState();
      workouts?.clearAllWorkouts();
      profile?.clearUserData();
      await programme?.loadTransformation();
      await HomeWidgetSync.clearForSignOut();
      // hide(null) uses the overlay's own stored context, so it still works
      // if the auth change has already rebuilt the page behind it.
      LoadingOverlay.hide(null);
      if (parent.mounted) {
        parent.go(Routes.boardingRoute);
      }
    } catch (e) {
      debugPrint('Logout failed: $e');
      LoadingOverlay.hide(null);
      if (parent.mounted) {
        ScaffoldMessenger.of(parent).showSnackBar(
          SnackBar(
            content: const Text('Could not log out. Please try again.', style: TextStyle(color: Colors.white)),
            backgroundColor: ColorManager.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: _isLoading ? null : _handleLogout,
      style: ElevatedButton.styleFrom(
        backgroundColor: ColorManager.error,
        disabledBackgroundColor: ColorManager.error.withValues(alpha: 0.6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SizeManager.s8.r),
        ),
      ),
      child: _isLoading
          ? SizedBox(
              height: 16.h,
              width: 16.w,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(ColorManager.textPrimary),
              ),
            )
          : Text(
              'Log out',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
    );
  }
}
