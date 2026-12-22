// AOS26: shared level filter dropdown (with optional leading filter chips).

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
    if (choices.isEmpty && leading.isEmpty) return const SizedBox.shrink();

    final effectiveSelected =
        selected != null && choices.any((c) => c.value == selected) ? selected : null;

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading.isNotEmpty) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: leading),
            ),
            if (choices.isNotEmpty) const SizedBox(height: AppSizes.space2),
          ],
          if (choices.isNotEmpty)
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Level',
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppSizes.space3,
                  vertical: AppSizes.space1,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int?>(
                  key: Key('$keyPrefix-dropdown'),
                  value: effectiveSelected,
                  isExpanded: true,
                  isDense: true,
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      key: Key('$keyPrefix-menu-all'),
                      child: const SizedBox(
                        width: double.infinity,
                        child: ColoredBox(
                          color: Colors.transparent,
                          child: Text('All levels'),
                        ),
                      ),
                    ),
                    for (final level in choices)
                      DropdownMenuItem<int?>(
                        value: level.value,
                        key: Key('$keyPrefix-menu-${level.value}'),
                        child: SizedBox(
                          width: double.infinity,
                          child: ColoredBox(
                            color: Colors.transparent,
                            child: Text(level.label),
                          ),
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null) {
                      if (effectiveSelected != null) onSelected(effectiveSelected);
                    } else if (value != effectiveSelected) {
                      onSelected(value);
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
