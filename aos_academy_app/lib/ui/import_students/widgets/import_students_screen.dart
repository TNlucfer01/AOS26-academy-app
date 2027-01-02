// AOS26: Import from Excel (#199). Three looks: the template and Choose a
// file; what was found in the file; what was added.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student_import.dart';
import '../../../utils/text.dart';
import '../../core/action_outcome.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/callout.dart';
import '../../core/ui/refusal_panel.dart';
import '../../core/ui/section_title.dart';
import '../../core/ui/send_logins_view.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/stat_tile.dart';
import '../view_models/import_students_viewmodel.dart';

class ImportStudentsScreen extends StatelessWidget {
  const ImportStudentsScreen({super.key, required this.viewModel});

  final ImportStudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import from Excel')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([viewModel.saveTemplate, viewModel.check, viewModel.add]),
          builder: (context, _) {
            final added = viewModel.added;
            final found = viewModel.found;
            return ListView(
              padding: const EdgeInsets.all(AppSizes.space4),
              children: [
                if (added != null)
                  _Added(viewModel: viewModel, added: added)
                else if (found != null)
                  _Found(viewModel: viewModel, found: found)
                else
                  _Choose(viewModel: viewModel),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Choose extends StatelessWidget {
  const _Choose({required this.viewModel});

  final ImportStudentsViewModel viewModel;

  Future<void> _saveTemplate(BuildContext context) async {
    final saved = await runAndReport(context, viewModel.saveTemplate);
    if (saved == null || !context.mounted) return;
    showMessage(context, saved.inDownloads ? 'Sample file saved in Downloads.' : 'Sample file saved.');
  }

  @override
  Widget build(BuildContext context) {
    final running = viewModel.check.running;
    final error = viewModel.checkError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('1. Fill in the sample Excel file', style: AppText.heading),
              const SizedBox(height: AppSizes.space2),
              const Text(
                'Type one student on each row, up to 500. Every box is needed, but WhatsApp may be empty when it is the same as the parent phone.',
                style: AppText.secondary,
              ),
              const SizedBox(height: AppSizes.space4),
              OutlinedButton.icon(
                key: const Key('import-template'),
                onPressed: viewModel.saveTemplate.running ? null : () => _saveTemplate(context),
                icon: const Icon(Icons.download_outlined),
                label: BusyLabel(busy: viewModel.saveTemplate.running, label: 'Download the sample Excel file'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.space4),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('2. Choose your file', style: AppText.heading),
              const SizedBox(height: AppSizes.space2),
              const Text(
                'You see what is in it before anything is saved.',
                style: AppText.secondary,
              ),
              const SizedBox(height: AppSizes.space4),
              FilledButton(
                key: const Key('import-choose'),
                onPressed: running ? null : viewModel.chooseFile,
                child: BusyLabel(busy: running, label: 'Choose a file'),
              ),
              if (error != null) ...[
                const SizedBox(height: AppSizes.space4),
                Callout(key: const Key('import-error'), tone: CalloutTone.danger, child: Text(error)),
                if (viewModel.fileName case final name?) ...[
                  const SizedBox(height: AppSizes.space3),
                  OutlinedButton(
                    key: const Key('import-retry'),
                    onPressed: viewModel.check.execute,
                    child: Text('Try $name again', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Found extends StatelessWidget {
  const _Found({required this.viewModel, required this.found});

  final ImportStudentsViewModel viewModel;
  final ImportCheck found;

  @override
  Widget build(BuildContext context) {
    final running = viewModel.add.running;
    final refusal = found.refusal ?? viewModel.addRefusal;
    final ready = found.ready;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(viewModel.fileName ?? '', style: AppText.secondary, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: AppSizes.space3),
        StatTileRow(
          tiles: [
            StatTile(value: '$ready', label: 'Ready'),
            StatTile(value: '${found.toFix.length}', label: 'To fix'),
            StatTile(value: '${found.skipped.length}', label: 'Already added'),
          ],
        ),
        const SizedBox(height: AppSizes.space4),
        if (ready == 0)
          const Text('There is no new student to add in this file.', key: Key('import-none'), style: AppText.body)
        else if (refusal != null) ...[
          RefusalPanel(refusal: refusal),
          const SizedBox(height: AppSizes.space3),
          OutlinedButton(
            key: const Key('import-check-again'),
            onPressed: () {
              viewModel.add.clearResult();
              viewModel.check.execute();
            },
            child: const Text('Check this file again'),
          ),
        ] else ...[
          if (found.toFix.isNotEmpty) ...[
            const Text('Only the ready students are added. Fix the others and import the file again.', style: AppText.secondary),
            const SizedBox(height: AppSizes.space3),
          ],
          FilledButton(
            key: const Key('import-add-logins'),
            onPressed: running ? null : () => viewModel.add.execute(true),
            child: BusyLabel(busy: running && viewModel.lastWithLogins, label: 'Add $ready and send logins'),
          ),
          const SizedBox(height: AppSizes.space3),
          OutlinedButton(
            key: const Key('import-add-later'),
            onPressed: running ? null : () => viewModel.add.execute(false),
            child: BusyLabel(busy: running && !viewModel.lastWithLogins, label: 'Save $ready for later'),
          ),
          const SizedBox(height: AppSizes.space2),
          const Text('Students saved for later wait for approval, and still use a student place.', style: AppText.secondary),
        ],
        const SizedBox(height: AppSizes.space3),
        TextButton(
          key: const Key('import-choose-another'),
          onPressed: running ? null : viewModel.chooseFile,
          child: const Text('Choose another file'),
        ),
        _LeftOut(toFix: found.toFix, skipped: found.skipped),
      ],
    );
  }
}

class _Added extends StatelessWidget {
  const _Added({required this.viewModel, required this.added});

  final ImportStudentsViewModel viewModel;
  final ImportResult added;

  @override
  Widget build(BuildContext context) {
    final count = added.added.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewModel.lastWithLogins && count > 0)
          SendLoginsView(sender: viewModel.sender)
        else ...[
          Callout(
            key: const Key('import-saved'),
            tone: CalloutTone.success,
            icon: Icons.check_circle_outline,
            child: Text(
              switch (count) {
                0 => 'These students were already added.',
                1 => '1 student is saved and waiting approval.',
                _ => '$count students are saved and waiting approval.',
              },
            ),
          ),
          const SizedBox(height: AppSizes.space4),
          OutlinedButton(
            key: const Key('import-done'),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
        _LeftOut(toFix: added.toFix, skipped: added.skipped),
      ],
    );
  }
}

/// The rows that are not added, with the reasons.
class _LeftOut extends StatelessWidget {
  const _LeftOut({required this.toFix, required this.skipped});

  final List<RowToFix> toFix;
  final List<SkippedRow> skipped;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (toFix.isNotEmpty) ...[
          SectionTitle('${plural(toFix.length, 'row')} to fix'),
          for (final r in toFix) _RowLine(key: Key('import-fix-${r.row}'), title: r.title, lines: r.reasons),
        ],
        if (skipped.isNotEmpty) ...[
          SectionTitle('${plural(skipped.length, 'row')} already added'),
          for (final r in skipped) _RowLine(key: Key('import-skipped-${r.row}'), title: r.title, lines: [r.reason]),
        ],
      ],
    );
  }
}

class _RowLine extends StatelessWidget {
  const _RowLine({super.key, required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.space2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.label),
          for (final line in lines) Text(line, style: AppText.secondary),
        ],
      ),
    );
  }
}
