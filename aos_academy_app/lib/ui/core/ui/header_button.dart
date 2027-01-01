// AOS26: a word button in a royal blue page header, such as Close on an
// assessment's results. White text, so it reads on the blue.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class HeaderButton extends StatelessWidget {
  const HeaderButton({super.key, required this.onPressed, required this.child});

  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textOnBrand,
        // Narrow sides, so two of these and the profile icon fit beside a title.
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space2),
        disabledForegroundColor: AppColors.textOnBrand.withValues(alpha: 0.6),
      ),
      child: child,
    );
  }
}
