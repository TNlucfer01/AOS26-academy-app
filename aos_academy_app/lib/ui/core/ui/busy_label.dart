// AOS26: a button label that turns into a small spinner while its command runs.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class BusyLabel extends StatelessWidget {
  const BusyLabel({super.key, required this.busy, required this.label});

  final bool busy;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (!busy) return Text(label);
    return const SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnBrand),
    );
  }
}
