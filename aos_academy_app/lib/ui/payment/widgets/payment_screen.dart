// AOS26: A-17 Waiting for payment / Paid (ticket #15). While it waits, the
// Razorpay link can be opened again and a competition payment left for
// later (A-17 · Payment failed / cancelled).

import 'package:material_ui/material_ui.dart';

import '../../../utils/money.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/header_title.dart';
import '../../core/ui/receipt_button.dart';
import '../view_models/payment_viewmodel.dart';

class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key, required this.viewModel});

  final PaymentViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.check, viewModel.reopen]),
      builder: (context, _) {
        final payment = viewModel.payment;
        return Scaffold(
          appBar: AppBar(title: const HeaderTitle('Payment')),
          // In the middle, and it scrolls when the phone is sideways or the text is large.
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.space6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (viewModel.waiting) ...[
                    // As in the redesign (#134): an amber circle, what to do, and
                    // the live state with the amount under it.
                    Center(
                      child: ExcludeSemantics(
                        child: Container(
                          width: 88,
                          height: 88,
                          decoration: const BoxDecoration(color: Palette.amber100, shape: BoxShape.circle),
                          child: const Icon(Icons.hourglass_top_outlined, size: 40, color: Palette.amber700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Finish paying on the payment page (Razorpay)',
                      textAlign: TextAlign.center,
                      style: AppText.title,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'This page updates by itself once the payment reaches us. It usually takes under a minute.',
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: AppColors.textSecondary, height: 1.45),
                    ),
                    const SizedBox(height: AppSizes.space3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                        const SizedBox(width: AppSizes.space2),
                        Text(payment?.stateWords ?? 'Waiting for payment', key: const Key('payment-state'), style: AppText.label),
                        if (payment != null) Text(' · ${formatRupees(payment.amountPaise)}', style: AppText.secondary),
                      ],
                    ),
                    if (viewModel.checkError != null) ...[
                      const SizedBox(height: AppSizes.space2),
                      Text(
                        viewModel.checkError!,
                        key: const Key('payment-error'),
                        textAlign: TextAlign.center,
                        style: AppText.secondary.copyWith(color: AppColors.textDanger),
                      ),
                    ],
                    const SizedBox(height: AppSizes.space5),
                    if (viewModel.canReopen) ...[
                      FilledButton(
                        key: const Key('payment-reopen'),
                        onPressed: viewModel.reopen.running ? null : viewModel.reopen.execute,
                        child: const Text('Open payment page again'),
                      ),
                      if (viewModel.reopenError != null) ...[
                        const SizedBox(height: AppSizes.space2),
                        Text(
                          viewModel.reopenError!,
                          key: const Key('payment-reopen-error'),
                          textAlign: TextAlign.center,
                          style: AppText.secondary.copyWith(color: AppColors.textDanger),
                        ),
                      ],
                      const SizedBox(height: AppSizes.space2),
                    ],
                    OutlinedButton(
                      key: const Key('payment-check'),
                      onPressed: viewModel.check.running ? null : viewModel.check.execute,
                      child: const Text('Check now'),
                    ),
                    if (viewModel.forCompetition) ...[
                      const SizedBox(height: AppSizes.space2),
                      TextButton(
                        key: const Key('payment-later'),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Pay later'),
                      ),
                    ],
                  ] else ...[
                    Icon(
                      payment!.paid ? Icons.check_circle : Icons.info_outline,
                      size: 56,
                      color: payment.paid ? AppColors.textSuccess : AppColors.textWarning,
                    ),
                    const SizedBox(height: AppSizes.space4),
                    Text(
                      payment.stateWords,
                      key: const Key('payment-state'),
                      textAlign: TextAlign.center,
                      style: AppText.title,
                    ),
                    const SizedBox(height: AppSizes.space1),
                    Text(formatRupees(payment.amountPaise), textAlign: TextAlign.center, style: AppText.secondary),
                    const SizedBox(height: AppSizes.space6),
                    if (payment.paid) ...[
                      ReceiptButton(receipt: viewModel.receipt, paymentId: payment.id),
                      const SizedBox(height: AppSizes.space2),
                    ],
                    FilledButton(
                      key: const Key('payment-done'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        payment.paid
                            ? 'Done'
                            : viewModel.forCompetition
                                ? 'Back to competition'
                                : 'Back to plan and payments',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
