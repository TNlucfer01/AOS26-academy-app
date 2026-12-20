// AOS26: the 5 bottom tabs (AD-2), in order.

import 'package:material_ui/material_ui.dart';

class AppTab {
  const AppTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Where Students sits in [appTabs]; its title carries the academy's count.
const studentsTabIndex = 1;

const appTabs = [
  AppTab('Home', Icons.home_outlined, Icons.home),
  AppTab('Students', Icons.people_outline, Icons.people),
  AppTab('Assessments', Icons.assignment_outlined, Icons.assignment),
  AppTab('Competitions', Icons.emoji_events_outlined, Icons.emoji_events),
  AppTab('Promote', Icons.trending_up_outlined, Icons.trending_up),
];
