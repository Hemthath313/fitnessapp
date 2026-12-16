import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:fitness_app/presentation/widgets/activity_level_options.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/string_manager.dart';
import 'package:fitness_app/utils/managers/style_manager.dart';
import 'package:fitness_app/utils/managers/value_manager.dart';
import 'package:fitness_app/utils/widgets/text_field_widget.dart';
import 'package:fitness_app/utils/units.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

// ignore: must_be_immutable
class AddDataWidgets extends StatelessWidget {
  AddDataWidgets({
    super.key,
    required this.ageController,
    required this.heightController,
    required this.weightController,
    required this.onChangedGender,
    required this.valueGender,
    required this.valueActivity,
    required this.onChangedActivity,
    required this.nameController,
    required this.surnameController,
    required this.onChangedGoal,
    required this.valueGoal,
  });

  final TextEditingController ageController;
  final TextEditingController heightController;
  final TextEditingController weightController;
  final TextEditingController surnameController;
  final TextEditingController nameController;

  Object? valueGender;
  void Function(Object?)? onChangedGender;
  Object? valueActivity;
  void Function(Object?)? onChangedActivity;
  Object? valueGoal;
  void Function(Object?)? onChangedGoal;

  Widget _sectionHeader(String text) {
    return Padding(
      padding: EdgeInsets.fromLTRB(28.w, 12.h, 28.w, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            color: ColorManager.primaryText,
            fontSize: 12.sp,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> addDataList = [
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
        child: TextFieldWidget(
          controller: nameController,
          labelHint: StringsManager.nameHint,
          obscureText: false,
          keyboardType: TextInputType.text,
        ),
      ),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
        child: TextFieldWidget(
          controller: surnameController,
          labelHint: StringsManager.surnameHint,
          obscureText: false,
          keyboardType: TextInputType.text,
        ),
      ),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
        child: TextFieldWidget(
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
          ],
          controller: ageController,
          labelHint: StringsManager.ageHint,
          obscureText: false,
          keyboardType: TextInputType.number,
        ),
      ),
      // Units first, so height and weight are typed the way people know them.
      // The app-wide units setting (Settings → Units); first launch picks it
      // from the phone's region.
      ValueListenableBuilder<bool>(
        valueListenable: Units.useLbNotifier,
        builder: (context, imperial, _) => Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<bool>(
                key: const Key('onboarding_units_toggle'),
                segments: const [
                  ButtonSegment(value: false, label: Text('kg · cm')),
                  ButtonSegment(value: true, label: Text('lb · ft')),
                ],
                selected: {imperial},
                showSelectedIcon: false,
                onSelectionChanged: (s) {
                  if (s.first == imperial) return;
                  // Numbers typed in the old unit would be misread: clear them.
                  heightController.clear();
                  weightController.clear();
                  Units.setImperial(s.first);
                },
              ),
              SizedBox(height: 12.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: TextFieldWidget(
                        key: ValueKey('height_$imperial'),
                        inputFormatters: [
                          imperial
                              ? FilteringTextInputFormatter.allow(RegExp(r"[0-9'\s.]"))
                              : FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        controller: heightController,
                        labelHint: imperial
                            ? "${StringsManager.heightHint} (ft'in, e.g. 5'9)"
                            : '${StringsManager.heightHint} (cm)',
                        obscureText: false,
                        keyboardType: imperial ? TextInputType.text : TextInputType.number,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: 8.w),
                      child: TextFieldWidget(
                        key: ValueKey('weight_$imperial'),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        controller: weightController,
                        labelHint: '${StringsManager.weightHint} (${Units.label})',
                        obscureText: false,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(
          left: PaddingManager.p28,
          right: PaddingManager.p28,
          bottom: PaddingManager.p12,
        ),
        child: Container(
          width: SizeManager.s400.w,
          height: SizeManager.s50.h,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: ColorManager.limerGreen2,
                width: SizeManager.s0_7.h,
              ),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton2<Object?>(
              dropdownStyleData: DropdownStyleData(
                decoration: BoxDecoration(
                  color: ColorManager.darkGrey,
                  borderRadius: BorderRadius.circular(RadiusManager.r15.r),
                ),
              ),
              onChanged: onChangedGender,
              value: valueGender,
              // iconSize: SizeManager.s0,
              hint: Text(
                StringsManager.genderHint,
                style: StyleManager.registerTextfieldTextStyle,
              ),
              items: [
                DropdownMenuItem(
                  value: StringsManager.genderManHint,
                  child: Text(
                    StringsManager.genderManHint,
                    style: StyleManager.registerTextfieldTextStyle,
                  ),
                ),
                DropdownMenuItem(
                  value: StringsManager.genderWomanHint,
                  child: Text(
                    StringsManager.genderWomanHint,
                    style: StyleManager.registerTextfieldTextStyle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(
          left: PaddingManager.p28,
          right: PaddingManager.p28,
          bottom: PaddingManager.p12,
        ),
        child: Container(
          width: SizeManager.s400.w,
          height: SizeManager.s50.h,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: ColorManager.limerGreen2,
                width: SizeManager.s0_7.h,
              ),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton2<Object?>(
              dropdownStyleData: DropdownStyleData(
                decoration: BoxDecoration(
                  color: ColorManager.darkGrey,
                  borderRadius: BorderRadius.circular(RadiusManager.r15.r),
                ),
              ),
              onChanged: onChangedActivity,
              value: valueActivity,
              // iconSize: SizeManager.s0,
              hint: Text(
                StringsManager.activityHint,
                style: StyleManager.registerTextfieldTextStyle,
              ),
              selectedItemBuilder: activitySelectedItems,
              menuItemStyleData: activityMenuItemStyle,
              items: activityMenuItems(),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(
          left: PaddingManager.p28,
          right: PaddingManager.p28,
          bottom: PaddingManager.p12,
        ),
        child: Container(
          width: SizeManager.s400.w,
          height: SizeManager.s50.h,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: ColorManager.limerGreen2,
                width: SizeManager.s0_7.h,
              ),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton2<Object?>(
              dropdownStyleData: DropdownStyleData(
                decoration: BoxDecoration(
                  color: ColorManager.darkGrey,
                  borderRadius: BorderRadius.circular(RadiusManager.r15.r),
                ),
              ),
              onChanged: onChangedGoal,
              value: valueGoal,
              // iconSize: SizeManager.s0,
              hint: Text(
                StringsManager.goalHint,
                style: StyleManager.registerTextfieldTextStyle,
              ),
              items: [
                DropdownMenuItem(
                  value: StringsManager.lose,
                  child: Text(
                    StringsManager.loseWeightHint,
                    style: StyleManager.registerTextfieldTextStyle,
                  ),
                ),
                DropdownMenuItem(
                  value: StringsManager.maintain,
                  child: Text(
                    StringsManager.maintainWeightHint,
                    style: StyleManager.registerTextfieldTextStyle,
                  ),
                ),
                DropdownMenuItem(
                  value: StringsManager.gain,
                  child: Text(
                    StringsManager.gainWeightHint,
                    style: StyleManager.registerTextfieldTextStyle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
    // Labelled groups make the long form feel like three short steps.
    // Insert from the back so earlier indexes stay valid.
    addDataList.insert(5, _sectionHeader('Your goal'));
    addDataList.insert(3, _sectionHeader('Your body'));
    addDataList.insert(0, _sectionHeader('About you'));
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: addDataList,
    );
  }
}
