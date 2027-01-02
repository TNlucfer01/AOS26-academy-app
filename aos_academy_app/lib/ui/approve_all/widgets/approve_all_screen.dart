// AOS26: Approve all (#200), opened from Students. Asks first with the number,
// then shows the logins going out.

import 'package:material_ui/material_ui.dart';

import '../../../utils/text.dart';
import '../../core/command_api_error.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/empty_state.dart';
import '../../core/ui/header_title.dart';
import '../../core/ui/send_logins_view.dart';
import '../view_models/approve_all_viewmodel.dart';

class ApproveAllScreen extends StatelessWidget {
  const ApproveAllScreen({super.key, required this.viewModel});

  final ApproveAllViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const HeaderTitle('Approve all')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([viewModel, viewModel.load]),
          builder: (context, _) {
            final load = viewModel.load;
            if (!load.loaded) {
              return AsyncLoadView(
                running: load.running,
                error: load.errorMessage,
                retryKey: const Key('approve-all-retry'),
                onRetry: load.execute,
              );
            }
            if (!viewModel.started && viewModel.waiting.isEmpty) {
              return const EmptyState(
                titleKey: Key('approve-all-none'),
                icon: Icons.check_circle_outline,
                title: 'No student is waiting approval',
              );
            }
            return ListView(
              padding: const EdgeInsets.all(AppSizes.space4),
              children: viewModel.started ? [SendLoginsView(sender: viewModel.sender)] : _ask(context),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _ask(BuildContext context) {
    final count = viewModel.waiting.length;
    return [
      Text('Approve ${plural(count, 'student')}?', style: AppText.heading),
      const SizedBox(height: AppSizes.space2),
      const Text('Each one gets a login, sent to the parent.', style: AppText.secondary),
      const SizedBox(height: AppSizes.space4),
      FilledButton(
        key: const Key('approve-all-confirm'),
        onPressed: viewModel.approveAll,
        child: Text('Approve $count and send logins'),
      ),
      const SizedBox(height: AppSizes.space3),
      OutlinedButton(
        key: const Key('approve-all-cancel'),
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Not now'),
      ),
      const SizedBox(height: AppSizes.space4),
      for (final s in viewModel.waiting)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSizes.space2),
          child: Text('${s.name} · ${s.levelName}', style: AppText.body),
        ),
    ];
  }
}
