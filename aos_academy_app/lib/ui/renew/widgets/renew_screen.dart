// AOS26: Renew the plan (ticket #23): pick 1, 3, 6 or 12 months, see the
// Quote (price x months + 18% GST), then Pay opens the payment link and the
// Waiting / Paid screen.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/plan.dart';
import '../../../routing/routes.dart';
import '../../../utils/money.dart';
import '../../../utils/result.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/warning_box.dart';
import '../view_models/renew_viewmodel.dart';

/// "1 month" or "6 months".
String monthsWords(int months) => plural(months, 'month');

class RenewScreen extends StatelessWidget {
  const RenewScreen({super.key, required this.viewModel});

  final RenewViewModel viewModel;

  Future<void> _pay(BuildContext context) async {
    final navigator = Navigator.of(context);
    await viewModel.pay.execute();
    final link = viewModel.pay.result;
    if (link case Ok(:final value)) {
      await navigator.pushReplacementNamed(Routes.payment(value.paymentId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Renew plan')),
      body: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load, viewModel.pay]),
        builder: (context, _) {
          final quote = viewModel.quote;
          if (quote == null) {
            return AsyncLoadView(
              running: viewModel.load.running,
              error: viewModel.loadError,
              retryKey: const Key('renew-retry'),
              onRetry: viewModel.load.execute,
            );
          }
          final chosen = viewModel.chosen;
          return ListView(
            padding: const EdgeInsets.all(AppSizes.space4),
            children: [
              Text(quote.packageName, key: const Key('renew-package'), style: AppText.heading),
              const SizedBox(height: AppSizes.space1),
              const Text('Choose how long to renew for. Prices include 18% GST.', style: AppText.secondary),
              const SizedBox(height: AppSizes.space4),
              for (final o in quote.options)
                _OptionTile(option: o, picked: o.months == viewModel.months, onTap: () => viewModel.choose(o.months)),
              if (quote.daysLeft > 0) ...[
                const SizedBox(height: AppSizes.space2),
                Text(
                  'Your ${plural(quote.daysLeft, 'day')} left carry over to the new plan.',
                  key: const Key('renew-days'),
                  style: AppText.secondary,
                ),
              ],
              if (quote.creditsWarning != null) ...[
                const SizedBox(height: AppSizes.space4),
                WarningBox(
                  key: const Key('renew-credits-warning'),
                  child: Text(
                    quote.creditsWarning!,
                    style: AppText.body.copyWith(color: AppColors.textWarningStrong),
                  ),
                ),
              ],
              if (viewModel.payError != null) ...[
                const SizedBox(height: AppSizes.space4),
                Text(
                  viewModel.payError!,
                  key: const Key('renew-error'),
                  style: AppText.body.copyWith(color: AppColors.textDanger),
                ),
              ],
              const SizedBox(height: AppSizes.space6),
              FilledButton(
                key: const Key('renew-pay'),
                onPressed: chosen == null || viewModel.pay.running || viewModel.load.running ? null : () => _pay(context),
                child: BusyLabel(
                  busy: viewModel.pay.running,
                  label: chosen == null ? 'Pay' : 'Pay ${formatRupees(chosen.amountPaise)}',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({required this.option, required this.picked, required this.onTap});

  final RenewOption option;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: Key('renew-months-${option.months}'),
      selected: picked,
      contentPadding: EdgeInsets.zero,
      leading: Icon(picked ? Icons.radio_button_checked : Icons.radio_button_unchecked),
      title: Text('${monthsWords(option.months)} · ${formatRupees(option.amountPaise)}', style: AppText.label),
      subtitle: Text(
        '${formatRupees(option.baseAmountPaise)} + ${formatRupees(option.gstPaise)} GST · ${option.credits} credits',
        style: AppText.secondary,
      ),
      onTap: onTap,
    );
  }
}
