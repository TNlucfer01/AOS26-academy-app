// AOS26: an empty tab until its ticket fills it.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class TabPlaceholder extends StatelessWidget {
  const TabPlaceholder({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(child: Text('$label will show here.', style: AppText.secondary));
  }
}
