// AOS26: A-15 Plan and payments (ticket #22), opened from Profile, from
// Renew on Home and the expired banner, and from a refusal's ways out.

import 'package:material_ui/material_ui.dart';

import '../../core/ui/list_sheet.dart';
import '../../../domain/models/plan.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/money.dart';
import '../../../utils/text.dart';
import '../../core/receipt_download.dart';
import '../../core/credit_words.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/receipt_button.dart';
import '../../core/ui/refresh_view.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/warning_box.dart';
import '../view_models/plan_viewmodel.dart';

/// "+200" or "-1".
String creditChangeWords(int change) => change > 0 ? '+$change' : '$change';

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key, required this.viewModel});

  final PlanViewModel viewModel;

  /// Change package pops with words when it was applied at once.
  Future<void> _changePackage(BuildContext context) async {
    final words = await Navigator.of(context).pushNamed<String>(Routes.changePackage);
    if (words != null && context.mounted) showMessage(context, words);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plan and payments')),
      body: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load]),
        builder: (context, _) {
          final plan = viewModel.plan;
          if (plan == null) {
            return AsyncLoadView(
              running: viewModel.load.running,
              error: viewModel.loadError,
              retryKey: const Key('plan-retry'),
              loadingMessage: 'Loading plan and payments...',
              onRetry: viewModel.load.execute,
            );
          }
          return RefreshView(
            error: viewModel.loadError,
            errorWords: "Couldn't refresh. Showing what loaded before.",
            onRefresh: viewModel.load.execute,
            child: ListView(
              padding: const EdgeInsets.all(AppSizes.space4),
              children: [
                _PlanCard(plan: plan),
                const SizedBox(height: AppSizes.space2),
                const Text(
                  'Your package sets how many students and credits you get. Your plan is how long you have it.',
                  style: AppText.secondary,
                ),
                const SizedBox(height: AppSizes.space4),
                // Renew and Buy add-on side by side, Change package as a link (#134).
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        key: const Key('plan-renew'),
                        onPressed: () => Navigator.of(context).pushNamed(Routes.renew),
                        child: const Text('Renew'),
                      ),
                    ),
                    const SizedBox(width: AppSizes.space2),
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('plan-addons'),
                        onPressed: () => Navigator.of(context).pushNamed(Routes.addons),
                        child: const Text('Buy extras'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.space1),
                Center(
                  child: TextButton(
                    key: const Key('plan-change-package'),
                    onPressed: () => _changePackage(context),
                    child: const Text('Change package'),
                  ),
                ),
                const SizedBox(height: AppSizes.space6),
                const Text('Payments', style: AppText.heading),
                const SizedBox(height: AppSizes.space2),
                if (viewModel.allPayments.isEmpty)
                  const Text('No payments yet.', key: Key('plan-payments-empty'), style: AppText.secondary)
                else ...[
                  // No search box, as in the design: the list is short.
                  for (final p in viewModel.allPayments) _PaymentRow(payment: p, receipt: viewModel.receipt),
                ],
                const SizedBox(height: AppSizes.space6),
                const Text('Credit history', style: AppText.heading),
                const SizedBox(height: AppSizes.space2),
                if (viewModel.creditHistory.isEmpty)
                  const Text('No credit changes yet.', key: Key('plan-credits-empty'), style: AppText.secondary)
                else
                  for (final h in viewModel.creditHistory) _CreditRow(change: h),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});

  final PlanSummary plan;

  @override
  Widget build(BuildContext context) {
    final ends = plan.planEndsAt;
    final warning = plan.expiredMessage ?? plan.planWarning;
    return AppCard(
      key: const Key('plan-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.packageName ?? 'No package yet',
                      key: const Key('plan-package'),
                      style: AppText.title,
                    ),
                    if (ends != null)
                      Text(
                        plan.expired
                            ? 'Ended on ${formatDay(ends)}'
                            : 'Ends ${formatDay(ends)} · ${plural(plan.daysLeft, 'day')} left',
                        key: const Key('plan-ends'),
                        style: AppText.secondary,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.space2),
              StatusBadge(
                key: const Key('plan-status'),
                words: plan.expired ? 'Ended' : 'Active',
                tone: plan.expired ? BadgeTone.danger : BadgeTone.success,
              ),
            ],
          ),
          const SizedBox(height: AppSizes.space4),
          _Fact(
            label: 'Students',
            value: '${plan.studentsUsed} of ${plan.studentLimit}',
            factKey: const Key('plan-students'),
            used: plan.studentsUsed,
            total: plan.studentLimit,
          ),
          _Fact(
            label: 'Credits left',
            value: '${plan.creditsLeft} of ${plan.creditsTotal}',
            factKey: const Key('plan-credits'),
            used: plan.creditsLeft,
            total: plan.creditsTotal,
          ),
          const Text(creditMeans, style: AppText.secondary),
          if (warning != null) ...[
            const SizedBox(height: AppSizes.space4),
            WarningBox(
              key: const Key('plan-warning'),
              child: Text(warning, style: AppText.body.copyWith(color: AppColors.textWarningStrong)),
            ),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, required this.factKey, this.used, this.total});

  final String label;
  final String value;
  final Key factKey;

  /// With both, a bar under the fact shows [used] out of [total] (#134).
  final int? used;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final u = used;
    final t = total;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: AppText.secondary)),
              Text(value, key: factKey, style: AppText.label),
            ],
          ),
          if (u != null && t != null && t > 0) ...[
            const SizedBox(height: 6),
            // The words above already say it, so the bar stays quiet.
            ExcludeSemantics(
              child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              child: LinearProgressIndicator(
                key: Key('${(factKey as ValueKey<String>).value}-bar'),
                value: (u / t).clamp(0, 1).toDouble(),
                minHeight: 10,
                backgroundColor: AppColors.bgBrandMuted,
                color: AppColors.bgBrand,
              ),
            ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CreditRow extends StatelessWidget {
  const _CreditRow({required this.change});

  final CreditChange change;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: Key('plan-credit-${change.id}'),
      contentPadding: EdgeInsets.zero,
      onTap: change.assessmentId == null
          ? null
          : () => Navigator.of(context).pushNamed(Routes.assessment(change.assessmentId!)),
      title: Text(change.reasonText, style: AppText.body),
      subtitle: Text('${formatDay(change.createdAt)} · ${change.balanceAfter} left', style: AppText.secondary),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            creditChangeWords(change.change),
            style: AppText.label.copyWith(color: change.change > 0 ? AppColors.textSuccess : AppColors.textSecondary),
          ),
          if (change.assessmentId != null) const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment, required this.receipt});

  final PlanPayment payment;
  final ReceiptDownload receipt;

  @override
  Widget build(BuildContext context) {
    // As in the redesign: what it was for, the date and amount under it, and
    // the status as a badge (#134).
    final tone = payment.isPaid
        ? BadgeTone.success
        : payment.isPending
            ? BadgeTone.warning
            : BadgeTone.danger;
    return ListTile(
      key: Key('plan-payment-${payment.id}'),
      contentPadding: EdgeInsets.zero,
      title: Text(payment.description, style: AppText.label),
      subtitle: Text(
        '${formatDay(payment.paidAt ?? payment.createdAt)} · ${formatRupees(payment.amountPaise)}',
        style: AppText.secondary,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusBadge(words: payment.statusWords, tone: tone),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
      onTap: () => _showPayment(context, payment, receipt),
    );
  }
}

/// Everything the app knows about one payment, and its receipt once paid (AD-32).
Future<void> _showPayment(BuildContext context, PlanPayment p, ReceiptDownload receipt) {
  receipt.clearError(); // from the last time it was opened
  return showListSheet(
    context,
    title: p.description,
    children: (_) => [
      for (final (label, value) in [
        ('Amount', '${formatRupees(p.amountPaise)} (with GST)'),
        ('Status', p.statusWords),
        ('Started', formatDayTime(p.createdAt)),
        if (p.paidAt case final paid?) ('Paid', formatDayTime(paid)),
        ('Payment no.', '${p.id}'),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.space2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 110, child: Text(label, style: AppText.secondary)),
              Expanded(child: Text(value, key: Key('payment-$label'), style: AppText.body)),
            ],
          ),
        ),
      if (p.isPaid) ...[
        const SizedBox(height: AppSizes.space4),
        ReceiptButton(receipt: receipt, paymentId: p.id),
      ],
    ],
  );
}
