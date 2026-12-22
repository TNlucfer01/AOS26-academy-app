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
import '../../core/ui/app_card.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/callout.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/login_once_view.dart';
import '../../core/ui/section_title.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/stat_tile.dart';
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
                    _Action.archive => _archive(context, viewModel, page),
                    _Action.unarchive => _unarchive(context, viewModel, page),
                    _Action.delete => _delete(context, viewModel, page),
                  },
                  // Change level, Send login and Edit are buttons on the page
                  // now (#143); the menu keeps what is used rarely.
                  itemBuilder: (_) => [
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
                      _ActionTiles(
                        onChangeLevel: () => _changeLevel(context, viewModel),
                        onSendLogin: () => _sendLoginAgain(context, viewModel),
                        onEdit: () => Navigator.of(context).pushNamed(Routes.editStudent, arguments: page.detail),
                      ),
                      const SizedBox(height: AppSizes.space3),
                      _SummaryTiles(results: page.results),
                      const SizedBox(height: AppSizes.space3),
                      _Sections(page: page, viewModel: viewModel),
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
          child: Text('Archived on ${formatDay(at)}', style: AppText.label),
        ),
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

    final initials = s.name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();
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
                initials,
                style: const TextStyle(
                  fontFamily: AppText.fontFamily,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Palette.blue700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: AppText.title.copyWith(fontSize: 20)),
                Text('${s.rollNo} · ${s.statusWords}', style: AppText.secondary),
                if (contact.isNotEmpty) Text(contact, style: AppText.secondary),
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
    return StatTileRow(
      key: const Key('student-tiles'),
      tiles: [for (final (value, label) in tiles) StatTile(value: value, label: label)],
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
            trailing: r.accuracyPercent == null
                ? const Icon(Icons.chevron_right, color: AppColors.textMuted)
                : StatusBadge(
                    words: '${formatNumber(r.accuracyPercent!)}%',
                    tone: r.accuracyPercent! >= 75
                        ? BadgeTone.success
                        : r.accuracyPercent! >= 50
                            ? BadgeTone.warning
                            : BadgeTone.danger,
                  ),
            onTap: () => Navigator.of(context).pushNamed(Routes.attemptReview(r.attemptId)),
          ),
      ],
      ),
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
                        style: AppText.label.copyWith(fontSize: 13, color: Palette.blue700),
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
  const _Sections({required this.page, required this.viewModel});

  final StudentPage page;
  final StudentPageViewModel viewModel;

  @override
  State<_Sections> createState() => _SectionsState();
}

class _SectionsState extends State<_Sections> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    const tabs = ['Tests', 'Growth', 'Messages'];
    final body = switch (_tab) {
      0 => _TestsList(results: page.results),
      1 => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (page.results.isNotEmpty) AppCard(child: GrowthGraph(results: page.results)),
            if (page.levelHistory.isNotEmpty || page.certificates.isNotEmpty) ...[
              const SectionTitle('Level history'),
              _LevelHistoryList(levelHistory: page.levelHistory, certificates: page.certificates),
            ],
            if (page.results.isEmpty && page.levelHistory.isEmpty && page.certificates.isEmpty)
              const Text('No growth to show yet.', key: Key('student-no-growth'), style: AppText.secondary),
          ],
        ),
      _ => _MessagesList(messages: widget.viewModel.messages, error: widget.viewModel.messagesError),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSizes.space1),
          decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: Semantics(
                    selected: _tab == i,
                    button: true,
                    child: Material(
                      color: _tab == i ? AppColors.bgSurface : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                      child: InkWell(
                        key: Key('student-tab-${tabs[i].toLowerCase()}'),
                        borderRadius: BorderRadius.circular(AppSizes.radius),
                        onTap: () => setState(() => _tab = i),
                        child: SizedBox(
                          height: 40,
                          child: Center(
                            child: Text(
                              tabs[i],
                              style: AppText.label.copyWith(
                                fontSize: 14,
                                color: _tab == i ? AppColors.textPrimary : AppColors.textSecondary,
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
