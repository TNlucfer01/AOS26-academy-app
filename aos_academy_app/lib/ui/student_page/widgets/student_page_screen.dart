// AOS26: A-09 Student page redesign (AD-24, ticket #84): header card,
// 4 summary tiles, growth graph, Tests (opens Attempt review), Level history
// (promotions) and Messages sent to this family.
// The ⋮ menu has Edit, Change level (#12), Send login again (#11),
// Archive or Unarchive (#92) by status, and Delete only when allowed.

import 'package:material_ui/material_ui.dart';

import '../../core/ui/dialog_button.dart';
import '../../core/ui/list_sheet.dart';
import '../../family_messages/widgets/message_detail_sheet.dart';
import '../../../domain/models/promote.dart';
import '../../../domain/models/student_group.dart';
import '../../../domain/models/student_page.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../../utils/text.dart';
import '../../../utils/whatsapp.dart';
import '../../change_level/show_change_level.dart';
import '../../core/action_outcome.dart';
import '../../core/command_api_error.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/callout.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/login_once_view.dart';
import '../../core/ui/refresh_view.dart';
import '../../core/ui/refusal_panel.dart';
import '../../core/ui/section_title.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/stat_tile.dart';
import '../view_models/student_page_viewmodel.dart';
import 'growth_graph.dart';
import 'send_login_dialog.dart';
import 'strong_weak_sums.dart';

class StudentPageScreen extends StatelessWidget {
  const StudentPageScreen({super.key, required this.viewModel});

  final StudentPageViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load, viewModel.moveToGroup]),
      builder: (context, _) {
        final page = viewModel.page;
        return Scaffold(
          appBar: AppBar(
            title: Text(page?.detail.student.name ?? 'Student'),
            actions: [
              if (page != null)
                PopupMenuButton<_Action>(
                  key: const Key('student-menu'),
                  onSelected: (action) => switch (action) {
                    _Action.archive => _archive(context, viewModel, page),
                    _Action.unarchive => _unarchive(context, viewModel, page),
                    _Action.delete => _delete(context, viewModel, page),
                  },
                  // Change level, Send login and Edit are buttons on the page
                  // now (#143); the menu keeps what is used rarely.
                  itemBuilder: (_) => [
                    if (page.detail.student.archived)
                      const PopupMenuItem(value: _Action.unarchive, key: Key('student-unarchive'), child: Text('Make active again'))
                    else
                      const PopupMenuItem(value: _Action.archive, key: Key('student-archive'), child: Text('Make inactive')),
                    // Apart and in red: it can't be undone.
                    if (page.canDelete.ok) ...[
                      const PopupMenuDivider(),
                      const PopupMenuItem(
                        value: _Action.delete,
                        key: Key('student-delete'),
                        child: Text('Delete', style: TextStyle(color: AppColors.textDanger)),
                      ),
                    ],
                  ],
                ),
            ],
          ),
          body: page == null
              ? AsyncLoadView(
                  running: viewModel.load.running,
                  error: viewModel.loadError,
                  retryKey: const Key('student-retry'),
                  onRetry: viewModel.load.execute,
                )
              : RefreshView(
                  error: viewModel.loadError,
                  errorWords: "Couldn't refresh. Showing what loaded before.",
                  onRefresh: viewModel.load.execute,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSizes.space4),
                    children: [
                      if (page.detail.archivedAt case final at?) _ArchivedBanner(at: at),
                      _HeaderCard(detail: page.detail, onPhone: () => _contact(context, viewModel, page.detail)),
                      if (viewModel.groups case final groups?) ...[
                        const SizedBox(height: AppSizes.space3),
                        _GroupCard(
                          group: groups.group(groups.groupIdOf(viewModel.studentId)),
                          onTap: viewModel.moveToGroup.running
                              ? null
                              : () => _changeGroup(context, viewModel, page.detail.student.name, groups),
                        ),
                      ],
                      const SizedBox(height: AppSizes.space3),
                      _ActionTiles(
                        onChangeLevel: () => showChangeLevel(context, [page.detail.student]),
                        onSendLogin: () => _sendLoginAgain(context, viewModel, page),
                        onEdit: () => Navigator.of(context).pushNamed(Routes.editStudent, arguments: page.detail),
                      ),
                      const SizedBox(height: AppSizes.space3),
                      _Overview(page: page, viewModel: viewModel),
                      const SizedBox(height: AppSizes.space8),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// "Archived on 20 Dec 2026" above the header card (A-07).
class _ArchivedBanner extends StatelessWidget {
  const _ArchivedBanner({required this.at});

  final DateTime at;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSizes.space4),
        child: Callout(
          key: const Key('student-archived-banner'),
          icon: Icons.archive_outlined,
          child: Text('Inactive since ${formatDay(at)}', style: AppText.label),
        ),
      );
}

/// Header card (A-09): name, level, roll no · status, parent · phone.
class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.detail, required this.onPhone});

  final StudentDetail detail;
  final VoidCallback onPhone;

  @override
  Widget build(BuildContext context) {
    final s = detail.student;
    final parent = detail.parent;
    final phone = detail.phone;

    // As in the redesign (#143): initials, name, roll no and status, the
    // parent and phone, and the level as a badge.
    return AppCard(
      key: const Key('student-details'),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.bgBrandMuted, shape: BoxShape.circle),
              child: Text(
                initialsOf(s.name),
                style: AppText.title.copyWith(color: Palette.blue700),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: AppText.title),
                Text('${s.rollNo} · ${s.statusWords}', style: AppText.secondary),
                if (parent != null) Text(parent, style: AppText.secondary),
                if (phone != null)
                  InkWell(
                    key: const Key('student-phone'),
                    onTap: onPhone,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.call_outlined, size: 16, color: AppColors.textBrand),
                          const SizedBox(width: AppSizes.space1),
                          Flexible(child: Text(phone, style: AppText.secondary.copyWith(color: AppColors.textBrand))),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.space2),
          StatusBadge(words: s.levelName, tone: BadgeTone.brand),
        ],
      ),
    );
  }
}

/// The student's group (AD-39), and the way to change it.
class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.onTap});

  /// Null when they are in none.
  final StudentGroup? group;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: ListTile(
          key: const Key('student-group'),
          leading: const Icon(Icons.groups_outlined, color: AppColors.textBrand),
          title: Text(group?.name ?? 'Not in a group', style: AppText.label),
          subtitle: const Text('Group', style: AppText.secondary),
          trailing: const Text('Change', style: TextStyle(color: AppColors.textBrand)),
          onTap: onTap,
        ),
      );
}

Future<void> _changeGroup(BuildContext context, StudentPageViewModel viewModel, String name, GroupList groups) {
  final now = groups.groupIdOf(viewModel.studentId);
  Future<void> move(BuildContext sheet, int? id, String done) async {
    Navigator.of(sheet).pop();
    if (id == now) return;
    await runAndReport1(context, viewModel.moveToGroup, id, success: (_) => done);
  }

  ListTile choice(BuildContext sheet, int? id, String words, String done) => ListTile(
        key: Key('student-group-${id ?? 'none'}'),
        contentPadding: EdgeInsets.zero,
        title: Text(words, style: AppText.label),
        trailing: id == now ? const Icon(Icons.check, color: AppColors.textBrand) : null,
        onTap: () => move(sheet, id, done),
      );

  return showListSheet(
    context,
    title: "$name's group",
    children: (sheet) => [
      for (final g in groups.groups) choice(sheet, g.id, g.name, '$name is now in ${g.name}.'),
      choice(sheet, null, 'Not in a group', '$name is not in a group now.'),
    ],
  );
}

/// Call the parent, or open their WhatsApp chat.
Future<void> _contact(BuildContext context, StudentPageViewModel viewModel, StudentDetail detail) {
  final phone = detail.phone ?? '';
  final whatsapp = detail.whatsappNumber ?? '';
  Future<void> open(BuildContext sheet, Future<bool> Function() action, String failed) async {
    Navigator.of(sheet).pop();
    if (!await action() && context.mounted) showMessage(context, failed, failed: true);
  }

  return showListSheet(
    context,
    title: 'Contact the parent',
    children: (sheet) => [
      ListTile(
        key: const Key('contact-call'),
        leading: const Icon(Icons.call_outlined),
        title: Text('Call $phone'),
        onTap: () => open(sheet, () => viewModel.call(phone), "Couldn't start the call."),
      ),
      ListTile(
        key: const Key('contact-whatsapp'),
        leading: const Icon(Icons.chat_outlined),
        title: Text('WhatsApp $whatsapp'),
        onTap: () => open(sheet, () => viewModel.openWhatsApp(whatsapp), noWhatsAppMessage),
      ),
    ],
  );
}

/// The tiles and the tabs under them; a tile can switch the tab.
class _Overview extends StatefulWidget {
  const _Overview({required this.page, required this.viewModel});

  final StudentPage page;
  final StudentPageViewModel viewModel;

  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  var _tab = 0;

  void _show(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SummaryTiles(page: widget.page, onTab: _show),
          const SizedBox(height: AppSizes.space3),
          _Sections(page: widget.page, viewModel: widget.viewModel, tab: _tab, onTab: _show),
        ],
      );
}

/// 4 tiles (A-09): tests taken, average marks, average accuracy, last test.
class _SummaryTiles extends StatelessWidget {
  const _SummaryTiles({required this.page, required this.onTab});

  final StudentPage page;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final results = page.results;
    final score = page.averageScore;
    final accuracy = page.averageAccuracy;
    final last = results.isEmpty ? null : results.last;
    return StatTileRow(
      key: const Key('student-tiles'),
      tiles: [
        StatTile(
          key: const Key('student-tile-tests'),
          value: '${results.length}',
          label: 'Tests',
          onTap: () => onTab(0),
        ),
        // One number, as in the design ("42.5 avg").
        StatTile(
          key: const Key('student-tile-avg'),
          value: score == null ? '—' : formatNumber(score),
          label: 'Average marks',
          onTap: () => onTab(1),
        ),
        StatTile(
          key: const Key('student-tile-acc'),
          value: accuracy == null ? '—' : formatPercent(accuracy),
          label: 'Correct answers',
          onTap: () => onTab(1),
        ),
        StatTile(
          key: const Key('student-tile-last'),
          value: last == null ? '—' : formatMonth(last.takenAt),
          label: 'Last test',
          onTap: last == null ? null : () => Navigator.of(context).pushNamed(Routes.attemptReview(last.attemptId)),
        ),
      ],
    );
  }
}

/// Tests list (A-09): newest first; tapping a row opens Attempt review (#82).
class _TestsList extends StatelessWidget {
  const _TestsList({required this.results});

  final List<StudentResult> results;

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return const Text('No tests taken yet.', key: Key('student-no-results'), style: AppText.secondary);
    }
    final rows = results.reversed.toList();
    return AppCard(
      key: const Key('student-tests'),
      padding: EdgeInsets.zero,
      child: Column(
      children: [
        for (final r in rows)
          ListTile(
            key: Key('test-row-${r.attemptId}'),
            title: Text(r.name, style: AppText.label),
            subtitle: Text(
              [
                formatDay(r.takenAt),
                r.levelName,
                r.score == null ? '-' : '${r.score}/${r.outOf}',
                '${formatDuration(r.timeTakenSeconds)}${r.autoSubmitted ? ' (time up)' : ''}',
              ].join(' · '),
              style: AppText.secondary,
            ),
            trailing: switch (r.accuracyBand) {
              null => const Icon(Icons.chevron_right, color: AppColors.textMuted),
              final band => StatusBadge(
                  words: formatPercent(r.accuracyPercent!),
                  tone: switch (band) {
                    AccuracyBand.good => BadgeTone.success,
                    AccuracyBand.warning => BadgeTone.warning,
                    AccuracyBand.danger => BadgeTone.danger,
                  },
                ),
            },
            onTap: () => Navigator.of(context).pushNamed(Routes.attemptReview(r.attemptId)),
          ),
      ],
      ),
    );
  }
}

/// Level history (A-09): each promotion with its date and reason.
class _LevelHistoryList extends StatelessWidget {
  const _LevelHistoryList({required this.levelHistory});

  final List<LevelChange> levelHistory;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final change in levelHistory)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.trending_up, color: AppColors.textBrand),
              title: Text('${change.fromLevelName} > ${change.toLevelName}', style: AppText.label),
              subtitle: Text(
                [
                  formatDay(change.changedAt),
                  if (change.note != null && change.note!.isNotEmpty) change.note!,
                ].join(' · '),
                style: AppText.secondary,
              ),
            ),
        ],
      );
}

/// Messages sent to this family (A-09): Student app · Seen / Not seen, or Email · Sent.
class _MessagesList extends StatelessWidget {
  const _MessagesList({required this.messages, this.error});

  final List<FamilyMessage> messages;
  final String? error;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Text(error!, key: const Key('student-messages-error'), style: AppText.error);
    }
    if (messages.isEmpty) {
      return const Text('No messages sent yet.', key: Key('student-no-messages'), style: AppText.secondary);
    }
    return Column(
      children: [
        for (final m in messages)
          ListTile(
            key: Key('student-message-${m.id}'),
            contentPadding: EdgeInsets.zero,
            title: Text(m.about ?? m.triggerWords, style: AppText.label),
            subtitle: Text(
              '${m.deliveryWords} · ${formatDayTime(m.createdAt)}',
              style: AppText.secondary.copyWith(color: m.failed ? AppColors.textDanger : null),
            ),
            // The text as the family got it (#132), as on Messages.
            onTap: () => showMessageDetail(context, m),
          ),
      ],
    );
  }
}

enum _Action { archive, unarchive, delete }

/// Shows the server's refusal as it is, with one OK, under [title] if given.
Future<void> _showRefusal(BuildContext context, String reason, Key key, {String? title}) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: title == null ? null : Text(title),
        content: Text(reason, key: key, style: AppText.body),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );

/// What making a student inactive does, one short line each (AD-33).
const _inactiveMeans = [
  "They can't log in.",
  'You get one student place back.',
  "They leave tests they haven't started, and those credits come back.",
  "They leave competitions that aren't paid for.",
  'Their results are kept.',
];

/// Archive (#92, #93, A-07): refused with the server's reason while they hold
/// a paid competition place whose results aren't out; otherwise confirmed in
/// the A-07 dialog, which says what else the archive does.
Future<void> _archive(BuildContext context, StudentPageViewModel viewModel, StudentPage page) async {
  final name = page.detail.student.name;
  if (viewModel.archiveRefusal case final reason?) {
    await _showRefusal(context, reason, const Key('archive-blocked'), title: "Can't make $name inactive yet");
    return;
  }
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Make $name inactive?'),
      content: SingleChildScrollView(
        key: const Key('archive-explain'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in _inactiveMeans)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.space2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ExcludeSemantics(child: Text('•  ', style: AppText.body)),
                    Expanded(child: Text(line, style: AppText.body)),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(
          key: const Key('archive-confirm'),
          style: dialogButtonStyle(),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Make inactive'),
        ),
      ],
    ),
  );
  if (sure != true || !context.mounted) return;
  await runAndReport(context, viewModel.archive, success: (_) => '$name is now inactive.');
}

/// Unarchive (#92): back as Active; at the student limit the server's reason
/// shows in a dialog, so the academy can read the ways out.
Future<void> _unarchive(BuildContext context, StudentPageViewModel viewModel, StudentPage page) async {
  final name = page.detail.student.name;
  await viewModel.unarchive.execute();
  if (!context.mounted) return;
  if (viewModel.unarchive.completed) {
    showMessage(context, '$name is active again.');
  } else {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        content: RefusalPanel(key: const Key('unarchive-blocked'), refusal: viewModel.unarchive.refusal!),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );
  }
}

/// Send login (#11): asks where it goes (AD-35), then shows it once.
Future<void> _sendLoginAgain(BuildContext context, StudentPageViewModel viewModel, StudentPage page) async {
  final channels = await askLoginChannels(context, page);
  if (channels == null || !context.mounted) return;
  final login = await runAndReport1(context, viewModel.sendLoginAgain, channels);
  if (login != null && context.mounted) {
    await showLoginOnce(context, studentName: page.detail.student.name, login: login);
  }
}

/// Delete (#11): confirmed by typing the name exactly. After it, back to the list.
Future<void> _delete(BuildContext context, StudentPageViewModel viewModel, StudentPage page) async {
  final name = page.detail.student.name;
  final typed = await showDialog<String>(context: context, builder: (_) => _ConfirmDelete(viewModel: viewModel, name: name));
  if (typed == null || !context.mounted) return;
  await runAndReport1(context, viewModel.delete, typed, success: (_) => '$name is deleted.');
  if (viewModel.delete.completed && context.mounted) {
    Navigator.of(context).pop();
  }
}

class _ConfirmDelete extends StatefulWidget {
  const _ConfirmDelete({required this.viewModel, required this.name});

  final StudentPageViewModel viewModel;
  final String name;

  @override
  State<_ConfirmDelete> createState() => _ConfirmDeleteState();
}

class _ConfirmDeleteState extends State<_ConfirmDelete> {
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ok = widget.viewModel.nameMatches(_typed.text);
    return AlertDialog(
      title: Text('Delete ${widget.name}?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('This removes ${widget.name} and all their results for good. Type their name to confirm.', style: AppText.body),
          const SizedBox(height: AppSizes.space3),
          TextField(
            key: const Key('delete-name'),
            controller: _typed,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: 'Name', hintText: widget.name),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          key: const Key('delete-confirm'),
          style: dialogButtonStyle(danger: true),
          onPressed: ok ? () => Navigator.of(context).pop(_typed.text) : null,
          child: const Text('Delete for good'),
        ),
      ],
    );
  }
}

/// Change level, Send login and Edit as three tiles under the header (#143).
class _ActionTiles extends StatelessWidget {
  const _ActionTiles({required this.onChangeLevel, required this.onSendLogin, required this.onEdit});

  final VoidCallback onChangeLevel;
  final VoidCallback onSendLogin;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    Widget tile(Key key, IconData icon, String label, VoidCallback onTap) => Expanded(
          child: Material(
            color: AppColors.bgSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
              side: const BorderSide(color: AppColors.borderSubtle),
            ),
            child: InkWell(
              key: key,
              customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSizes.space2, horizontal: AppSizes.space1),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: Palette.blue700, size: 22),
                      const SizedBox(height: AppSizes.space1),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppText.caption.copyWith(color: Palette.blue700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tile(const Key('student-change-level'), Icons.trending_up, 'Change level', onChangeLevel),
        const SizedBox(width: AppSizes.space2),
        tile(const Key('student-login'), Icons.key_outlined, 'Send login', onSendLogin),
        const SizedBox(width: AppSizes.space2),
        tile(const Key('student-edit'), Icons.edit_outlined, 'Edit', onEdit),
      ],
    );
  }
}

/// Tests, Growth and Messages as tabs instead of one long page (#143).
/// Growth holds the graph and the level history.
class _Sections extends StatefulWidget {
  const _Sections({required this.page, required this.viewModel, required this.tab, required this.onTab});

  final StudentPage page;
  final StudentPageViewModel viewModel;
  final int tab;
  final ValueChanged<int> onTab;

  @override
  State<_Sections> createState() => _SectionsState();
}

class _SectionsState extends State<_Sections> {
  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    final tab = widget.tab;
    const tabs = ['Tests', 'Progress', 'Messages'];
    final body = switch (tab) {
      0 => _TestsList(results: page.results),
      1 => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (page.results.isNotEmpty) AppCard(child: GrowthGraph(results: page.results)),
            if (widget.viewModel.sums case final sums?) ...[
              const SizedBox(height: AppSizes.space3),
              StrongWeakSums(sums: sums),
            ],
            if (page.levelHistory.isNotEmpty) ...[
              const SectionTitle('Level history'),
              _LevelHistoryList(levelHistory: page.levelHistory),
            ],
            if (page.results.isEmpty && page.levelHistory.isEmpty)
              const Text('No progress to show yet.', key: Key('student-no-growth'), style: AppText.secondary),
          ],
        ),
      _ => _MessagesList(messages: widget.viewModel.messages, error: widget.viewModel.messagesError),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.space1),
          decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: Semantics(
                    selected: tab == i,
                    button: true,
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        key: Key('student-tab-${tabs[i].toLowerCase()}'),
                        borderRadius: BorderRadius.circular(AppSizes.radius),
                        onTap: () => widget.onTab(i),
                        // Looks 40 px tall, and takes a tap on all 48 of the grey bar.
                        child: Container(
                          height: 40,
                          margin: const EdgeInsets.symmetric(vertical: (AppSizes.buttonHeight - 40) / 2),
                          decoration: BoxDecoration(
                            color: tab == i ? AppColors.bgSurface : null,
                            borderRadius: BorderRadius.circular(AppSizes.radius),
                          ),
                          child: Center(
                            child: Text(
                              tabs[i],
                              style: AppText.secondary.copyWith(fontWeight: FontWeight.w600, color: tab == i ? AppColors.textPrimary : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.space3),
        body,
      ],
    );
  }
}
