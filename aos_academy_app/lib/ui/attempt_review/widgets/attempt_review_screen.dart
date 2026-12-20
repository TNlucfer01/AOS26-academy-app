// AOS26: A-18 Attempt review (AD-22, #82): marks, accuracy, time, rank in
// level, totals by type, All / Wrong / Skipped chips, and every question with
// the slowest 3 marked.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/attempt_review.dart';
import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../view_models/attempt_review_viewmodel.dart';

String _formatMs(int ms) => formatMinutesSeconds((ms / 1000).round());

class AttemptReviewScreen extends StatelessWidget {
  const AttemptReviewScreen({super.key, required this.viewModel});

  final AttemptReviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) {
        final review = viewModel.review;
        return Scaffold(
          appBar: AppBar(
            title: Text(review == null ? 'Attempt review' : '${review.studentName} · ${review.assessmentName}'),
          ),
          body: review == null
              ? AsyncLoadView(
                  running: viewModel.load.running,
                  error: viewModel.loadError,
                  retryKey: const Key('attempt-review-retry'),
                  onRetry: viewModel.load.execute,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SummaryHeader(review: review),
                    _FilterChips(viewModel: viewModel),
                    const Divider(),
                    Expanded(child: _QuestionList(viewModel: viewModel)),
                  ],
                ),
        );
      },
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader({required this.review});

  final AttemptReview review;

  @override
  Widget build(BuildContext context) {
    final acc = review.accuracyPercent;
    final accText = acc == null ? null : '${acc == acc.roundToDouble() ? acc.toStringAsFixed(0) : acc.toStringAsFixed(1)}%';
    final time = review.timeTakenSeconds;
    final headline = [
      '${review.score}/${review.outOf}',
      ?accText,
      if (time != null) formatMinutesSeconds(time),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, AppSizes.space2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(headline, key: const Key('attempt-review-summary'), style: AppText.heading),
          const SizedBox(height: AppSizes.space1),
          Text(review.rankWords, key: const Key('attempt-review-rank'), style: AppText.secondary),
          if (review.byType.isNotEmpty) ...[
            const SizedBox(height: AppSizes.space2),
            Wrap(
              spacing: AppSizes.space4,
              runSpacing: AppSizes.space1,
              children: [
                for (final t in review.byType)
                  Text('${t.label} ${t.right}/${t.total}', style: AppText.label),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.viewModel});

  final AttemptReviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final chips = [
      (AttemptQuestionFilter.all, 'All ${viewModel.allCount}', const Key('attempt-filter-all')),
      (AttemptQuestionFilter.wrong, 'Wrong ${viewModel.wrongCount}', const Key('attempt-filter-wrong')),
      (AttemptQuestionFilter.skipped, 'Skipped ${viewModel.skippedCount}', const Key('attempt-filter-skipped')),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space1),
      child: Wrap(
        spacing: AppSizes.space2,
        children: [
          for (final (value, label, key) in chips)
            ChoiceChip(
              key: key,
              label: Text(label),
              selected: viewModel.filter == value,
              onSelected: (_) => viewModel.chooseFilter(value),
            ),
        ],
      ),
    );
  }
}

class _QuestionList extends StatelessWidget {
  const _QuestionList({required this.viewModel});

  final AttemptReviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final questions = viewModel.questions;
    if (questions.isEmpty) {
      final emptyWords = switch (viewModel.filter) {
        AttemptQuestionFilter.skipped => 'Nothing skipped. Every question has an answer.',
        AttemptQuestionFilter.wrong => 'Nothing wrong. Every answered question was right.',
        AttemptQuestionFilter.all => 'No questions found.',
      };
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.space4),
          child: Text(emptyWords, key: const Key('attempt-review-empty'), style: AppText.secondary, textAlign: TextAlign.center),
        ),
      );
    }
    return ListView.separated(
      itemCount: questions.length,
      separatorBuilder: (_, _) => const Divider(),
      itemBuilder: (context, i) => _QuestionRow(question: questions[i]),
    );
  }
}

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({required this.question});

  final AttemptQuestion question;

  @override
  Widget build(BuildContext context) {
    final q = question;
    final statusColor = switch (q.status) {
      AttemptQuestionStatus.right => AppColors.textSuccess,
      AttemptQuestionStatus.wrong => AppColors.textDanger,
      AttemptQuestionStatus.skipped => AppColors.textWarning,
    };
    final answerText = q.status == AttemptQuestionStatus.skipped
        ? 'skipped'
        : 'answered ${q.answerGiven ?? ''} ${q.status.wire}';

    return ListTile(
      key: Key('attempt-q-${q.position}'),
      leading: Text('${q.position}', style: AppText.secondary),
      title: Text('${q.sum} = ${q.rightAnswer}', style: AppText.label),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(
              '$answerText  ${_formatMs(q.timeTakenMs)}',
              style: AppText.secondary.copyWith(color: statusColor),
            ),
          ),
          if (q.slow) ...[
            const SizedBox(width: AppSizes.space2),
            Text(
              '(slow)',
              key: Key('attempt-q-slow-${q.position}'),
              style: AppText.secondary.copyWith(color: AppColors.textWarningStrong),
            ),
          ],
        ],
      ),
    );
  }
}
