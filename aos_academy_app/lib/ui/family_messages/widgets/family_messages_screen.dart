// AOS26: Messages to families (ticket #21): what the server sent, to whom,
// how and when, newest first. An in-app message (#98) says Seen or Not seen
// instead of an address.

import 'package:material_ui/material_ui.dart';

import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/empty_state.dart';
import '../view_models/family_messages_viewmodel.dart';

class FamilyMessagesScreen extends StatelessWidget {
  const FamilyMessagesScreen({super.key, required this.viewModel});

  final FamilyMessagesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages sent')),
      body: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load]),
        builder: (context, _) {
          if (!viewModel.loaded) {
            return AsyncLoadView(
              running: viewModel.load.running,
              error: viewModel.loadError,
              retryKey: const Key('family-messages-retry'),
              onRetry: viewModel.load.execute,
            );
          }
          if (viewModel.noneSent) {
            return const EmptyState(
              titleKey: Key('family-messages-empty'),
              icon: Icons.forum_outlined,
              title: 'No messages yet',
              body: 'Results, level changes and logins sent to families show here.',
            );
          }
          final messages = viewModel.messages;
          return Column(
            children: [
              SearchBox(
                fieldKey: const Key('family-messages-search'),
                clearKey: const Key('family-messages-search-clear'),
                hintText: 'Search name or test',
                value: viewModel.searchQuery,
                onChanged: viewModel.search,
              ),
              const Divider(),
              Expanded(
                child: messages.isEmpty
                    ? NoSearchMatches(
                        query: viewModel.searchQuery.trim(),
                        onClear: () => viewModel.search(''),
                      )
                    : RefreshIndicator(
                        onRefresh: viewModel.load.execute,
                        child: ListView.separated(
                          itemCount: messages.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, i) {
                            final m = messages[i];
                            return ListTile(
                              key: Key('family-message-${m.id}'),
                              title: Text('${m.triggerWords} · ${m.studentName}', style: AppText.label),
                              // Channel · destination · result, then when (#116).
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.deliveryWords,
                                    key: Key('family-message-delivery-${m.id}'),
                                    style: AppText.secondary.copyWith(color: m.failed ? AppColors.textDanger : null),
                                  ),
                                  Text(formatDayTime(m.createdAt), style: AppText.secondary),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
