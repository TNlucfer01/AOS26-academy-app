// AOS26: one list row shared by Students and Competitions (#114). From 360 px
// up it is a plain ListTile with the action on the right. Narrower, the name
// keeps to one line and the action moves under it, so neither gets squeezed.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

/// Below this width the action goes under the name.
const _narrowRowWidth = 360.0;

class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.narrowSubtitle,
    this.leading,
    this.action,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.onLongPress,
  });

  final String title;
  final Widget? subtitle;

  /// Shown instead of [subtitle] on narrow screens, when it needs other lines.
  final Widget? narrowSubtitle;
  final Widget? leading;

  /// A button or chip; moves under the name on narrow screens.
  final Widget? action;

  /// A small marker such as a chevron; stays on the right at every width.
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    // The row's own width, not the screen's, so split screen counts too.
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < _narrowRowWidth ? _narrow() : _wide(),
    );
  }

  Widget _wide() => ListTile(
        selected: selected,
        leading: leading,
        title: Text(title, style: AppText.label),
        subtitle: subtitle,
        trailing: action ?? trailing,
        onTap: onTap,
        onLongPress: onLongPress,
      );

  Widget _narrow() {
    final under = narrowSubtitle ?? subtitle;
    return ListTile(
      selected: selected,
      leading: leading,
      title: Text(title, style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: under == null && action == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ?under,
                if (action != null) Align(alignment: AlignmentDirectional.centerEnd, child: action),
              ],
            ),
      trailing: trailing,
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}
