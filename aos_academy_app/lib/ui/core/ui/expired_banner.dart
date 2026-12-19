// AOS26: the expired banner (AD-4, ticket #6): the server's words with the
// end date, and Renew. The shell shows it above every tab.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class ExpiredBanner extends StatelessWidget {
  const ExpiredBanner({super.key, required this.message, required this.onRenew});

  final String message;
  final VoidCallback onRenew;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('expired-banner'),
      color: AppColors.bgDangerSubtle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space2, AppSizes.space2, AppSizes.space2),
        child: Row(
          children: [
            Expanded(
              child: Text(message, style: AppText.secondary.copyWith(color: AppColors.textDangerStrong)),
            ),
            const SizedBox(width: AppSizes.space2),
            TextButton(key: const Key('expired-renew'), onPressed: onRenew, child: const Text('Renew')),
          ],
        ),
      ),
    );
  }
}
