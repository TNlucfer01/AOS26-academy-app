// AOS26: the one card every screen uses (Bright Markitech, 21 Dec 2026):
// white, rounded 12 px, a thin border, 16 px padding, and the whole card
// tappable when it opens something.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSizes.space4),
    this.color,
  });

  final Widget child;

  /// Makes the whole card a button.
  final VoidCallback? onTap;

  /// Inner padding. Pass EdgeInsets.zero for a card that holds list rows.
  final EdgeInsetsGeometry padding;

  /// A tinted card, such as the faint blue for a highlight. White by default.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Card(
      margin: EdgeInsets.zero,
      color: color,
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
