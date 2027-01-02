// AOS26: the white box fixed at the bottom of a page, with a line above it,
// that holds the page's buttons.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class BottomBox extends StatelessWidget {
  const BottomBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, AppSizes.space4),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      padding: padding,
      child: SafeArea(top: false, child: child),
    );
  }
}
