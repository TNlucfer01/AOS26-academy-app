// AOS26: Plan and payments (A-15). Renew on Home and on the expired banner
// opens this; its content comes with tickets #22 to #24.

import 'package:material_ui/material_ui.dart';

import '../../core/ui/tab_placeholder.dart';

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plan and payments')),
      body: const TabPlaceholder(label: 'Plan and payments'),
    );
  }
}
