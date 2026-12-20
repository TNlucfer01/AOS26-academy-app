// AOS26: Messages to families (ticket #21): what the server sent, to whom,
// how and when, newest first.

import 'package:material_ui/material_ui.dart';

import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../view_models/family_messages_viewmodel.dart';

class FamilyMessagesScreen extends StatelessWidget {
  const FamilyMessagesScreen({super.key, required this.viewModel});

  final FamilyMessagesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages to families')),
      body: ListenableBuilder(
        listenable: viewModel.load,
        builder: (context, _) {
          if (!viewModel.loaded) {
            return AsyncLoadView(
              running: viewModel.load.running,
              error: viewModel.loadError,
              retryKey: const Key('family-messages-retry'),
              onRetry: viewModel.load.execute,
            );
          }
          final messages = viewModel.messages;
          if (messages.isEmpty) {
            return const Center(
              child: Text('No messages sent yet.', key: Key('family-messages-empty'), style: AppText.secondary),
            );
          }
          return RefreshIndicator(
            onRefresh: viewModel.load.execute,
            child: ListView.separated(
              itemCount: messages.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) {
                final m = messages[i];
                return ListTile(
                  key: Key('family-message-${m.id}'),
                  title: Text('${m.triggerWords} · ${m.studentName}', style: AppText.label),
                  subtitle: Text(
                    '${m.channelWords} to ${m.recipient} · ${formatDayTime(m.createdAt)}'
                    '${m.failed ? ' · Not sent' : ''}',
                    style: AppText.secondary.copyWith(color: m.failed ? AppColors.textDanger : null),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
