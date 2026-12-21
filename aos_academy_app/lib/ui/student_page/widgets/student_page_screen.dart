// AOS26: A-09 Student page redesign (AD-24, ticket #84): header card,
// 4 summary tiles, growth graph, Tests (opens Attempt review), Level history
// (promotions and certificates) and Messages sent to this family.
// The ⋮ menu has Edit, Change level (#12), Send login again (#11),
// Archive or Unarchive (#92) by status, and Delete only when allowed.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/promote.dart';
import '../../../domain/models/student_page.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../change_level/show_change_level.dart';
import '../../core/action_outcome.dart';
import '../../core/command_api_error.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/login_once_view.dart';
import '../../core/ui/snackbar.dart';
import '../view_models/student_page_viewmodel.dart';
import 'growth_graph.dart';

class StudentPageScreen extends StatelessWidget {
  const StudentPageScreen({super.key, required this.viewModel});

  final StudentPageViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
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
                    _Action.edit => Navigator.of(context).pushNamed(Routes.editStudent, arguments: page.detail),
                    _Action.level => _changeLevel(context, viewModel),
                    _Action.login => _sendLoginAgain(context, viewModel),
                    _Action.archive => _archive(context, viewModel, page),
                    _Action.unarchive => _unarchive(context, viewModel, page),
                    _Action.delete => _delete(context, viewModel, page),
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: _Action.edit, key: Key('student-edit'), child: Text('Edit')),
                    const PopupMenuItem(
                      value: _Action.level,
                      key: Key('student-change-level'),
                      child: Text('Change level'),
                    ),
                    const PopupMenuItem(value: _Action.login, key: Key('student-login'), child: Text('Send login again')),
                    if (page.detail.student.archived)
                      const PopupMenuItem(value: _Action.unarchive, key: Key('student-unarchive'), child: Text('Unarchive'))
                    else
                      const PopupMenuItem(value: _Action.archive, key: Key('student-archive'), child: Text('Archive')),
                    if (page.canDelete.ok)
                      const PopupMenuItem(value: _Action.delete, key: Key('student-delete'), child: Text('Delete')),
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
              : RefreshIndicator(
                  onRefresh: viewModel.load.execute,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSizes.space4),
                    children: [
                      if (page.detail.archivedAt case final at?) _ArchivedBanner(at: at),
                      _HeaderCard(detail: page.detail),
                      const SizedBox(height: AppSizes.space3),
                      _SummaryTiles(results: page.results),
                      if (page.results.isNotEmpty) ...[
                        const _Title('Growth'),
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSizes.space4),
                            child: GrowthGraph(results: page.results),
                          ),
                        ),
                      ],
                      const _Title('Tests'),
                      _TestsList(results: page.results),
                      if (page.levelHistory.isNotEmpty || page.certificates.isNotEmpty) ...[
                        const _Title('Level history'),
                        _LevelHistoryList(levelHistory: page.levelHistory, certificates: page.certificates),
                      ],
                      const _Title('Messages sent'),
                      _MessagesList(messages: viewModel.messages, error: viewModel.messagesError),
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
  Widget build(BuildContext context) => Container(
        key: const Key('student-archived-banner'),
        margin: const EdgeInsets.only(bottom: AppSizes.space4),
        padding: const EdgeInsets.all(AppSizes.space3),
        decoration: BoxDecoration(
          color: AppColors.bgWarningSubtle,
          borderRadius: BorderRadius.circular(AppSizes.radius),
        ),
        child: Row(
          children: [
            const Icon(Icons.archive_outlined, color: AppColors.textWarning),
            const SizedBox(width: AppSizes.space2),
            Expanded(child: Text('Archived on ${formatDay(at)}', style: AppText.label)),
          ],
        ),
      );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSizes.space6, bottom: AppSizes.space2),
        child: Text(text, style: AppText.heading),
      );
}

/// Header card (A-09): name, level, roll no · status, parent · phone.
class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.detail});

  final StudentDetail detail;

  String? _firstNonEmpty(String? a, String? b) =>
      a != null && a.isNotEmpty ? a : (b != null && b.isNotEmpty ? b : null);

  @override
  Widget build(BuildContext context) {
    final s = detail.student;
    final parent = _firstNonEmpty(detail.fatherName, detail.motherName);
    final phone = _firstNonEmpty(detail.parentPhone, detail.whatsapp);
    final contact = [?parent, ?phone].join(' · ');

    return Card(
      key: const Key('student-details'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(s.name, style: AppText.title)),
                Text(s.levelName, style: AppText.label.copyWith(color: AppColors.textBrand)),
              ],
            ),
            const SizedBox(height: AppSizes.space1),
            Text('${s.rollNo} · ${s.statusWords}', style: AppText.secondary),
            if (contact.isNotEmpty) ...[
              const SizedBox(height: AppSizes.space1),
              Text(contact, style: AppText.secondary),
            ],
          ],
        ),
      ),
    );
  }
}

/// 4 tiles (A-09): tests taken, average marks, average accuracy, last test.
class _SummaryTiles extends StatelessWidget {
  const _SummaryTiles({required this.results});

  final List<StudentResult> results;

  String _avgMarks() {
    final scored = [for (final r in results) if (r.score != null && r.outOf > 0) r];
    if (scored.isEmpty) return '—';
    final avgScore = scored.map((r) => r.score!).reduce((a, b) => a + b) / scored.length;
    final avgOutOf = scored.map((r) => r.outOf).reduce((a, b) => a + b) / scored.length;
    return '${formatNumber(avgScore)}/${formatNumber(avgOutOf)}';
  }

  String _avgAccuracy() {
    final accs = [for (final r in results) if (r.accuracyPercent != null) r.accuracyPercent!];
    if (accs.isEmpty) return '—';
    final avg = accs.reduce((a, b) => a + b) / accs.length;
    return '${formatNumber(avg)}%';
  }

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ('${results.length}', 'tests'),
      (_avgMarks(), 'avg'),
      (_avgAccuracy(), 'acc.'),
      (results.isEmpty ? '—' : formatMonth(results.last.takenAt), 'last'),
    ];
    return Row(
      key: const Key('student-tiles'),
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSizes.space2),
          Expanded(
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSizes.space3, horizontal: AppSizes.space2),
                child: Column(
                  children: [
                    Text(tiles[i].$1, style: AppText.heading, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: AppSizes.space1),
                    Text(tiles[i].$2, style: AppText.secondary),
                  ],
                ),
              ),
            ),
          ),
        ],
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
    return Column(
      key: const Key('student-tests'),
      children: [
        for (final r in rows)
          ListTile(
            key: Key('test-row-${r.attemptId}'),
            contentPadding: EdgeInsets.zero,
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
            trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
            onTap: () => Navigator.of(context).pushNamed(Routes.attemptReview(r.attemptId)),
          ),
      ],
    );
  }
}

/// Level history (A-09): promotions with date and certificate, plus any
/// competition certificates.
class _LevelHistoryList extends StatelessWidget {
  const _LevelHistoryList({required this.levelHistory, required this.certificates});

  final List<LevelChange> levelHistory;
  final List<StudentCertificate> certificates;

  @override
  Widget build(BuildContext context) {
    final promoCertIds = <int>{};
    final rows = <Widget>[];

    for (final h in levelHistory) {
      final cert = certificates
          .where((c) => !promoCertIds.contains(c.id) && c.title == 'Promoted to ${h.toLevelName}')
          .firstOrNull;
      if (cert != null) promoCertIds.add(cert.id);
      rows.add(
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            cert != null ? Icons.workspace_premium_outlined : Icons.trending_up,
            color: cert != null ? AppColors.textAccent : AppColors.textBrand,
          ),
          title: Text('${h.fromLevelName} > ${h.toLevelName}', style: AppText.label),
          subtitle: Text(
            [
              formatDay(h.changedAt),
              if (h.note != null && h.note!.isNotEmpty) h.note!,
              if (cert != null) 'Certificate',
            ].join(' · '),
            style: AppText.secondary,
          ),
        ),
      );
    }

    for (final c in certificates) {
      if (promoCertIds.contains(c.id)) continue;
      rows.add(
        ListTile(
          key: Key('certificate-${c.id}'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.workspace_premium_outlined, color: AppColors.textAccent),
          title: Text(c.title, style: AppText.label),
          subtitle: Text(
            [
              c.levelName,
              if (c.rankInLevel != null) 'Rank ${c.rankInLevel}',
              formatDay(c.createdAt),
            ].join(' · '),
            style: AppText.secondary,
          ),
        ),
      );
    }

    return Column(children: rows);
  }
}

/// Messages sent to this family (A-09): In-app · Seen / Not seen, or Email · Sent.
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
          ),
      ],
    );
  }
}

enum _Action { edit, level, login, archive, unarchive, delete }

/// Shows the server's refusal as it is, with one OK, under [title] if given.
Future<void> _showRefusal(BuildContext context, String reason, Key key, {String? title}) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: title == null ? null : Text(title),
        content: Text(reason, key: key, style: AppText.body),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );

/// Archive (#92, #93, A-07): refused with the server's reason while they hold
/// a paid competition place whose results aren't out; otherwise confirmed in
/// the A-07 dialog, which says what else the archive does.
Future<void> _archive(BuildContext context, StudentPageViewModel viewModel, StudentPage page) async {
  final name = page.detail.student.name;
  if (!page.canArchive.ok) {
    await _showRefusal(
      context,
      page.canArchive.reason ?? '',
      const Key('archive-blocked'),
      title: "Can't archive $name yet",
    );
    return;
  }
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Archive $name?'),
      content: const Text(
        "They can't log in, and one student place is freed. This also takes them out of tests they "
        "haven't started (the credit comes back) and withdraws unpaid competition entries. "
        'Their results and certificates are kept.',
        key: Key('archive-explain'),
        style: AppText.body,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(
          key: const Key('archive-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Archive'),
        ),
      ],
    ),
  );
  if (sure != true || !context.mounted) return;
  await runAndReport(context, viewModel.archive, success: (_) => '$name is archived.');
}

/// Unarchive (#92): back as Active; at the student limit the server's reason
/// shows in a dialog, so the academy can read the ways out.
Future<void> _unarchive(BuildContext context, StudentPageViewModel viewModel, StudentPage page) async {
  final name = page.detail.student.name;
  await viewModel.unarchive.execute();
  if (!context.mounted) return;
  if (viewModel.unarchive.completed) {
    showMessage(context, '$name is back.');
  } else {
    await _showRefusal(context, viewModel.unarchive.errorMessage ?? '', const Key('unarchive-blocked'));
  }
}

Future<void> _changeLevel(BuildContext context, StudentPageViewModel viewModel) async {
  final changed = await showChangeLevel(
    context,
    studentIds: [viewModel.studentId],
    currentLevel: viewModel.page?.detail.student.level,
  );
  if (changed != null && context.mounted) showMessage(context, levelChangedWords(changed));
}

Future<void> _sendLoginAgain(BuildContext context, StudentPageViewModel viewModel) async {
  final login = await runAndReport(context, viewModel.sendLoginAgain);
  if (login != null && context.mounted) {
    await showLoginOnce(context, studentName: viewModel.page?.detail.student.name ?? 'Student', login: login);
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
          const Text("This cannot be undone. Type the student's name to confirm.", style: AppText.body),
          const SizedBox(height: AppSizes.space3),
          TextField(
            key: const Key('delete-name'),
            controller: _typed,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: widget.name),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          key: const Key('delete-confirm'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.bgDanger),
          onPressed: ok ? () => Navigator.of(context).pop(_typed.text) : null,
          child: const Text('Delete'),
        ),
      ],
    );
  }
}
