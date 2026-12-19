// AOS26: subtle warning callout box shared by screens and refusal panels.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class WarningBox extends StatelessWidget {
  const WarningBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.space4),
      decoration: BoxDecoration(
        color: AppColors.bgWarningSubtle,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: child,
    );
  }
}
