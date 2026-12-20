// AOS26: Buy add-ons (ticket #24): each add-on with what it gives and its
// price, then Pay opens the payment link and the Waiting / Paid screen.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/plan.dart';
import '../../../routing/routes.dart';
import '../../../utils/money.dart';
import '../../../utils/result.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/refusal_panel.dart';
import '../view_models/addons_viewmodel.dart';

/// "+20 students", "+500 credits", or both.
String addonGivesWords(AddonChoice a) => [
      if (a.extraStudents > 0) '+${plural(a.extraStudents, 'student')}',
      if (a.extraCredits > 0) '+${plural(a.extraCredits, 'credit')}',
    ].join(' and ');

class AddonsScreen extends StatelessWidget {
  const AddonsScreen({super.key, required this.viewModel});

  final AddonsViewModel viewModel;

  Future<void> _buy(BuildContext context) async {
    final navigator = Navigator.of(context);
    await viewModel.buy.execute();
    if (viewModel.buy.result case Ok(:final value)) {
      await navigator.pushReplacementNamed(Routes.payment(value.paymentId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buy add-on')),
      body: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load, viewModel.buy]),
        builder: (context, _) {
          if (!viewModel.loaded) {
            return AsyncLoadView(
              running: viewModel.load.running,
              error: viewModel.loadError,
              retryKey: const Key('addons-retry'),
              onRetry: viewModel.load.execute,
            );
          }
          final addons = viewModel.addons;
          if (addons.isEmpty) {
            return const Center(
              child: Text('No add-ons on offer right now.', key: Key('addons-empty'), style: AppText.secondary),
            );
          }
          final picked = viewModel.picked;
          final refusal = viewModel.refusal;
          return ListView(
            padding: const EdgeInsets.all(AppSizes.space4),
            children: [
              const Text('Extra students or credits for the rest of this plan. Prices include 18% GST.',
                  style: AppText.secondary),
              const SizedBox(height: AppSizes.space4),
              for (final a in addons)
                ListTile(
                  key: Key('addon-${a.id}'),
                  selected: a.id == picked?.id,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(a.id == picked?.id ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                  title: Text('${a.name} · ${formatRupees(a.amountPaise)}', style: AppText.label),
                  subtitle: Text(
                    '${addonGivesWords(a)} · ${formatRupees(a.baseAmountPaise)} + ${formatRupees(a.gstPaise)} GST',
                    style: AppText.secondary,
                  ),
                  onTap: () => viewModel.pick(a),
                ),
              if (refusal != null) ...[
                const SizedBox(height: AppSizes.space4),
                RefusalPanel(refusal: refusal),
              ] else if (viewModel.buyError != null) ...[
                const SizedBox(height: AppSizes.space4),
                Text(
                  viewModel.buyError!,
                  key: const Key('addons-error'),
                  style: AppText.body.copyWith(color: AppColors.textDanger),
                ),
              ],
              const SizedBox(height: AppSizes.space6),
              FilledButton(
                key: const Key('addons-pay'),
                onPressed: picked == null || viewModel.buy.running || viewModel.load.running ? null : () => _buy(context),
                child: BusyLabel(
                  busy: viewModel.buy.running,
                  label: picked == null ? 'Pay' : 'Pay ${formatRupees(picked.amountPaise)}',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
