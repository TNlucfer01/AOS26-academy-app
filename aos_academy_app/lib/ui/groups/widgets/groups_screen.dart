// AOS26: Groups (AD-39): "Saturday 4 pm", how many are in it and its average.

import 'package:material_ui/material_ui.dart';

import '../../../routing/routes.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/empty_state.dart';
import '../../core/ui/list_fab.dart';
import '../../core/ui/list_row.dart';
import '../../core/ui/refresh_view.dart';
import '../view_models/groups_viewmodel.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key, required this.viewModel});

  final GroupsViewModel viewModel;

  void _new(BuildContext context) => Navigator.of(context).pushNamed(Routes.newGroup);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Groups')),
      body: ListenableBuilder(
        listenable: viewModel.load,
        builder: (context, _) {
          final groups = viewModel.groups;
          if (groups == null) {
            return AsyncLoadView(
              running: viewModel.load.running,
              error: viewModel.loadError,
              retryKey: const Key('groups-retry'),
              onRetry: viewModel.load.execute,
            );
          }
          if (groups.isEmpty) {
            return EmptyState(
              titleKey: const Key('groups-empty'),
              icon: Icons.groups_outlined,
              title: 'No groups yet',
              body: 'Put students you teach together in a group, such as "Saturday 4 pm". '
                  'Then send the whole group a test, and see how it is doing.',
              actionLabel: 'New group',
              actionKey: const Key('groups-empty-new'),
              onAction: () => _new(context),
            );
          }
          return Stack(
            children: [
              RefreshView(
                error: viewModel.loadError,
                errorWords: "Couldn't refresh. Showing what loaded before.",
                onRefresh: viewModel.load.execute,
                child: ListView.separated(
                  padding: EdgeInsets.only(bottom: listFabRoom(context)), // room for New group
                  itemCount: groups.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, i) {
                    final g = groups[i];
                    return ListRow(
                      key: Key('group-${g.id}'),
                      title: g.name,
                      subtitle: Text(
                        '${plural(g.students, 'student')} · ${g.results.words}',
                        style: AppText.secondary,
                      ),
                      trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                      onTap: () => Navigator.of(context).pushNamed(Routes.group(g.id)),
                    );
                  },
                ),
              ),
              ListFab(
                buttonKey: const Key('groups-new'),
                heroTag: 'groups-new',
                onPressed: () => _new(context),
                icon: Icons.group_add_outlined,
                label: 'New group',
              ),
            ],
          );
        },
      ),
    );
  }
}
