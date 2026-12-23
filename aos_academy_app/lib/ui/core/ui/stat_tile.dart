// AOS26: a row of small number tiles, such as tests / avg / acc. / last on a
// student's page. The number is large and royal blue, the label sits under
// it, and the tiles share the width equally.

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
          Text(
            value,
            style: AppText.heading.copyWith(color: AppColors.textBrand),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSizes.space1),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: Text(label, style: AppText.secondary, maxLines: 1, overflow: TextOverflow.ellipsis)),
              if (onTap != null) const Icon(Icons.chevron_right, size: 14, color: AppColors.textBrand),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tiles side by side, sharing the width, 8 px apart.
class StatTileRow extends StatelessWidget {
  const StatTileRow({super.key, required this.tiles});

  final List<StatTile> tiles;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSizes.space2),
          Expanded(child: tiles[i]),
        ],
      ],
    );
  }
}
