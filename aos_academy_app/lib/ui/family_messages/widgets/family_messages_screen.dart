// AOS26: Messages to families (ticket #21): what the server sent, to whom,
// how and when, newest first. An in-app message (#98) says Seen or Not seen
// instead of an address. Since #142 it is the fifth tab, with kind and date
// filters, laid out as in the redesign.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/promote.dart';
import '../../../utils/dates.dart';
import '../../../utils/text.dart';
import '../../announcement/show_announcement.dart';
import '../../core/command_api_error.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/empty_state.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/list_fab.dart';
import '../../core/ui/refresh_view.dart';
import '../../core/ui/search_box.dart';
import '../view_models/family_messages_viewmodel.dart';
import 'message_detail_sheet.dart';

class FamilyMessagesScreen extends StatelessWidget {
  const FamilyMessagesScreen({super.key, required this.viewModel, this.embedded = false, this.canAnnounce = false});

  final FamilyMessagesViewModel viewModel;

  /// True inside the tab bar, where the shell draws the app bar.
  final bool embedded;

  /// Shows New announcement (#140): on the tab, while the plan is running.
  final bool canAnnounce;

  @override
  Widget build(BuildContext context) {
    final list = ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load, viewModel.showOlder]),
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
            body: 'Results, level changes, logins and announcements sent to families show here.',
          );
        }
        final groups = viewModel.groupedMessages;
        final filtered = viewModel.kind != null || viewModel.dates != MessageDates.any;
        return Column(
          children: [
            SearchBox(
              fieldKey: const Key('family-messages-search'),
              clearKey: const Key('family-messages-search-clear'),
              hintText: 'Search name or message',
              value: viewModel.searchQuery,
              onChanged: viewModel.search,
            ),
            _Filters(viewModel: viewModel),
            const Divider(),
            Expanded(
              child: groups.isEmpty
                  ? (filtered
                      ? Center(
                          child: TextButton(
                            key: const Key('family-messages-clear-filters'),
                            onPressed: () => viewModel
                              ..chooseKind(null)
                              ..chooseDates(MessageDates.any),
                            child: const Text('No messages match. Show all'),
                          ),
                        )
                      : NoSearchMatches(
                          query: viewModel.searchQuery.trim(),
                          onClear: () => viewModel.search(''),
                        ))
                  : RefreshView(
                      error: viewModel.loadError,
                      errorWords: "Couldn't refresh messages. Showing the list from before.",
                      onRefresh: viewModel.load.execute,
                      child: ListView.separated(
                        padding: canAnnounce ? EdgeInsets.only(bottom: listFabRoom(context)) : null,
                        itemCount: groups.length + (viewModel.hasOlder ? 1 : 0),
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) => i < groups.length
                            ? _MessageGroupRow(group: groups[i], now: viewModel.clock())
                            : _ShowOlder(viewModel: viewModel),
                      ),
                    ),
            ),
          ],
        );
      },
    );
    final body = canAnnounce
        ? Stack(
            children: [
              list,
              ListFab(
                buttonKey: const Key('messages-announce'),
                heroTag: 'messages-announce',
                onPressed: () => showAnnouncement(context),
                icon: Icons.add,
                label: 'New announcement',
              ),
            ],
          )
        : list;
    if (embedded) return body;
    return Scaffold(appBar: AppBar(title: const Text('Messages')), body: body);
  }
}

/// Under the last send, while the server has more.
class _ShowOlder extends StatelessWidget {
  const _ShowOlder({required this.viewModel});

  final FamilyMessagesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final showOlder = viewModel.showOlder;
    final error = showOlder.errorMessage;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.space2),
      child: Column(
        children: [
          if (error != null) Text(error, style: AppText.secondary.copyWith(color: AppColors.textDanger)),
          TextButton(
            key: const Key('family-messages-older'),
            onPressed: showOlder.running ? null : showOlder.execute,
            child: Text(showOlder.running ? 'Loading…' : 'Show older messages'),
          ),
        ],
      ),
    );
  }
}

/// "All kinds" and "Any date", as buttons that open a short list (#142).
class _Filters extends StatelessWidget {
  const _Filters({required this.viewModel});

  final FamilyMessagesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    Widget button({required Key key, required String words, required List<PopupMenuEntry<Object?>> items, required void Function(Object?) onPick}) =>
        PopupMenuButton<Object?>(
          key: key,
          onSelected: onPick,
          itemBuilder: (_) => items,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              border: Border.all(color: Palette.slate300),
              borderRadius: BorderRadius.circular(AppSizes.radius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(words, style: AppText.secondary.copyWith(fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                const SizedBox(width: 6),
                const Icon(Icons.expand_more, size: 18, color: AppColors.textSecondary),
              ],
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space3),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: AppSizes.space2,
          runSpacing: AppSizes.space2,
          children: [
          button(
            key: const Key('family-messages-kind'),
            words: viewModel.kind ?? 'All kinds',
            items: [
              const PopupMenuItem<Object?>(value: '', child: Text('All kinds')),
              for (final k in viewModel.kinds) PopupMenuItem<Object?>(value: k, child: Text(k)),
            ],
            onPick: (v) => viewModel.chooseKind(v == '' ? null : v as String?),
          ),
          button(
            key: const Key('family-messages-dates'),
            words: viewModel.dates.words,
            items: [for (final d in MessageDates.values) PopupMenuItem<Object?>(value: d, child: Text(d.words))],
            onPick: (v) => viewModel.chooseDates(v! as MessageDates),
          ),
        ],
      ),
      ),
    );
  }
}

/// One send (a single message, or a batch grouped by send) (#142).
class _MessageGroupRow extends StatelessWidget {
  const _MessageGroupRow({required this.group, required this.now});

  final List<FamilyMessage> group;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final m = group.first;
    final about = m.about;
    final grouped = group.length > 1;
    final groupTitle = about == null || about.isEmpty ? m.triggerWords : about;
    // An announcement's row shows what it says (#140), even with one family.
    final announced = m.kind == FamilyMessageKind.announcement ? m.text : null;
    final title = announced ?? (grouped ? groupTitle : m.title);
    final subtitle = grouped
        ? '${announced == null ? '' : '$groupTitle · '}${plural(group.length, 'family', 'families')} · ${group.channelsLabel} ${group.sentCount} delivered'
        : '${announced == null ? '' : '${m.title} · '}${m.deliveryWords}';

    return Material(
      color: AppColors.bgSurface,
      child: InkWell(
        key: Key('family-message-${m.id}'),
        onTap: () => grouped ? _showGroupSheet(context, groupTitle, group) : showMessageDetail(context, m),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: StatusBadge(words: m.triggerWords, tone: messageTone(m.kind)),
                    ),
                  ),
                  const SizedBox(width: AppSizes.space2),
                  Text(
                    _when(m.createdAt, now),
                    key: Key('family-message-when-${m.id}'),
                    style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.space1),
              Text(title, style: AppText.label, maxLines: announced == null ? null : 2, overflow: announced == null ? null : TextOverflow.ellipsis),
              Text(
                subtitle,
                key: Key('family-message-delivery-${m.id}'),
                style: AppText.secondary.copyWith(color: !grouped && m.failed ? AppColors.textDanger : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showGroupSheet(BuildContext context, String title, List<FamilyMessage> group) {
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    backgroundColor: AppColors.bgSurface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space4, AppSizes.space4, AppSizes.space2),
          child: Text(title, style: AppText.heading),
        ),
        const Divider(height: 1),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: group.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final item = group[i];
              return ListTile(
                title: Text(item.studentName, style: AppText.label),
                subtitle: Text(
                  item.deliveryWords,
                  style: AppText.secondary.copyWith(color: item.failed ? AppColors.textDanger : null),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).pop();
                  showMessageDetail(context, item);
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}

/// "Today", "Yesterday", or the day and time.
String _when(DateTime at, DateTime now) {
  final a = toIst(at);
  final n = toIst(now);
  final days = DateTime(n.year, n.month, n.day).difference(DateTime(a.year, a.month, a.day)).inDays;
  return switch (days) {
    0 => 'Today',
    1 => 'Yesterday',
    _ => formatDayTime(at),
  };
}
