// AOS26: one group's page (AD-39): the last 30 days in four numbers, and its
// students with the lowest average first.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student_group.dart';
import '../../../routing/routes.dart';
import '../../../utils/format.dart';
import '../../../utils/text.dart';
import '../../core/action_outcome.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/refresh_view.dart';
import '../../core/ui/section_title.dart';
import '../../core/ui/stat_tile.dart';
import '../view_models/group_viewmodel.dart';

class GroupScreen extends StatelessWidget {
  const GroupScreen({super.key, required this.viewModel});

  final GroupViewModel viewModel;

  Future<void> _delete(BuildContext context, GroupPage page) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${page.name}?'),
        content: const Text('Its students stay, with all their tests and marks.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            key: const Key('group-delete-yes'),
            // The theme makes buttons full width; in a dialog's row it must size to its text.
            style: FilledButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await runAndReport(context, viewModel.delete, success: (_) => '${page.name} is deleted.');
    if (viewModel.delete.completed && context.mounted) Navigator.of(context).pop();
  }

  void _edit(BuildContext context) => Navigator.of(context).pushNamed(Routes.editGroup(viewModel.groupId));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel.load, viewModel.delete]),
      builder: (context, _) {
        final page = viewModel.page;
        return Scaffold(
          appBar: AppBar(
            title: Text(page?.name ?? 'Group'),
            actions: [
              if (page != null) ...[
                IconButton(
                  key: const Key('group-edit'),
                  tooltip: 'Edit group',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _edit(context),
                ),
                IconButton(
                  key: const Key('group-delete'),
                  tooltip: 'Delete group',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: viewModel.delete.running ? null : () => _delete(context, page),
                ),
              ],
            ],
          ),
          body: page == null
              ? AsyncLoadView(
                  running: viewModel.load.running,
                  error: viewModel.loadError,
                  retryKey: const Key('group-retry'),
                  onRetry: viewModel.load.execute,
                )
              : RefreshView(
                  error: viewModel.loadError,
                  errorWords: "Couldn't refresh. Showing what loaded before.",
                  onRefresh: viewModel.load.execute,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSizes.space4),
                    children: [
                      _Numbers(results: page.results),
                      SectionTitle('Students (${page.members.length})'),
                      _Members(members: page.members, onEdit: () => _edit(context)),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers({required this.results});

  final GroupResults results;

  static String _percent(double? value) => value == null ? '—' : formatPercent(value);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('The last 30 days', style: AppText.secondary),
          const SizedBox(height: AppSizes.space2),
          StatTileRow(
            tiles: [
              StatTile(key: const Key('group-average'), value: _percent(results.averagePercent), label: 'Average'),
              StatTile(
                key: const Key('group-before'),
                value: _percent(results.beforePercent),
                label: 'The 30 days before',
              ),
              StatTile(key: const Key('group-taken'), value: '${results.taken}', label: 'Tests taken'),
              StatTile(key: const Key('group-missed'), value: '${results.missed}', label: 'Tests missed'),
            ],
          ),
        ],
      );
}

class _Members extends StatelessWidget {
  const _Members({required this.members, required this.onEdit});

  final List<GroupMember> members;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Nobody is in this group yet.', style: AppText.secondary),
            const SizedBox(height: AppSizes.space3),
            OutlinedButton(key: const Key('group-add'), onPressed: onEdit, child: const Text('Add students')),
          ],
        ),
      );
    }
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final m in members)
            ListTile(
              key: Key('group-student-${m.id}'),
              title: Text(m.name, style: AppText.label),
              subtitle: Text(
                [
                  m.levelName,
                  m.results.words,
                  if (m.results.missed > 0) '${plural(m.results.missed, 'test')} missed',
                ].join(' · '),
                style: AppText.secondary,
              ),
              trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              onTap: () => Navigator.of(context).pushNamed(Routes.student(m.id)),
            ),
        ],
      ),
    );
  }
}
