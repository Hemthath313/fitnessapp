import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// A coloured icon on a soft tint of the same colour: the app's visual
/// marker for rows, tiles and quick actions.
///
/// Colour always means something: [color] should be a meaning colour
/// (water, calories, done, Pro) or the brand blue for neutral items.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color,
    this.size = 40,
    this.square = false,
  });

  final IconData icon;

  /// Icon colour; the background is the same colour at low opacity.
  /// Defaults to the brand blue text colour.
  final Color? color;

  /// Diameter (or side, when [square]) in logical pixels before scaling.
  final double size;

  /// Rounded square instead of a circle (used for programme cards).
  final bool square;

  @override
  Widget build(BuildContext context) {
    final c = color ?? ColorManager.primaryText;
    final d = size.w;
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: square ? BorderRadius.circular(d * 0.28) : null,
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: c, size: d * 0.5),
    );
  }
}
