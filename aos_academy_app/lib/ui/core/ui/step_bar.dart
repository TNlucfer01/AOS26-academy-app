// AOS26: the step bar under a step flow's app bar (#133), as in the
// redesign: a numbered circle and a name for each step. Steps done show a
// tick, the step you are on is filled blue, later steps are outlined.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class StepBar extends StatelessWidget implements PreferredSizeWidget {
  const StepBar({super.key, required this.names, required this.current});

  /// One short name per step ("Details", "Students").
  final List<String> names;

  /// The step you are on, from 0.
  final int current;

  @override
  // Room for the names at large text sizes too (up to 2x).
  Size get preferredSize => const Size.fromHeight(84);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${current + 1} of ${names.length}, ${names[current]}',
      excludeSemantics: true,
      child: Container(
        key: Key('step-current-${current + 1}'),
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space2, vertical: AppSizes.space2),
        decoration: const BoxDecoration(
          color: AppColors.bgSurface,
          border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
        ),
        child: Row(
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
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppText.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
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
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? AppColors.bgBrand : null,
        border: filled ? null : Border.all(color: Palette.slate300),
      ),
      child: done
          ? const Icon(Icons.check, size: 16, color: AppColors.textOnBrand)
          : Text(
              '$number',
              style: TextStyle(
                fontFamily: AppText.fontFamily,
                fontSize: 14,
                fontWeight: here ? FontWeight.w700 : FontWeight.w600,
                color: here ? AppColors.textOnBrand : Palette.slate500,
              ),
            ),
    );
  }
}
