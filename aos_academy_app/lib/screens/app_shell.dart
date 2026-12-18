// AOS26: the app shell after login (AD-2): 5 bottom tabs, Home, Students,
// Assessments, Competitions, Promote, and a profile icon on Home. The tabs
// are empty for now; each later ticket fills one.

import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../theme/app_theme.dart';
import 'profile_screen.dart';

class AppTab {
  const AppTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const appTabs = [
  AppTab('Home', Icons.home_outlined, Icons.home),
  AppTab('Students', Icons.people_outline, Icons.people),
  AppTab('Assessments', Icons.assignment_outlined, Icons.assignment),
  AppTab('Competitions', Icons.emoji_events_outlined, Icons.emoji_events),
  AppTab('Promote', Icons.trending_up_outlined, Icons.trending_up),
];

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.auth});

  final AuthController auth;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProfileScreen(auth: widget.auth)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onHome = _index == 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(onHome ? (widget.auth.academy?.name ?? 'Home') : appTabs[_index].label),
        actions: [
          if (onHome)
            IconButton(
              key: const Key('profile-icon'),
              tooltip: 'Profile',
              icon: const Icon(Icons.account_circle_outlined),
              onPressed: _openProfile,
            ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [for (final tab in appTabs) _EmptyTab(tab: tab)],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final tab in appTabs)
            NavigationDestination(icon: Icon(tab.icon), selectedIcon: Icon(tab.selectedIcon), label: tab.label),
        ],
      ),
    );
  }
}

class _EmptyTab extends StatelessWidget {
  const _EmptyTab({required this.tab});

  final AppTab tab;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text('${tab.label} will show here.', style: AppText.secondary),
    );
  }
}
