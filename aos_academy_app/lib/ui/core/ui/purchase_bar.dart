// AOS26: the one button of Renew, Change package and Buy extras, fixed at the
// bottom (AD-42): amber when it takes money, blue when there is nothing to
// pay, grey while nothing is picked. A refusal shows right above it.

import 'package:material_ui/material_ui.dart';

import '../quote_purchase.dart';
import '../themes/app_theme.dart';
import 'busy_label.dart';
import 'purchase_refusal.dart';

class PurchaseBar extends StatelessWidget {
  const PurchaseBar({
    super.key,
    required this.purchase,
    required this.buttonKey,
    required this.errorKey,
    required this.label,
    required this.onPressed,
    this.pickHint,
    this.takesMoney = true,
  });

  final QuotePurchase purchase;
  final Key buttonKey;
  final Key errorKey;
  final String label;
  final VoidCallback onPressed;

  /// The line above the button while nothing is picked.
  final String? pickHint;
  final bool takesMoney;

  @override
  Widget build(BuildContext context) {
    final nothingPicked = purchase.picked == null;
    final busy = purchase.pay.running;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space4),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A long refusal in large text scrolls, so the button always fits.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.3),
              child: SingleChildScrollView(child: PurchaseRefusal(purchase: purchase, errorKey: errorKey)),
            ),
            const SizedBox(height: AppSizes.space3),
            if (nothingPicked && pickHint != null) ...[
              Text(pickHint!, style: AppText.secondary, textAlign: TextAlign.center),
              const SizedBox(height: AppSizes.space2),
            ],
            FilledButton(
              key: buttonKey,
              style: takesMoney
                  ? FilledButton.styleFrom(
                      backgroundColor: AppColors.bgAccent,
                      foregroundColor: AppColors.textOnAccent,
                    )
                  : null,
              onPressed: nothingPicked || busy || purchase.load.running ? null : onPressed,
              child: BusyLabel(busy: busy, label: label),
            ),
          ],
        ),
      ),
    );
  }
}
