// AOS26: Download receipt (AD-32), on a paid payment's details and on the Paid
// screen. The PDF is saved without leaving the app; then the button opens it.

import 'package:material_ui/material_ui.dart';

import '../receipt_download.dart';
import '../themes/app_theme.dart';
import 'busy_label.dart';

class ReceiptButton extends StatelessWidget {
  const ReceiptButton({super.key, required this.receipt, required this.paymentId});

  final ReceiptDownload receipt;
  final int paymentId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([receipt.save, receipt.open]),
      builder: (context, _) {
        final saving = receipt.save.running;
        final saved = receipt.savedFor(paymentId);
        final error = receipt.errorFor(paymentId);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Here, not in a snackbar: that would lie behind the details sheet.
            if (saved != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  saved.inDownloads ? 'Receipt saved in Downloads.' : 'Receipt saved.',
                  key: const Key('receipt-saved'),
                  textAlign: TextAlign.center,
                  style: AppText.secondary.copyWith(color: AppColors.textSuccess),
                ),
              ),
              const SizedBox(height: AppSizes.space2),
              OutlinedButton.icon(
                key: const Key('receipt-open'),
                onPressed: () => receipt.open.execute(saved),
                icon: const Icon(Icons.description_outlined),
                label: const Text('Open receipt'),
              ),
            ] else
              OutlinedButton.icon(
                key: const Key('receipt-download'),
                onPressed: saving ? null : () => receipt.save.execute(paymentId),
                icon: const Icon(Icons.download_outlined),
                label: BusyLabel(busy: saving, label: 'Download receipt'),
              ),
            if (error != null) ...[
              const SizedBox(height: AppSizes.space2),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  key: const Key('receipt-error'),
                  textAlign: TextAlign.center,
                  style: AppText.secondary.copyWith(color: AppColors.textDanger),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
