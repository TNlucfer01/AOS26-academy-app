// AOS26: the step bar under a step flow's app bar (#133): one numbered part
// per step, filled up to the step you are on, with the step names.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class StepBar extends StatelessWidget implements PreferredSizeWidget {
  const StepBar({super.key, required this.names, required this.current});

  /// One short name per step ("Details", "Students").
  final List<String> names;

  /// The step you are on, from 0.
  final int current;

  @override
  Size get preferredSize => const Size.fromHeight(AppSizes.space8 + AppSizes.space4);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${current + 1} of ${names.length}, ${names[current]}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space2),
        child: Row(
          children: [
            for (var i = 0; i < names.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSizes.space2),
              Expanded(
                child: Column(
                  key: Key('step-bar-$i'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: AppSizes.space1,
                      decoration: BoxDecoration(
                        color: i <= current ? AppColors.bgBrand : AppColors.bgBrandMuted,
                        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      ),
                    ),
                    const SizedBox(height: AppSizes.space1),
                    Text(
                      '${i + 1} ${names[i]}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: i == current ? AppText.label : AppText.secondary,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
