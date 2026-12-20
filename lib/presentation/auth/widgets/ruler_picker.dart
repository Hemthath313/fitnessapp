import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Horizontal ruler: drag it under a fixed centre line to pick a value.
/// Snaps to [step], ticks every step, a long labelled tick every
/// [majorEvery] steps, and a light haptic click as the value changes.
class RulerPicker extends StatefulWidget {
  const RulerPicker({
    super.key,
    required this.min,
    required this.max,
    required this.step,
    required this.value,
    required this.onChanged,
    this.majorEvery = 10,
    this.labelFor,
  });

  final double min;
  final double max;
  final double step;
  final double value;
  final ValueChanged<double> onChanged;
  final int majorEvery;

  /// Text under the long ticks, e.g. "170" or "5'6\"".
  final String Function(double value)? labelFor;

  @override
  State<RulerPicker> createState() => _RulerPickerState();
}

class _RulerPickerState extends State<RulerPicker> {
  static const double _tick = 12; // logical px per step

  late final ScrollController _controller;
  late int _index;

  int get _count => ((widget.max - widget.min) / widget.step).round() + 1;

  int _indexOf(double v) =>
      ((v - widget.min) / widget.step).round().clamp(0, _count - 1);

  double _valueAt(int i) => widget.min + i * widget.step;

  @override
  void initState() {
    super.initState();
    _index = _indexOf(widget.value);
    _controller = ScrollController(initialScrollOffset: _index * _tick)
      ..addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant RulerPicker old) {
    super.didUpdateWidget(old);
    final i = _indexOf(widget.value);
    if (i != _index && _controller.hasClients &&
        !_controller.position.isScrollingNotifier.value) {
      _index = i;
      _controller.jumpTo(i * _tick);
    }
  }

  void _onScroll() {
    final i = (_controller.offset / _tick).round().clamp(0, _count - 1);
    if (i == _index) return;
    _index = i;
    HapticFeedback.selectionClick().catchError((_) {});
    widget.onChanged(_valueAt(i));
  }

  bool _onScrollEnd(ScrollEndNotification n) {
    final target = _index * _tick;
    if ((_controller.offset - target).abs() > 0.5) {
      Future.microtask(() {
        if (!_controller.hasClients) return;
        _controller.animateTo(target,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut);
      });
    }
    return false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final half = widget.majorEvery ~/ 2;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxWidth / 2 - _tick / 2;
        return SizedBox(
          height: 72.h,
          child: Stack(
            children: [
              NotificationListener<ScrollEndNotification>(
                onNotification: _onScrollEnd,
                child: ListView.builder(
                  key: const Key('ruler_list'),
                  controller: _controller,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: side),
                  itemExtent: _tick,
                  itemCount: _count,
                  itemBuilder: (context, i) {
                    final major = i % widget.majorEvery == 0;
                    final mid = !major && half > 0 && i % half == 0;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: major ? 2.5 : 1.5,
                          height: major ? 32.h : (mid ? 22.h : 14.h),
                          decoration: BoxDecoration(
                            color: major
                                ? ColorManager.textSecondary
                                : ColorManager.textTertiary.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        if (major && widget.labelFor != null)
                          SizedBox(
                            width: _tick,
                            height: 24.h,
                            child: OverflowBox(
                              maxWidth: 64,
                              child: Padding(
                                padding: EdgeInsets.only(top: 6.h),
                                child: Text(
                                  widget.labelFor!(_valueAt(i)),
                                  style: TextStyle(
                                    color: ColorManager.textTertiary,
                                    fontSize: 11.sp,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              // Fixed centre line: the picked value.
              IgnorePointer(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 4,
                    height: 42.h,
                    decoration: BoxDecoration(
                      color: ColorManager.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              // Soft fade at both ends.
              IgnorePointer(
                child: Row(
                  children: [
                    _fade(begin: Alignment.centerLeft),
                    const Spacer(),
                    _fade(begin: Alignment.centerRight),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _fade({required Alignment begin}) => Container(
        width: 48.w,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: begin,
            end: begin == Alignment.centerLeft
                ? Alignment.centerRight
                : Alignment.centerLeft,
            colors: [
              ColorManager.background,
              ColorManager.background.withValues(alpha: 0),
            ],
          ),
        ),
      );
}
