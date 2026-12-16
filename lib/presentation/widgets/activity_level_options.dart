import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/string_manager.dart';
import 'package:fitness_app/utils/managers/style_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// The activity choices shown to the user.
///
/// The VALUE (LOW, LIGHT, ...) is what is stored and used for the calorie
/// maths, so it must not change. Each one gets a plain description so a
/// beginner can pick the right one without guessing.
const List<(String value, String description)> activityLevelOptions = [
  (StringsManager.activityLowHint, 'Mostly sitting. Little or no exercise.'),
  (StringsManager.activityLightHint, 'Light exercise 1 to 3 days a week.'),
  (StringsManager.activityModerateHint, 'Exercise 3 to 5 days a week.'),
  (StringsManager.activityHighHint, 'Hard exercise 6 to 7 days a week.'),
  (StringsManager.activityVeryHighHint, 'Very hard exercise or a physical job.'),
];

/// Menu rows: the value as the title, the description underneath.
List<DropdownMenuItem<Object?>> activityMenuItems() => [
      for (final o in activityLevelOptions)
        DropdownMenuItem<Object?>(
          value: o.$1,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(o.$1, style: StyleManager.registerTextfieldTextStyle),
              SizedBox(height: 2.h),
              Text(
                o.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ColorManager.textSecondary,
                  fontSize: 11.sp,
                ),
              ),
            ],
          ),
        ),
    ];

/// What the closed dropdown shows once something is picked: the value only.
List<Widget> activitySelectedItems(BuildContext context) => [
      for (final o in activityLevelOptions)
        Align(
          alignment: Alignment.centerLeft,
          child: Text(o.$1, style: StyleManager.registerTextfieldTextStyle),
        ),
    ];

/// Two-line rows need more room than the default 48.
const MenuItemStyleData activityMenuItemStyle = MenuItemStyleData(height: 62);
