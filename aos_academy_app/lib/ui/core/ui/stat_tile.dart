// AOS26: a row of small number tiles, such as Tests / Average marks / Correct answers
// / Last test on a student's page. The number is large and royal blue, the label sits under
// it, and the tiles share the width equally. Four tiles make two rows of two, so
// the labels need no short forms (AD-33).

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';
import 'app_card.dart';
import 'even_row.dart';

/// One number and what it counts.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label, this.onTap});

  final String value;
  final String label;

  static const _arrow = 14.0;

  /// Makes the tile open what it counts; an arrow beside the label says so.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      color: AppColors.bgBrandSubtle,
      padding: const EdgeInsets.symmetric(vertical: AppSizes.space3, horizontal: AppSizes.space2),
      child: Column(
        children: [
          // A long number, such as 41.8/50, shrinks to fit: cut off it reads as another one.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: AppText.heading.copyWith(color: AppColors.textBrand), maxLines: 1),
          ),
          const SizedBox(height: AppSizes.space1),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: Text(label, style: AppText.secondary, textAlign: TextAlign.center)),
              if (onTap != null) const Icon(Icons.chevron_right, size: _arrow, color: AppColors.textBrand),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tiles side by side, sharing the width, 8 px apart; four make two rows of
/// two. In large text they go under each other.
class StatTileRow extends StatelessWidget {
  const StatTileRow({super.key, required this.tiles});

  final List<StatTile> tiles;

  @override
  Widget build(BuildContext context) {
    if (tiles.length != 4) return _row(tiles);
    return Column(
      children: [
        _row(tiles.sublist(0, 2)),
        const SizedBox(height: AppSizes.space2),
        _row(tiles.sublist(2)),
      ],
    );
  }

  Widget _row(List<StatTile> row) => EvenRow(
        labels: [for (final t in tiles) t.label],
        style: AppText.secondary,
        inset: 2 * AppSizes.space2 + StatTile._arrow,
        children: row,
      );
}
