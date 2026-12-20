import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/services/pdf_guide_service.dart';
import 'package:fitness_app/utils/app_feedback.dart';
import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Pro screen: **My Plan Blueprint** — enter/confirm your current stats and
/// conditions, see live calorie & macro targets, and generate an offline PDF
/// workout & diet blueprint.
class ProPdfGuidesPage extends StatefulWidget {
  const ProPdfGuidesPage({super.key});

  @override
  State<ProPdfGuidesPage> createState() => _ProPdfGuidesPageState();
}

class _ProPdfGuidesPageState extends State<ProPdfGuidesPage> {
  static const List<String> _activities = [
    'Sedentary',
    'Light',
    'Moderate',
    'Very active',
  ];
  static const List<String> _conditionOptions = [
    'Knee friendly',
    'Lower back care',
    'Shoulder care',
    'Beginner pace',
  ];

  final _nameCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();

  bool _initializedFromProfile = false;
  bool _homeEdition = false;
  String _gender = 'male';
  String _activity = 'Moderate';
  int _daysPerWeek = 4;
  final Set<String> _selectedConditions = {};
  GuideGoal? _generatingGoal;

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_onInputChanged);
    _weightCtrl.addListener(_onInputChanged);
    _heightCtrl.addListener(_onInputChanged);
    _ageCtrl.addListener(_onInputChanged);
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_onInputChanged);
    _weightCtrl.removeListener(_onInputChanged);
    _heightCtrl.removeListener(_onInputChanged);
    _ageCtrl.removeListener(_onInputChanged);
    _nameCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  void _initFromProfileOnce(Map<String, dynamic> profile) {
    if (_initializedFromProfile) return;
    _initializedFromProfile = true;

    final firstName = (profile['first name'] ?? profile['name'] ?? '')
        .toString()
        .trim();
    _nameCtrl.text = firstName;

    final weight = (profile['weight'] as num?)?.toDouble() ?? 70.0;
    _weightCtrl.text = weight > 20 ? weight.round().toString() : '70';

    final height = (profile['height'] as num?)?.toDouble() ?? 175.0;
    _heightCtrl.text = height > 100 ? height.round().toString() : '175';

    final age = (profile['age'] as num?)?.toInt() ?? 26;
    _ageCtrl.text = age > 12 ? age.toString() : '26';

    final g = (profile['gender'] ?? 'male').toString().toLowerCase();
    _gender = g.startsWith('f') ? 'female' : 'male';

    final a = (profile['activity'] ?? 'MODERATE').toString().toUpperCase();
    if (a.contains('SEDENT') || a.contains('LOW')) {
      _activity = 'Sedentary';
    } else if (a.contains('LIGHT')) {
      _activity = 'Light';
    } else if (a.contains('VERY') || a.contains('EXTRA') || a.contains('HIGH')) {
      _activity = 'Very active';
    } else {
      _activity = 'Moderate';
    }
  }

  Map<String, dynamic> _liveUserData() {
    return {
      'first name': _nameCtrl.text.trim(),
      'weight': double.tryParse(_weightCtrl.text.trim()) ?? 70.0,
      'height': double.tryParse(_heightCtrl.text.trim()) ?? 175.0,
      'age': int.tryParse(_ageCtrl.text.trim()) ?? 26,
      'gender': _gender,
      'activity': _activity,
    };
  }

  static IconData _iconFor(GuideGoal goal) => switch (goal) {
        GuideGoal.weightLoss => Icons.local_fire_department_rounded,
        GuideGoal.weightGain => Icons.trending_up_rounded,
        GuideGoal.leanMuscle => Icons.fitness_center_rounded,
        GuideGoal.strength => Icons.bolt_rounded,
      };

  static Color _colorFor(GuideGoal goal) => switch (goal) {
        GuideGoal.weightLoss => ColorManager.calorieText,
        GuideGoal.weightGain => ColorManager.primaryText,
        GuideGoal.leanMuscle => ColorManager.successText,
        GuideGoal.strength => ColorManager.warningText,
      };

  Future<void> _downloadGuide(GuideGoal goal, bool isPro) async {
    Haptics.light();
    if (!isPro) {
      context.push(Routes.premiumScreen);
      return;
    }
    if (_generatingGoal != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _generatingGoal = goal);
    try {
      await PdfGuideService.shareGuidePdf(
        goal: goal,
        userData: _liveUserData(),
        homeWorkout: _homeEdition,
        daysPerWeekOverride: _daysPerWeek,
        conditions: _selectedConditions.toList(),
      );
    } catch (_) {
      if (mounted) {
        AppFeedback.info(
          context,
          'Could not generate your blueprint PDF right now. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _generatingGoal = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    HomeProvider? home;
    SubscriptionProvider? sub;
    try {
      home = Provider.of<HomeProvider?>(context);
    } on ProviderNotFoundException {
      home = null;
    }
    try {
      sub = Provider.of<SubscriptionProvider?>(context);
    } on ProviderNotFoundException {
      sub = null;
    }
    _initFromProfileOnce(home?.userData ?? const <String, dynamic>{});
    final userData = _liveUserData();
    final isPro = sub?.isPremium ?? false;

    return Scaffold(
      appBar: AppBar(
        iconTheme: IconThemeData(color: ColorManager.textPrimary),
        title: Text(
          'My Plan Blueprint',
          style: TextStyle(
            color: ColorManager.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 28.h),
        children: [
          // Hook subtitle
          Text(
            'Your weight. Your macros. Your printable gym & diet plan.',
            style: TextStyle(
              color: ColorManager.textSecondary,
              fontSize: 13.5.sp,
            ),
          ),
          SizedBox(height: 12.h),

          // Live editable stats & conditions card
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: ColorManager.surface,
              borderRadius: BorderRadius.circular(AppRadius.card.r),
              border: Border.all(color: ColorManager.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your current details',
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 10.h),
                Row(
                  children: [
                    Expanded(
                      child: _numberField(
                        key: const Key('blueprint_weight_input'),
                        controller: _weightCtrl,
                        label: 'Weight (kg)',
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: _numberField(
                        key: const Key('blueprint_height_input'),
                        controller: _heightCtrl,
                        label: 'Height (cm)',
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: _numberField(
                        key: const Key('blueprint_age_input'),
                        controller: _ageCtrl,
                        label: 'Age',
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Text(
                  'Gender & activity',
                  style: TextStyle(
                    color: ColorManager.textSecondary,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    _selectChip(
                      label: 'Male',
                      selected: _gender == 'male',
                      onTap: () => setState(() => _gender = 'male'),
                    ),
                    _selectChip(
                      label: 'Female',
                      selected: _gender == 'female',
                      onTap: () => setState(() => _gender = 'female'),
                    ),
                    for (final a in _activities)
                      _selectChip(
                        key: Key('blueprint_activity_$a'),
                        label: a,
                        selected: _activity == a,
                        onTap: () => setState(() => _activity = a),
                      ),
                  ],
                ),
                SizedBox(height: 12.h),
                Text(
                  'Training days & setup',
                  style: TextStyle(
                    color: ColorManager.textSecondary,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    for (final d in [3, 4, 5, 6])
                      _selectChip(
                        key: Key('blueprint_days_$d'),
                        label: '$d days',
                        selected: _daysPerWeek == d,
                        onTap: () => setState(() => _daysPerWeek = d),
                      ),
                    _selectChip(
                      key: const Key('pdf_mode_gym'),
                      label: 'Gym',
                      selected: !_homeEdition,
                      onTap: () => setState(() => _homeEdition = false),
                    ),
                    _selectChip(
                      key: const Key('pdf_mode_home'),
                      label: 'Home',
                      selected: _homeEdition,
                      onTap: () => setState(() => _homeEdition = true),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Text(
                  'Active conditions (adds tailored safety notes)',
                  style: TextStyle(
                    color: ColorManager.textSecondary,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    for (final cond in _conditionOptions)
                      _selectChip(
                        key: Key('blueprint_condition_$cond'),
                        label: cond,
                        selected: _selectedConditions.contains(cond),
                        onTap: () {
                          setState(() {
                            if (_selectedConditions.contains(cond)) {
                              _selectedConditions.remove(cond);
                            } else {
                              _selectedConditions.add(cond);
                            }
                          });
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),

          for (final goal in GuideGoal.values) ...[
            _GuideCard(
              goal: goal,
              targets: PdfGuideTargets.calculate(goal: goal, userData: userData),
              daysPerWeek: _daysPerWeek,
              icon: _iconFor(goal),
              accent: _colorFor(goal),
              isPro: isPro,
              isGenerating: _generatingGoal == goal,
              busyAny: _generatingGoal != null,
              onDownload: () => _downloadGuide(goal, isPro),
            ),
            SizedBox(height: 12.h),
          ],
          SizedBox(height: 4.h),
          Text(
            'Calculated live & generated offline. Save to Files, print, or keep at the gym.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ColorManager.textTertiary,
              fontSize: 12.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberField({
    required Key key,
    required TextEditingController controller,
    required String label,
  }) {
    return TextField(
      key: key,
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: TextStyle(
        color: ColorManager.textPrimary,
        fontSize: 14.sp,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: ColorManager.textTertiary,
          fontSize: 11.5.sp,
        ),
        isDense: true,
        filled: true,
        fillColor: ColorManager.background,
        contentPadding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: BorderSide(color: ColorManager.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: BorderSide(color: ColorManager.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: BorderSide(color: ColorManager.primary),
        ),
      ),
    );
  }

  Widget _selectChip({
    Key? key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        Haptics.light();
        onTap();
      },
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: ColorManager.primary,
      backgroundColor: ColorManager.background,
      side: BorderSide(
        color: selected ? ColorManager.primary : ColorManager.divider,
      ),
      labelStyle: TextStyle(
        color: selected ? ColorManager.onMint : ColorManager.textSecondary,
        fontSize: 11.5.sp,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.goal,
    required this.targets,
    required this.daysPerWeek,
    required this.icon,
    required this.accent,
    required this.isPro,
    required this.isGenerating,
    required this.busyAny,
    required this.onDownload,
  });

  final GuideGoal goal;
  final PdfGuideTargets targets;
  final int daysPerWeek;
  final IconData icon;
  final Color accent;
  final bool isPro;
  final bool isGenerating;
  final bool busyAny;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: accent, size: 22.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: TextStyle(
                        color: ColorManager.textPrimary,
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      goal.subtitle,
                      style: TextStyle(
                        color: ColorManager.textSecondary,
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: [
              _chip('${targets.calories} kcal/day', accent),
              _chip('${targets.proteinGrams}g P', ColorManager.primaryText),
              _chip('${targets.carbsGrams}g C', ColorManager.warningText),
              _chip('${targets.fatGrams}g F', ColorManager.successText),
              _chip('$daysPerWeek days/wk', ColorManager.textSecondary),
            ],
          ),
          SizedBox(height: 12.h),
          SizedBox(
            width: double.infinity,
            height: 42.h,
            child: ElevatedButton.icon(
              key: Key('download_pdf_${goal.id}'),
              onPressed: busyAny ? null : onDownload,
              icon: isGenerating
                  ? SizedBox(
                      width: 16.w,
                      height: 16.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      isPro ? Icons.download_rounded : Icons.lock_outline_rounded,
                      size: 18.sp,
                    ),
              label: Text(
                isGenerating
                    ? 'Generating blueprint...'
                    : (isPro ? 'Generate My Blueprint PDF' : 'Unlock My Blueprint'),
                style: TextStyle(
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isPro ? ColorManager.primary : ColorManager.surfaceDark,
                foregroundColor: isPro ? ColorManager.onMint : ColorManager.textPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button.r),
                  side: isPro
                      ? BorderSide.none
                      : BorderSide(color: ColorManager.divider),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: ColorManager.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.sp,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
