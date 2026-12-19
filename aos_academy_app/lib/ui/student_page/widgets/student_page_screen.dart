// AOS26: A-08 Student page (ticket #10): details, the growth graph, the marks
// table (test, date, level, marks, time), certificates and level changes.
// Edit, Send login again and Delete come with #11; Change level with #12.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student_page.dart';
import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/error_message.dart';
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
          appBar: AppBar(title: Text(page?.detail.student.name ?? 'Student')),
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
