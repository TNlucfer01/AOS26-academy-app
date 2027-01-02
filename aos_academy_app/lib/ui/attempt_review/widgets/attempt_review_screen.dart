// AOS26: A-18 Attempt review (AD-22, #82): marks, accuracy, time, rank in
// level, totals by type, All / Wrong / Skipped chips, and every question with
// the slowest 3 marked.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/attempt_review.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/header_title.dart';
import '../view_models/attempt_review_viewmodel.dart';

/// "0:21"; no answer row means no time, shown as a dash.
/// "6 s" under a minute, as in the design, else "1:05".
String _formatMs(int? ms) {
  if (ms == null) return '—';
  final seconds = (ms / 1000).round();
  return seconds < 60 ? '$seconds sec' : formatMinutesSeconds(seconds);
}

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
            title: HeaderTitle(review == null ? 'Test answers' : '${review.studentName} · ${review.assessmentName}'),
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

const _ringWidth = 8.0;

class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader({required this.review});

  final AttemptReview review;

  @override
  Widget build(BuildContext context) {
    final acc = review.accuracyPercent;
    final accText = acc == null ? null : formatPercent(acc);
    final time = review.timeTakenSeconds;
    final marks = '${review.score ?? 0} / ${review.outOf}';
    final under = [?review.rankWords, if (time != null) formatMinutesSeconds(time)].join(' · ');

    // As in the redesign (#144): the accuracy in a blue ring filled that far, the marks large,
    // and the rank and time under them.
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space4, AppSizes.space4, AppSizes.space2),
      child: AppCard(
        key: const Key('attempt-review-summary'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox.square(
                  dimension: 84,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // The text in it says the same, so a screen reader skips the ring.
                      ExcludeSemantics(
                        child: CircularProgressIndicator(
                          key: const Key('attempt-review-ring'),
                          value: (acc ?? 0) / 100,
                          strokeWidth: _ringWidth,
                          strokeAlign: CircularProgressIndicator.strokeAlignInside,
                          color: AppColors.bgBrand,
                          backgroundColor: AppColors.bgBrandMuted,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(_ringWidth),
                        child: Center(
                          child: FittedBox(
                            child: Text(
                              accText ?? '–',
                              key: const Key('attempt-review-accuracy'),
                              style: AppText.heading.copyWith(fontWeight: FontWeight.w700, color: AppColors.textBrand),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSizes.space4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(marks, key: const Key('attempt-review-marks'), style: AppText.title),
                      if (under.isNotEmpty)
                        Text(under, key: const Key('attempt-review-rank'), style: AppText.secondary),
                    ],
                  ),
                ),
              ],
            ),
            if (review.byType.isNotEmpty) ...[
              const SizedBox(height: AppSizes.space3),
              Wrap(
                spacing: AppSizes.space4,
                runSpacing: AppSizes.space1,
                children: [
                  for (final t in review.byType)
                    Text('${t.typeWords} ${t.right}/${t.total}', style: AppText.label),
                ],
              ),
            ],
          ],
        ),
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space2, AppSizes.space4, AppSizes.space6),
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < questions.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _QuestionRow(question: questions[i], slow: viewModel.isSlow(questions[i])),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({required this.question, required this.slow});

  final AttemptQuestion question;

  /// One of the 3 slowest (the view model picks them).
  final bool slow;

  @override
  Widget build(BuildContext context) {
    final q = question;
    final statusColor = switch (q.result) {
      AttemptQuestionResult.right => AppColors.textSuccess,
      AttemptQuestionResult.wrong => AppColors.textDanger,
      AttemptQuestionResult.skipped => AppColors.textWarning,
    };
    final given = q.answerGiven;
    final skipped = q.result == AttemptQuestionResult.skipped || given == null;
    final answerText = skipped ? 'skipped' : 'answered ${formatAnswerNumber(given)}';
    final icon = switch (q.result) {
      AttemptQuestionResult.right => Icons.check_circle,
      AttemptQuestionResult.wrong => Icons.cancel,
      AttemptQuestionResult.skipped => Icons.remove_circle_outline,
    };

    // "1. 48 + 37 = 85" over "answered 85 · 6 s", with right, wrong or
    // skipped as a coloured icon on the right (#144).
    return ListTile(
      key: Key('attempt-q-${q.position}'),
      title: Text('${q.position}. ${q.sum} = ${formatAnswerNumber(q.rightAnswer)}', style: AppText.label),
      trailing: Icon(icon, color: statusColor, semanticLabel: q.result.wire),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(
              skipped && q.timeTakenMs == null ? answerText : '$answerText · ${_formatMs(q.timeTakenMs)}',
              style: AppText.secondary,
            ),
          ),
          if (slow) ...[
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
