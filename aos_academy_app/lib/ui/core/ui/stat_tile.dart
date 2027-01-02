// AOS26: a row of small number tiles, such as Tests / Average marks / Correct answers
// / Last test on a student's page. The number is large and royal blue, the label sits under
// it, and the tiles share the width equally. Four tiles make two rows of two, so
// the labels need no short forms (AD-33).

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';
import 'app_card.dart';

/// One number and what it counts.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label, this.onTap});

  final String value;
  final String label;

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
              Flexible(child: Text(label, style: AppText.secondary, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis)),
              if (onTap != null) const Icon(Icons.chevron_right, size: 14, color: AppColors.textBrand),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tiles side by side, sharing the width, 8 px apart; four make two rows of two.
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

  Widget _row(List<StatTile> tiles) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSizes.space2),
            Expanded(child: tiles[i]),
          ],
        ],
      );
}
