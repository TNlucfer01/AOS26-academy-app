// AOS26: the bar at the bottom while students are being selected (AD-42): how
// many, a cross to stop, and what can be done with them. Buttons that don't
// fit beside each other go under each other.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class SelectionBar extends StatelessWidget {
  const SelectionBar({
    super.key,
    required this.count,
    required this.clearKey,
    required this.onClear,
    required this.actions,
  });

  final int count;
  final Key clearKey;
  final VoidCallback onClear;

  /// Buttons sized to their words ([buttonSize]), not the theme's full width.
  final List<Widget> actions;

  static const buttonSize = Size(0, AppSizes.buttonHeight);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space1, AppSizes.space4, AppSizes.space2),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  key: clearKey,
                  tooltip: 'Clear selection',
                  icon: const Icon(Icons.close),
                  onPressed: onClear,
                ),
                Expanded(
                  child: Text('$count selected', style: AppText.label.copyWith(color: AppColors.textPrimary)),
                ),
              ],
            ),
            Wrap(spacing: AppSizes.space2, runSpacing: AppSizes.space2, children: actions),
          ],
        ),
      ),
    );
  }
}
