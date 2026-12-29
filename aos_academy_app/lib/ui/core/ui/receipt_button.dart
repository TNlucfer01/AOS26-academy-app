// AOS26: Download receipt (AD-32), on a paid payment's details and on the Paid
// screen. The phone's browser saves the PDF.

import 'package:material_ui/material_ui.dart';

import '../../../utils/command.dart';
import '../command_api_error.dart';
import '../themes/app_theme.dart';
import 'busy_label.dart';

class ReceiptButton extends StatelessWidget {
  const ReceiptButton({super.key, required this.download, required this.paymentId});

  final Command1<void, int> download;
  final int paymentId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: download,
      builder: (context, _) {
        final error = download.errorMessage;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              key: const Key('receipt-download'),
              onPressed: download.running ? null : () => download.execute(paymentId),
              icon: const Icon(Icons.download_outlined),
              label: BusyLabel(busy: download.running, label: 'Download receipt'),
            ),
            // Under the button, not a snackbar: that would lie behind the details sheet.
            if (error != null) ...[
              const SizedBox(height: AppSizes.space2),
              Text(
                error,
                key: const Key('receipt-error'),
                textAlign: TextAlign.center,
                style: AppText.secondary.copyWith(color: AppColors.textDanger),
              ),
            ],
          ],
        );
      },
    );
  }
}
