// AOS26: Buy add-ons (ticket #24): each add-on with what it gives and its
// price, then Pay opens the payment link and the Waiting / Paid screen.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/plan.dart';
import '../../../utils/money.dart';
import '../../../utils/result.dart';
import '../../../utils/text.dart';
import '../../core/show_payment.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/header_title.dart';
import '../../core/ui/pick_circle.dart';
import '../../core/ui/purchase_bar.dart';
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
    await viewModel.pay.execute();
    if (!context.mounted) return;
    if (viewModel.pay.result case Ok(:final value)) {
      await showPayment(context, value.paymentId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const HeaderTitle('Buy extra students or credits')),
      body: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load, viewModel.pay]),
        builder: (context, _) {
          final addons = viewModel.quote;
          if (addons == null) {
            return AsyncLoadView(
              running: viewModel.load.running,
              error: viewModel.loadError,
              retryKey: const Key('addons-retry'),
              onRetry: viewModel.load.execute,
            );
          }
          if (addons.isEmpty) {
            return const Center(
              child: Text('No extra students or credits to buy right now.', key: Key('addons-empty'), style: AppText.secondary),
            );
          }
          final picked = viewModel.picked;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSizes.space4),
                  children: [
                    const Text('Extra students or credits for the rest of this plan. Prices include 18% GST.',
                        style: AppText.secondary),
                    const SizedBox(height: AppSizes.space4),
                    for (final a in addons)
                      // One card per add-on, the picked one outlined in blue (#134).
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSizes.space3),
                        child: Semantics(
                          selected: a.id == picked?.id,
                          button: true,
                          child: Material(
                            color: a.id == picked?.id ? AppColors.bgBrandSubtle : AppColors.bgSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
                              side: BorderSide(
                                color: a.id == picked?.id ? AppColors.bgBrand : AppColors.borderSubtle,
                                width: a.id == picked?.id ? 2 : 1,
                              ),
                            ),
                            child: InkWell(
                              key: Key('addon-${a.id}'),
                              customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
                              onTap: () => viewModel.pick(a),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: 14),
                                child: Row(
                                  children: [
                                    PickCircle(picked: a.id == picked?.id),
                                    const SizedBox(width: AppSizes.space3),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('${a.name} · ${formatRupees(a.amountPaise)}', style: AppText.label),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${addonGivesWords(a)} · ${formatRupees(a.baseAmountPaise)} + ${formatRupees(a.gstPaise)} GST',
                                            style: AppText.secondary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              PurchaseBar(
                purchase: viewModel,
                buttonKey: const Key('addons-pay'),
                errorKey: const Key('addons-error'),
                label: picked == null ? 'Pay' : 'Pay ${formatRupees(picked.amountPaise)}',
                pickHint: 'Choose what to buy',
                onPressed: () => _buy(context),
              ),
            ],
          );
        },
      ),
    );
  }
}
