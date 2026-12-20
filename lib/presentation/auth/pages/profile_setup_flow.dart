import 'package:fitness_app/presentation/auth/pages/plan_ready_screen.dart';
import 'package:fitness_app/presentation/auth/providers/auth_provider.dart';
import 'package:fitness_app/presentation/auth/widgets/ruler_picker.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/widgets/activity_level_options.dart';
import 'package:fitness_app/utils/haptics.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/managers/string_manager.dart';
import 'package:fitness_app/utils/report_error.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/utils/units.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// New-user details, one question per screen:
/// name → gender → age → height → weight → goal → activity,
/// then a short "Building your plan" moment and the plan-ready screen.
///
/// Saves exactly the same fields and values as the old one-page form
/// (gender Male/Female, goal LOSE/MAINTAIN/GAIN, activity LOW…VERY HIGH,
/// height in cm, weight in kg).
class ProfileSetupFlow extends StatefulWidget {
  const ProfileSetupFlow({
    super.key,
    this.dryRun = false,
    this.embedded = false,
    this.onSave,
  });

  /// Debug test run on an existing account: nothing is saved, the plan is
  /// worked out in memory only, then the normal plan-ready screen opens.
  final bool dryRun;

  /// Shown inside AuthPage (Google sign-up, the debug hook) rather than as
  /// its own page. AuthPage swaps its content when the profile is saved,
  /// so it must keep this flow on screen until "Your plan is ready" opens.
  final bool embedded;

  /// Replaces the real save (tests). Return normally on success, throw on
  /// failure.
  final Future<void> Function(ProfileAnswers answers)? onSave;

  static const int stepCount = 7;

  /// Debug hook state: the after-sign-in test run happens once per app run.
  static bool debugTestRunDone = false;

  /// True from "Build my plan" until shortly after the plan-ready screen
  /// opens, only for an [embedded] flow. Saving marks the profile complete,
  /// and AuthPage would otherwise swap this flow for the dashboard before
  /// the plan-ready screen is shown.
  static bool finishing = false;

  /// The [dryRun] of the flow that is finishing, so AuthPage rebuilds it
  /// with the same settings (and Flutter keeps its state).
  static bool finishingDryRun = false;

  @override
  State<ProfileSetupFlow> createState() => _ProfileSetupFlowState();
}

/// Everything the flow collects (height in cm, weight in kg).
class ProfileAnswers {
  ProfileAnswers({
    required this.name,
    required this.surname,
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.activity,
  });

  final String name;
  final String surname;
  final String gender;
  final int age;
  final double heightCm;
  final double weightKg;
  final String goal;
  final String activity;
}

class _ProfileSetupFlowState extends State<ProfileSetupFlow> {
  final PageController _pages = PageController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _surname = TextEditingController();
  final FocusNode _surnameFocus = FocusNode();
  late final FixedExtentScrollController _ageWheel;

  int _step = 0;
  String? _gender;
  int _age = 25;
  double _heightCm = 170;
  double _weightKg = 70;
  String? _goal;
  String? _activity;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
    _prefillFromProfile();
    _ageWheel = FixedExtentScrollController(initialItem: _age - 13);
  }

  /// A returning account (or the debug test run) starts from its saved
  /// answers instead of the defaults.
  void _prefillFromProfile() {
    try {
      final data = Provider.of<HomeProvider>(context, listen: false).userData;
      final n = data['first name']?.toString() ?? '';
      if (n.isNotEmpty) _name.text = n;
      final s = data['surname']?.toString() ?? '';
      if (s.isNotEmpty) _surname.text = s;
      final g = data['gender']?.toString();
      if (g == StringsManager.genderManHint || g == StringsManager.genderWomanHint) {
        _gender = g;
      }
      final a = (data['age'] as num?)?.toInt() ?? 0;
      if (a >= 13 && a <= 100) _age = a;
      final h = (data['height'] as num?)?.toDouble() ?? 0;
      if (h >= 120 && h <= 230) _heightCm = h.roundToDouble();
      final w = (data['weight'] as num?)?.toDouble() ?? 0;
      if (w >= 30 && w <= 200) _weightKg = (w * 2).round() / 2;
      final goal = data['goal']?.toString();
      if ([StringsManager.lose, StringsManager.maintain, StringsManager.gain]
          .contains(goal)) {
        _goal = goal;
      }
      final act = data['activity']?.toString();
      if (activityLevelOptions.any((o) => o.$1 == act)) _activity = act;
    } catch (_) {
      // No HomeProvider (tests) or no data yet: keep the defaults.
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    _surname.dispose();
    _surnameFocus.dispose();
    _ageWheel.dispose();
    super.dispose();
  }

  // ---- Navigation ---------------------------------------------------------

  bool get _canContinue => switch (_step) {
        0 => _name.text.trim().isNotEmpty,
        1 => _gender != null,
        5 => _goal != null,
        6 => _activity != null,
        _ => true,
      };

  void _goTo(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
    _pages.animateToPage(
      step,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  void _next() {
    if (!_canContinue || _saving) return;
    Haptics.light();
    if (_step < ProfileSetupFlow.stepCount - 1) {
      _goTo(_step + 1);
    } else {
      _finish();
    }
  }

  void _back() {
    if (_saving) return;
    if (_step > 0) {
      _goTo(_step - 1);
    } else if (widget.dryRun) {
      // Leaving the debug test run: back to the app as normal.
      ProfileSetupFlow.debugTestRunDone = true;
      context.go(Routes.mainRoute);
    }
  }

  /// Single-choice steps move on by themselves after a short beat.
  void _pickThenAdvance(VoidCallback pick) {
    Haptics.light();
    setState(pick);
    final at = _step;
    Future.delayed(const Duration(milliseconds: 260), () {
      if (mounted && _step == at) _next();
    });
  }

  // ---- Save -----------------------------------------------------------------

  ProfileAnswers get _answers => ProfileAnswers(
        name: _name.text.trim(),
        surname: _surname.text.trim(),
        gender: _gender!,
        age: _age,
        heightCm: _heightCm,
        weightKg: _weightKg,
        goal: _goal!,
        activity: _activity!,
      );

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    final dryRun = widget.dryRun; // fixed for this run, even if rebuilt
    if (widget.embedded) {
      ProfileSetupFlow.finishingDryRun = dryRun;
      ProfileSetupFlow.finishing = true;
    }
    final answers = _answers;
    try {
      // The "Building your plan" moment shows for at least ~1.5 s.
      final results = await Future.wait([
        _save(answers, dryRun: dryRun),
        Future<double?>.delayed(const Duration(milliseconds: 1500), () => null),
      ]);
      final calories = results.first ?? 0;
      if (!mounted) {
        ProfileSetupFlow.finishing = false;
        return;
      }
      // Done once this run, saved or dry run: the debug hook won't repeat.
      ProfileSetupFlow.debugTestRunDone = true;
      context.go(
        Routes.planReadyRoute,
        extra: PlanReadyArgs(
          name: answers.name,
          goal: answers.goal,
          calories: calories,
        ),
      );
      // Clear only after the plan-ready screen has replaced AuthPage, so the
      // dashboard never flashes in during the page change.
      if (widget.embedded) {
        Future.delayed(const Duration(seconds: 1),
            () => ProfileSetupFlow.finishing = false);
      }
    } catch (e) {
      ProfileSetupFlow.finishing = false;
      reportError(e);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: const Text(
              "Couldn't save your details. Check your connection and try again.",
              style: TextStyle(color: Colors.white)),
          backgroundColor: ColorManager.error,
        ));
    }
  }

  /// Saves the profile (same maths and fields as the old form) and returns
  /// the daily calorie target.
  Future<double?> _save(ProfileAnswers a, {required bool dryRun}) async {
    if (widget.onSave != null) {
      await widget.onSave!(a);
      return 2000;
    }
    final home = Provider.of<HomeProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    if (dryRun) {
      // Work the plan out without touching the saved profile or the
      // numbers the app is showing.
      final keepBasic = home.basicBMR;
      final keepBmr = home.usersBMR;
      final keepGoal = home.userBMRwithGoal;
      final keepBmi = home.usersBMI;
      final calories = await home.getUsersBMR(
        gender: a.gender,
        weight: a.weightKg,
        height: a.heightCm,
        age: a.age,
        activity: a.activity,
        goal: a.goal,
      );
      home
        ..basicBMR = keepBasic
        ..usersBMR = keepBmr
        ..userBMRwithGoal = keepGoal
        ..usersBMI = keepBmi;
      return calories;
    }

    await home.getUsersBMR(
      gender: a.gender,
      weight: a.weightKg,
      height: a.heightCm,
      age: a.age,
      activity: a.activity,
      goal: a.goal,
    );
    await home.getUsersBMI(height: a.heightCm, weight: a.weightKg);
    if (!mounted) return null;
    await auth.addUserData(
      email: auth.user?.email ?? '',
      name: a.name,
      surname: a.surname,
      age: a.age,
      context: context,
      gender: a.gender,
      height: a.heightCm,
      weight: a.weightKg,
      activity: a.activity,
      bmr: home.userBMRwithGoal,
      goal: a.goal,
      bmi: home.usersBMI,
      showOverlay: false,
    );
    final uid = auth.currentUserId;
    if (uid != null) await AuthProvider.setCachedOnboardingStatus(uid, true);
    return home.userBMRwithGoal;
  }

  // ---- Layout ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _saving ? const _BuildingPlan() : _questions(),
          ),
        ),
      ),
    );
  }

  Widget _questions() {
    final isLast = _step == ProfileSetupFlow.stepCount - 1;
    return Column(
      key: const ValueKey('questions'),
      children: [
        _topBar(),
        Expanded(
          child: PageView(
            key: const Key('profile_setup_pages'),
            controller: _pages,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _nameStep(),
              _genderStep(),
              _ageStep(),
              _heightStep(),
              _weightStep(),
              _goalStep(),
              _activityStep(),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 16.h),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _canContinue ? 1 : 0.45,
            child: SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton(
                key: const Key('profile_setup_continue'),
                onPressed: _canContinue ? _next : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorManager.primary,
                  disabledBackgroundColor: ColorManager.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button.r),
                  ),
                ),
                child: Text(
                  isLast ? 'Build my plan' : 'Continue',
                  style: TextStyle(
                    color: ColorManager.onMint,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _topBar() {
    final progress = (_step + 1) / ProfileSetupFlow.stepCount;
    return Padding(
      padding: EdgeInsets.fromLTRB(8.w, 4.h, 20.w, 8.h),
      child: Row(
        children: [
          IconButton(
            key: const Key('profile_setup_back'),
            onPressed: (_step > 0 || widget.dryRun) ? _back : null,
            icon: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: (_step > 0 || widget.dryRun) ? 1 : 0,
              child: Icon(Icons.arrow_back_rounded,
                  color: ColorManager.textPrimary, size: 24.sp),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4.r),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress),
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => LinearProgressIndicator(
                  key: const Key('profile_setup_progress'),
                  value: v,
                  minHeight: 6.h,
                  backgroundColor: ColorManager.divider,
                  valueColor: AlwaysStoppedAnimation(ColorManager.primary),
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Text(
            '${_step + 1} of ${ProfileSetupFlow.stepCount}',
            key: const Key('profile_setup_step_label'),
            style: TextStyle(color: ColorManager.textTertiary, fontSize: 12.sp),
          ),
        ],
      ),
    );
  }

  /// Title, one "why we ask" line, then the answer area. Fades and slides
  /// up when the page comes in.
  Widget _page({
    required String title,
    required String why,
    required Widget child,
    bool scroll = false,
  }) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: ColorManager.textPrimary,
            fontSize: 20.sp,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          why,
          style: TextStyle(color: ColorManager.textSecondary, fontSize: 13.sp),
        ),
        SizedBox(height: 20.h),
        if (scroll) child else Expanded(child: child),
      ],
    );
    return _Entrance(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        child: scroll ? SingleChildScrollView(child: body) : body,
      ),
    );
  }

  // ---- Steps ----------------------------------------------------------------

  Widget _nameStep() => _page(
        title: "What's your name?",
        why: 'So your plan and reminders feel like yours.',
        scroll: true,
        child: Column(
          children: [
            _textField(
              key: const Key('profile_setup_name'),
              controller: _name,
              hint: 'First name',
              action: TextInputAction.next,
              onSubmitted: (_) => _surnameFocus.requestFocus(),
            ),
            SizedBox(height: 12.h),
            _textField(
              key: const Key('profile_setup_surname'),
              controller: _surname,
              focusNode: _surnameFocus,
              hint: 'Last name (optional)',
              action: TextInputAction.done,
              onSubmitted: (_) => _next(),
            ),
          ],
        ),
      );

  Widget _textField({
    required Key key,
    required TextEditingController controller,
    required String hint,
    required TextInputAction action,
    FocusNode? focusNode,
    ValueChanged<String>? onSubmitted,
  }) {
    return TextField(
      key: key,
      controller: controller,
      focusNode: focusNode,
      textCapitalization: TextCapitalization.words,
      textInputAction: action,
      onSubmitted: onSubmitted,
      inputFormatters: [LengthLimitingTextInputFormatter(40)],
      style: TextStyle(color: ColorManager.textPrimary, fontSize: 16.sp),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: ColorManager.textTertiary, fontSize: 14.sp),
        filled: true,
        fillColor: ColorManager.surface,
        contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile.r),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile.r),
          borderSide: BorderSide(color: ColorManager.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _genderStep() => _page(
        title: "What's your gender?",
        why: 'Men and women burn calories at different rates.',
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _bigChoice(
                key: const Key('profile_setup_gender_male'),
                icon: Icons.male_rounded,
                label: 'Male',
                selected: _gender == StringsManager.genderManHint,
                onTap: () => _pickThenAdvance(
                    () => _gender = StringsManager.genderManHint),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _bigChoice(
                key: const Key('profile_setup_gender_female'),
                icon: Icons.female_rounded,
                label: 'Female',
                selected: _gender == StringsManager.genderWomanHint,
                onTap: () => _pickThenAdvance(
                    () => _gender = StringsManager.genderWomanHint),
              ),
            ),
          ],
        ),
      );

  Widget _bigChoice({
    required Key key,
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return AnimatedScale(
      scale: selected ? 1.02 : 1,
      duration: const Duration(milliseconds: 180),
      child: Material(
        color: selected ? ColorManager.primarySoft : ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        child: InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.tile.r),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 96.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.tile.r),
              border: Border.all(
                color: selected ? ColorManager.primary : ColorManager.divider,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 32.sp,
                    color: selected
                        ? ColorManager.primaryText
                        : ColorManager.textSecondary),
                SizedBox(height: 6.h),
                Text(
                  label,
                  style: TextStyle(
                    color: ColorManager.textPrimary,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ageStep() => _page(
        title: 'How old are you?',
        why: 'Your age changes how many calories you need.',
        child: Center(
          child: SizedBox(
            height: 220.h,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Highlight band behind the chosen age.
                Container(
                  height: 52.h,
                  decoration: BoxDecoration(
                    color: ColorManager.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadius.tile.r),
                  ),
                ),
                ListWheelScrollView.useDelegate(
                  key: const Key('profile_setup_age_wheel'),
                  controller: _ageWheel,
                  itemExtent: 52.h,
                  diameterRatio: 1.6,
                  perspective: 0.004,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) {
                    HapticFeedback.selectionClick().catchError((_) {});
                    setState(() => _age = 13 + i);
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 100 - 13 + 1,
                    builder: (context, i) {
                      final age = 13 + i;
                      final on = age == _age;
                      return Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 150),
                          style: TextStyle(
                            color: on
                                ? ColorManager.textPrimary
                                : ColorManager.textTertiary,
                            fontSize: on ? 32.sp : 18.sp,
                            fontWeight: on ? FontWeight.w800 : FontWeight.w500,
                          ),
                          child: Text('$age'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _unitsToggle() => ValueListenableBuilder<bool>(
        valueListenable: Units.useLbNotifier,
        builder: (context, imperial, _) => Center(
          child: SegmentedButton<bool>(
            key: const Key('profile_setup_units'),
            segments: const [
              ButtonSegment(value: false, label: Text('kg · cm')),
              ButtonSegment(value: true, label: Text('lb · ft')),
            ],
            selected: {imperial},
            showSelectedIcon: false,
            onSelectionChanged: (s) => Units.setImperial(s.first),
          ),
        ),
      );

  Widget _heightStep() => _page(
        title: 'How tall are you?',
        why: 'Used with your weight to set your calories.',
        child: ValueListenableBuilder<bool>(
          valueListenable: Units.useLbNotifier,
          builder: (context, imperial, _) {
            // 140–210 cm maps to a 45–100% tall figure.
            final t = ((_heightCm - 140) / 70).clamp(0.0, 1.0);
            final inches = (_heightCm / Units.cmPerInch).round();
            return Column(
              children: [
                _unitsToggle(),
                SizedBox(height: 12.h),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: AnimatedContainer(
                            key: const Key('profile_setup_height_figure'),
                            duration: const Duration(milliseconds: 140),
                            curve: Curves.easeOut,
                            height: 72.h + 78.h * t,
                            child: FittedBox(
                              fit: BoxFit.fitHeight,
                              child: Icon(Icons.accessibility_new_rounded,
                                  color: ColorManager.primaryText),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: _bigValue(
                            key: const Key('profile_setup_height_value'),
                            value: imperial
                                ? "${inches ~/ 12}'${inches % 12}\""
                                : '${_heightCm.round()}',
                            unit: imperial ? '' : 'cm',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),
                imperial
                    ? RulerPicker(
                        key: const ValueKey('height_in'),
                        min: 48,
                        max: 90,
                        step: 1,
                        majorEvery: 12,
                        value: inches.toDouble(),
                        labelFor: (v) => "${v.round() ~/ 12}'0\"",
                        onChanged: (v) =>
                            setState(() => _heightCm = v * Units.cmPerInch),
                      )
                    : RulerPicker(
                        key: const ValueKey('height_cm'),
                        min: 120,
                        max: 230,
                        step: 1,
                        majorEvery: 10,
                        value: _heightCm,
                        labelFor: (v) => '${v.round()}',
                        onChanged: (v) => setState(() => _heightCm = v),
                      ),
                SizedBox(height: 8.h),
              ],
            );
          },
        ),
      );

  Widget _weightStep() => _page(
        title: 'What do you weigh?',
        why: 'Sets your daily calories and tracks your progress.',
        child: ValueListenableBuilder<bool>(
          valueListenable: Units.useLbNotifier,
          builder: (context, imperial, _) {
            final lb = (_weightKg / Units.kgPerLb).round();
            final kgText = _weightKg % 1 == 0
                ? _weightKg.toStringAsFixed(0)
                : _weightKg.toStringAsFixed(1);
            return Column(
              children: [
                _unitsToggle(),
                const Spacer(),
                _bigValue(
                  key: const Key('profile_setup_weight_value'),
                  value: imperial ? '$lb' : kgText,
                  unit: imperial ? 'lb' : 'kg',
                ),
                const Spacer(),
                imperial
                    ? RulerPicker(
                        key: const ValueKey('weight_lb'),
                        min: 66,
                        max: 440,
                        step: 1,
                        majorEvery: 10,
                        value: lb.toDouble(),
                        labelFor: (v) => '${v.round()}',
                        onChanged: (v) =>
                            setState(() => _weightKg = v * Units.kgPerLb),
                      )
                    : RulerPicker(
                        key: const ValueKey('weight_kg'),
                        min: 30,
                        max: 200,
                        step: 0.5,
                        majorEvery: 10,
                        value: _weightKg,
                        labelFor: (v) => '${v.round()}',
                        onChanged: (v) => setState(() => _weightKg = v),
                      ),
                SizedBox(height: 8.h),
              ],
            );
          },
        ),
      );

  Widget _bigValue({required Key key, required String value, required String unit}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          key: key,
          style: TextStyle(
            color: ColorManager.textPrimary,
            fontSize: 40.sp,
            fontWeight: FontWeight.w800,
            height: 1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (unit.isNotEmpty) ...[
          SizedBox(width: 6.w),
          Text(unit,
              style: TextStyle(
                  color: ColorManager.textSecondary,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600)),
        ],
      ],
    );
  }

  Widget _goalStep() => _page(
        title: "What's your goal?",
        why: 'We set your calories and workouts around it.',
        scroll: true,
        child: Column(
          children: [
            for (final g in const [
              (StringsManager.lose, Icons.local_fire_department_rounded,
                  'Lose weight', 'Burn fat and keep your muscle'),
              (StringsManager.maintain, Icons.balance_rounded,
                  'Stay in shape', 'Keep your weight and get fitter'),
              (StringsManager.gain, Icons.fitness_center_rounded,
                  'Build muscle', 'Gain size and strength'),
            ])
              _optionCard(
                key: Key('profile_setup_goal_${g.$1}'),
                icon: g.$2,
                title: g.$3,
                subtitle: g.$4,
                selected: _goal == g.$1,
                onTap: () => _pickThenAdvance(() => _goal = g.$1),
              ),
          ],
        ),
      );

  static const Map<String, String> _activityTitles = {
    StringsManager.activityLowHint: 'Not very active',
    StringsManager.activityLightHint: 'Lightly active',
    StringsManager.activityModerateHint: 'Active',
    StringsManager.activityHighHint: 'Very active',
    StringsManager.activityVeryHighHint: 'Extremely active',
  };

  Widget _activityStep() => _page(
        title: 'How active are you?',
        why: 'Outside the gym too: work, walking, sport.',
        scroll: true,
        child: Column(
          children: [
            for (final o in activityLevelOptions)
              _optionCard(
                key: Key('profile_setup_activity_${o.$1}'),
                icon: switch (o.$1) {
                  StringsManager.activityLowHint => Icons.weekend_rounded,
                  StringsManager.activityLightHint => Icons.directions_walk_rounded,
                  StringsManager.activityModerateHint => Icons.directions_run_rounded,
                  StringsManager.activityHighHint => Icons.sports_gymnastics_rounded,
                  _ => Icons.bolt_rounded,
                },
                title: _activityTitles[o.$1] ?? o.$1,
                subtitle: o.$2,
                selected: _activity == o.$1,
                // Last step: pick only; "Build my plan" finishes.
                onTap: () {
                  Haptics.light();
                  setState(() => _activity = o.$1);
                },
              ),
          ],
        ),
      );

  Widget _optionCard({
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Material(
        color: selected ? ColorManager.primarySoft : ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile.r),
        child: InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.tile.r),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 11.h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.tile.r),
              border: Border.all(
                color: selected ? ColorManager.primary : ColorManager.divider,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(icon,
                    size: 20.sp,
                    color: selected
                        ? ColorManager.primaryText
                        : ColorManager.textSecondary),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              color: ColorManager.textPrimary,
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700)),
                      SizedBox(height: 2.h),
                      Text(subtitle,
                          style: TextStyle(
                              color: ColorManager.textSecondary,
                              fontSize: 12.sp)),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: selected
                      ? Icon(Icons.check_circle_rounded,
                          key: const ValueKey('on'),
                          color: ColorManager.primaryText,
                          size: 20.sp)
                      : SizedBox(key: const ValueKey('off'), width: 20.sp),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fade + slide up when a step first appears.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 24 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// "Building your plan": a filling ring and three lines ticking in turn.
class _BuildingPlan extends StatelessWidget {
  const _BuildingPlan();

  static const _lines = [
    'Working out your daily calories',
    'Matching workouts to your goal',
    'Setting up your first week',
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('profile_setup_building'),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1400),
          curve: Curves.easeInOut,
          builder: (context, t, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 80.w,
                height: 80.w,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: t,
                        strokeWidth: 6,
                        backgroundColor: ColorManager.divider,
                        valueColor: AlwaysStoppedAnimation(ColorManager.primary),
                      ),
                    ),
                    Text('${(t * 100).round()}%',
                        style: TextStyle(
                            color: ColorManager.textPrimary,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              SizedBox(height: 24.h),
              Text('Building your plan',
                  style: TextStyle(
                      color: ColorManager.textPrimary,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w800)),
              SizedBox(height: 20.h),
              for (var i = 0; i < _lines.length; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: t > i / _lines.length ? 1 : 0.3,
                    child: Row(
                      children: [
                        Icon(
                          t > (i + 1) / _lines.length
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 18.sp,
                          color: t > (i + 1) / _lines.length
                              ? ColorManager.successText
                              : ColorManager.textTertiary,
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(_lines[i],
                              style: TextStyle(
                                  color: ColorManager.textSecondary,
                                  fontSize: 13.sp)),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
