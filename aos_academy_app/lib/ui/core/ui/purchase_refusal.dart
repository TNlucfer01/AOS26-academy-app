// AOS26: why a purchase was refused, on Renew, Change package and Buy add-on:
// with its ways out, or as plain words when it is about one field.

import 'package:material_ui/material_ui.dart';

import '../quote_purchase.dart';
import '../themes/app_theme.dart';
import 'refusal_panel.dart';

class PurchaseRefusal extends StatelessWidget {
  const PurchaseRefusal({super.key, required this.purchase, required this.errorKey});

  final QuotePurchase purchase;
  final Key errorKey;

  @override
  Widget build(BuildContext context) {
    final refusal = purchase.refusal;
    final error = purchase.payError;
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.space4),
      child: refusal != null
          ? RefusalPanel(refusal: refusal)
          : Text(error, key: errorKey, style: AppText.body.copyWith(color: AppColors.textDanger)),
    );
  }
}
