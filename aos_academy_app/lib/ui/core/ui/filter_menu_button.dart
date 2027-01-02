// AOS26: a filter that opens a short list, such as "All levels" on Students
// and "Any date" on Messages (#142). It looks 40 px tall and can be tapped on
// 48, the size a finger needs. Long words or large text make it taller.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class FilterMenuButton extends StatelessWidget {
  const FilterMenuButton({super.key, required this.label, required this.items, required this.onPick});

  /// What is picked now.
  final String label;
  final List<PopupMenuEntry<Object?>> items;
  final ValueChanged<Object?> onPick;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<Object?>(
      onSelected: onPick,
      itemBuilder: (_) => items,
      child: FilterLook(label: label),
    );
  }
}

/// How a filter looks, also for one that opens something else than a menu.
class FilterLook extends StatelessWidget {
  const FilterLook({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: (AppSizes.buttonHeight - 40) / 2),
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3, vertical: AppSizes.space1),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          border: Border.all(color: AppColors.borderDefault),
          borderRadius: BorderRadius.circular(AppSizes.radius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: AppText.secondary.copyWith(fontWeight: FontWeight.w500, color: AppColors.textPrimary),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.expand_more, size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// A list's filters side by side from the left; one that doesn't fit goes
/// under the others.
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    required this.children,
    // The buttons have 4 px of tap area above and below what shows.
    this.padding = const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space2),
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(spacing: AppSizes.space2, children: children),
      ),
    );
  }
}
