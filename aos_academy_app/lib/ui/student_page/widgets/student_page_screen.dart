// AOS26: A-08 Student page (ticket #10): details, the growth graph, the marks
// table (test, date, level, marks, time), certificates and level changes.
// The menu has Edit, Send login again and Delete (#11), and Change level (#12).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student_page.dart';
import '../../../routing/routes.dart';
import '../../../utils/result.dart';
import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/error_message.dart';
import '../../core/ui/login_once_view.dart';
import '../../change_level/widgets/change_level_sheet.dart';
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
                    _Action.delete => _delete(context, viewModel, page),
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: _Action.edit, key: Key('student-edit'), child: Text('Edit')),
                    PopupMenuItem(value: _Action.level, key: Key('student-change-level'), child: Text('Change level')),
                    PopupMenuItem(value: _Action.login, key: Key('student-login'), child: Text('Send login again')),
                    PopupMenuItem(value: _Action.delete, key: Key('student-delete'), child: Text('Delete')),
                  ],
                ),
            ],
          ),
          body: page == null
              ? (viewModel.load.running
                  ? const Center(child: CircularProgressIndicator())
                  : Padding(
                      padding: const EdgeInsets.all(AppSizes.space6),
                      child: Center(
                        child: ErrorMessage(
                          message: viewModel.loadError ?? 'Something went wrong. Please try again.',
                          retryKey: const Key('student-retry'),
                          onRetry: viewModel.load.execute,
                        ),
                      ),
                    ))
              : RefreshIndicator(
                  onRefresh: viewModel.load.execute,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSizes.space4),
                    children: [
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

String _minutes(int? seconds) {
  if (seconds == null) return '-';
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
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
            DataRow(cells: [
              DataCell(Text(r.name)),
              DataCell(Text(formatDay(r.takenAt))),
              DataCell(Text(r.levelName)),
              DataCell(Text(r.score == null ? '-' : '${r.score} / ${r.outOf}')),
              DataCell(Text('${_minutes(r.timeTakenSeconds)}${r.autoSubmitted ? ' (time up)' : ''}')),
            ]),
        ],
      ),
    );
  }
}

enum _Action { edit, level, login, delete }

void _snack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<void> _changeLevel(BuildContext context, StudentPageViewModel viewModel) async {
  final changed = await showChangeLevel(context, viewModel.changeLevel());
  if (changed != null && context.mounted) _snack(context, levelChangedWords(changed));
}

Future<void> _sendLoginAgain(BuildContext context, StudentPageViewModel viewModel) async {
  await viewModel.sendLoginAgain.execute();
  if (!context.mounted) return;
  switch (viewModel.sendLoginAgain.result) {
    case Ok(:final value):
      await showLoginOnce(context, studentName: viewModel.page?.detail.student.name ?? 'Student', login: value);
    default:
      final error = viewModel.actionError(viewModel.sendLoginAgain);
      if (error != null) _snack(context, error);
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
  if (typed == null) return;
  await viewModel.delete.execute(typed);
  if (!context.mounted) return;
  if (viewModel.delete.completed) {
    _snack(context, '$name is deleted.');
    Navigator.of(context).pop();
  } else {
    final error = viewModel.actionError(viewModel.delete);
    if (error != null) _snack(context, error);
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
