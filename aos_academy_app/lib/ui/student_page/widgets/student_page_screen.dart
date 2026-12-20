// AOS26: A-08 Student page (ticket #10): details, the growth graph, the marks
// table (test, date, level, marks, time), certificates and level changes.
// The menu has Edit, Send login again and Delete (#11), Change level (#12),
// and Archive or Unarchive (#92, A-07).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student_page.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../core/themes/app_theme.dart';
import '../../core/action_outcome.dart';
import '../../core/command_api_error.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/login_once_view.dart';
import '../../core/ui/snackbar.dart';
import '../../change_level/show_change_level.dart';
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
                      _Details(detail: page.detail),
                      const _Title('Growth'),
                      if (page.results.isEmpty)
                        const Text('No finished tests yet.', key: Key('student-no-results'), style: AppText.secondary)
                      else ...[
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSizes.space4),
                            child: GrowthGraph(results: page.results),
                          ),
                        ),
                        const _Title('Marks'),
                        _MarksTable(results: page.results),
                      ],
                      if (page.certificates.isNotEmpty) ...[
                        const _Title('Certificates'),
                        for (final c in page.certificates)
                          ListTile(
                            key: Key('certificate-${c.id}'),
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.workspace_premium_outlined, color: AppColors.textAccent),
                            title: Text(c.title),
                            subtitle: Text([
                              c.levelName,
                              if (c.rankInLevel != null) 'Rank ${c.rankInLevel}',
                              formatDay(c.createdAt),
                            ].join(' · ')),
                          ),
                      ],
                      if (page.levelHistory.isNotEmpty) ...[
                        const _Title('Level changes'),
                        for (final h in page.levelHistory)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('${h.fromLevelName} to ${h.toLevelName}'),
                            subtitle: Text([formatDay(h.changedAt), if (h.note != null) h.note!].join(' · ')),
                          ),
                      ],
                      const SizedBox(height: AppSizes.space8),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// "Archived on 20 Dec 2026" above the details (A-07).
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

class _Details extends StatelessWidget {
  const _Details({required this.detail});

  final StudentDetail detail;

  @override
  Widget build(BuildContext context) {
    final s = detail.student;
    final rows = <(String, String?)>[
      ('Level', s.levelName),
      ('Status', s.statusWords),
      ('Roll number', s.rollNo),
      ("Father's name", detail.fatherName),
      ("Mother's name", detail.motherName),
      ('Parent phone', detail.parentPhone),
      ('WhatsApp', detail.whatsapp),
      ('Email', detail.email),
      ('Login', detail.hasLogin ? detail.username : 'No login yet'),
    ];
    return Column(
      key: const Key('student-details'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, value) in rows)
          if (value != null && value.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.space2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 120, child: Text(label, style: AppText.secondary)),
                  Expanded(child: Text(value, style: AppText.body)),
                ],
              ),
            ),
      ],
    );
  }
}

class _MarksTable extends StatelessWidget {
  const _MarksTable({required this.results});

  final List<StudentResult> results;

  @override
  Widget build(BuildContext context) {
    // Newest first in the table; the graph reads oldest to newest.
    final rows = results.reversed.toList();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        key: const Key('marks-table'),
        // A row opens that test's results (A-09 to A-12), with no tick boxes.
        showCheckboxColumn: false,
        headingTextStyle: AppText.label,
        dataTextStyle: AppText.body,
        columns: const [
          DataColumn(label: Text('Test')),
          DataColumn(label: Text('Date')),
          DataColumn(label: Text('Level')),
          DataColumn(label: Text('Marks'), numeric: true),
          DataColumn(label: Text('Time'), numeric: true),
        ],
        rows: [
          for (final r in rows)
            DataRow(
              key: ValueKey('marks-row-${r.assessmentId}'),
              onSelectChanged: (_) => Navigator.of(context).pushNamed(Routes.assessment(r.assessmentId)),
              cells: [
                DataCell(Text(r.name)),
                DataCell(Text(formatDay(r.takenAt))),
                DataCell(Text(r.levelName)),
                DataCell(Text(r.score == null ? '-' : '${r.score} / ${r.outOf}')),
                DataCell(Text('${formatDuration(r.timeTakenSeconds)}${r.autoSubmitted ? ' (time up)' : ''}')),
              ],
            ),
        ],
      ),
    );
  }
}

enum _Action { edit, level, login, archive, unarchive, delete }

/// Shows the server's refusal as it is, with one OK.
Future<void> _showRefusal(BuildContext context, String reason, Key key) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(reason, key: key, style: AppText.body),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );

/// Archive (#92, A-07): refused with the server's reason when something is
/// in progress, otherwise confirmed in the A-07 dialog.
Future<void> _archive(BuildContext context, StudentPageViewModel viewModel, StudentPage page) async {
  final name = page.detail.student.name;
  if (!page.canArchive.ok) {
    await _showRefusal(context, page.canArchive.reason ?? '', const Key('archive-blocked'));
    return;
  }
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Archive $name?'),
      content: const Text(
        "They can't log in, and one student place is freed. Their results and certificates are kept.",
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

/// Delete (#11): blocked with the server's reason, or confirmed by typing the
/// name exactly. After it, back to the list.
Future<void> _delete(BuildContext context, StudentPageViewModel viewModel, StudentPage page) async {
  final name = page.detail.student.name;
  if (!page.canDelete.ok) {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("$name can't be deleted"),
        content: Text(page.canDelete.reason ?? '', key: const Key('delete-blocked')),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))],
      ),
    );
    return;
  }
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
          const Text('This cannot be undone. Type the student\'s name to confirm.', style: AppText.body),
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
