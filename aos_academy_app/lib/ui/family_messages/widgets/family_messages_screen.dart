// AOS26: Messages to families (ticket #21): what the server sent, to whom,
// how and when, newest first. An in-app message (#98) says Seen or Not seen
// instead of an address. Since #142 it is the fifth tab, with kind and date
// filters, laid out as in the redesign.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/promote.dart';
import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/empty_state.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/search_box.dart';
import '../view_models/family_messages_viewmodel.dart';
import 'message_detail_sheet.dart';

class FamilyMessagesScreen extends StatelessWidget {
  const FamilyMessagesScreen({super.key, required this.viewModel, this.embedded = false});

  final FamilyMessagesViewModel viewModel;

  /// True inside the tab bar, where the shell draws the app bar.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final body = ListenableBuilder(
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
              child: messages.isEmpty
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
                  : RefreshIndicator(
                      onRefresh: viewModel.load.execute,
                      child: ListView.separated(
                        itemCount: messages.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) => _MessageRow(message: messages[i], now: viewModel.clock()),
                      ),
                    ),
            ),
          ],
        );
      },
    );
    if (embedded) return body;
    return Scaffold(appBar: AppBar(title: const Text('Messages')), body: body);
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
    );
  }
}

/// One message: its kind as a badge and when on the right, who and what it
/// was about, then how it went (#142).
class _MessageRow extends StatelessWidget {
  const _MessageRow({required this.message, required this.now});

  final FamilyMessage message;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final kind = m.triggerWords.toLowerCase();
    final tone = kind.contains('level')
        ? BadgeTone.accent
        : kind.contains('login')
            ? BadgeTone.neutral
            : kind.contains('plan') || kind.contains('usage') || kind.contains('renewal')
                ? BadgeTone.warning
                : BadgeTone.brand;
    final about = m.about;
    return Material(
      color: AppColors.bgSurface,
      child: InkWell(
      key: Key('family-message-${m.id}'),
      onTap: () => showMessageDetail(context, m),
      child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(child: StatusBadge(words: m.triggerWords, tone: tone)),
              const Spacer(),
              Text(
                _when(m.createdAt, now),
                key: Key('family-message-when-${m.id}'),
                style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.space1),
          Text(about == null || about.isEmpty ? m.studentName : '${m.studentName} · $about', style: AppText.label),
          Text(
            m.deliveryWords,
            key: Key('family-message-delivery-${m.id}'),
            style: AppText.secondary.copyWith(color: m.failed ? AppColors.textDanger : null),
          ),
        ],
      ),
      ),
      ),
    );
  }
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
