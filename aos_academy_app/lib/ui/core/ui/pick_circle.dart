// AOS26: the radio circle on a card where one is picked: Renew, Change
// package and Buy extras.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class PickCircle extends StatelessWidget {
  const PickCircle({super.key, required this.picked});

  final bool picked;

  @override
  Widget build(BuildContext context) => Icon(
        picked ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: picked ? AppColors.bgBrand : AppColors.borderInput,
      );
}
