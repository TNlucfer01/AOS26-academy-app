// AOS26: the step bar under a step flow's app bar (#133), as in the
// redesign: a numbered circle and a name for each step. Steps done show a
// tick, the step you are on is filled blue, later steps are outlined. Names
// that don't fit side by side shrink together until they do (#245).

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../text_fit.dart';
import '../themes/app_theme.dart';

class StepBar extends StatelessWidget implements PreferredSizeWidget {
  const StepBar({super.key, required this.names, required this.current, required this.textScaler});

  /// One short name per step ("Details", "Students").
  final List<String> names;

  /// The step you are on, from 0.
  final int current;

  /// The phone's text size. The app bar needs this bar's height before it is
  /// laid out, so it can't be read from a context here.
  final TextScaler textScaler;

  static const _circleSize = 28.0;
  static const _nameStyle = TextStyle(
    fontFamily: AppText.fontFamily,
    fontSize: 12,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );

  @override
  // The padding, the circle, one line of names and the 1 px border.
  Size get preferredSize => Size.fromHeight(
        2 * AppSizes.space2 +
            _circleSize +
            AppSizes.space1 +
            (textScaler.scale(_nameStyle.fontSize!) * _nameStyle.height!).ceilToDouble() +
            1,
      );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${current + 1} of ${names.length}, ${names[current]}',
      excludeSemantics: true,
      child: Container(
        key: Key('step-current-${current + 1}'),
        // Fills its place, or the blue app bar shows as a strip.
        height: preferredSize.height,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space2, vertical: AppSizes.space2),
        decoration: const BoxDecoration(
          color: AppColors.bgSurface,
          border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final room = constraints.maxWidth / names.length - AppSizes.space2;
            final fit = math.min(1.0, room / widestTextIn(context, names, _nameStyle));
            return Row(
              children: [
                for (var i = 0; i < names.length; i++)
                  Expanded(
                    child: Column(
                      key: Key('step-bar-$i'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Circle(number: i + 1, done: i < current, here: i == current),
                        const SizedBox(height: AppSizes.space1),
                        Text(
                          names[i],
                          maxLines: 1,
                          style: _nameStyle.copyWith(
                            fontSize: _nameStyle.fontSize! * fit,
                            color: i == current
                                ? AppColors.textPrimary
                                : i < current
                                ? AppColors.textSecondary
                                : Palette.slate500,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.number, required this.done, required this.here});

  final int number;
  final bool done;
  final bool here;

  @override
  Widget build(BuildContext context) {
    final filled = done || here;
    return Container(
      width: StepBar._circleSize,
      height: StepBar._circleSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? AppColors.bgBrand : null,
        border: filled ? null : Border.all(color: Palette.slate300),
      ),
      child: done
          ? const Icon(Icons.check, size: 16, color: AppColors.textOnBrand)
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$number',
                style: TextStyle(
                  fontFamily: AppText.fontFamily,
                  fontSize: 14,
                  fontWeight: here ? FontWeight.w700 : FontWeight.w600,
                  color: here ? AppColors.textOnBrand : Palette.slate500,
                ),
              ),
            ),
    );
  }
}
