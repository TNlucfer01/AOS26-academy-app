// AOS26: shared horizontal bar of level filter chips (with optional leading chips).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student.dart';
import '../themes/app_theme.dart';

class LevelChipBar extends StatelessWidget {
  const LevelChipBar({
    super.key,
    required this.choices,
    required this.selected,
    required this.keyPrefix,
    required this.onSelected,
    this.leading = const [],
    this.padding = const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space1),
  });

  final List<LevelChoice> choices;
  final int? selected;
  final String keyPrefix;
  final ValueChanged<int> onSelected;
  final List<Widget> leading;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.buttonHeight,
      // Not a lazy ListView: a few chips are cheap to build, and every chip must
      // exist so it can be scrolled to (ensureVisible, screen readers).
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(
          children: [
            ...leading,
            for (final level in choices) ...[
              FilterChip(
                key: Key('$keyPrefix-${level.value}'),
                label: Text(level.words),
                selected: selected == level.value,
                onSelected: (_) => onSelected(level.value),
              ),
              const SizedBox(width: AppSizes.space2),
            ],
          ],
        ),
      ),
    );
  }
}
