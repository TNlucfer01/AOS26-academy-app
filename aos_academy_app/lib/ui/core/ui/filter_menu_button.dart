// AOS26: a filter that opens a short list, such as "All levels" on Students
// and "Any date" on Messages (#142). It looks 40 px tall and can be tapped on
// 48, the size a finger needs.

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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: (AppSizes.buttonHeight - 40) / 2),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            border: Border.all(color: Palette.slate300),
            borderRadius: BorderRadius.circular(AppSizes.radius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.secondary.copyWith(fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.expand_more, size: 18, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
