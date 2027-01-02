// AOS26: the "All levels" filter shared by the lists of students (AD-42).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student.dart';
import 'filter_menu_button.dart';

class LevelFilterButton extends StatelessWidget {
  const LevelFilterButton({
    super.key,
    required this.choices,
    required this.selected,
    required this.keyPrefix,
    required this.onSelected,
  });

  final List<LevelChoice> choices;
  final int? selected;
  final String keyPrefix;

  /// The picked choice, or null for all.
  final ValueChanged<int?> onSelected;

  /// A menu doesn't report a null pick, so All needs a value of its own.
  static const _all = -1;

  @override
  Widget build(BuildContext context) {
    if (choices.isEmpty) return const SizedBox.shrink();
    return FilterMenuButton(
      key: Key('$keyPrefix-dropdown'),
      label: choices.where((c) => c.value == selected).firstOrNull?.label ?? 'All levels',
      items: [
        PopupMenuItem<Object?>(key: Key('$keyPrefix-menu-all'), value: _all, child: const Text('All levels')),
        for (final level in choices)
          PopupMenuItem<Object?>(
            key: Key('$keyPrefix-menu-${level.value}'),
            value: level.value,
            child: Text(level.label),
          ),
      ],
      onPick: (value) {
        final picked = value == _all ? null : value as int?;
        // Against [selected]: a choice that is gone from the list still
        // narrows it until All is picked.
        if (picked != selected) onSelected(picked);
      },
    );
  }
}
