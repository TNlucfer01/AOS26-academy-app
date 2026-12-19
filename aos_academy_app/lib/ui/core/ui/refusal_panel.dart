// AOS26: a refusal from the server with its ways out (#9 onward): at the
// student limit Buy add-on and Change package, with an ended plan Renew.
// Each opens Plan and payments, where those actions live (#22 to #24).
// A screen can handle an offer itself, like Remove students at Send (#17).

import 'package:material_ui/material_ui.dart';

import '../../../data/services/api/api_exception.dart';
import '../../../routing/routes.dart';
import '../themes/app_theme.dart';

class RefusalPanel extends StatelessWidget {
  const RefusalPanel({super.key, required this.error, this.handled = const {}});

  final ApiException error;

  /// Offers this screen handles itself: offer -> (label, what pressing it does).
  final Map<String, ({String label, VoidCallback onPressed})> handled;

  static const _labels = {
    'buy_addon': 'Buy add-on',
    'change_package': 'Change package',
    'renew': 'Renew',
  };

  @override
  Widget build(BuildContext context) {
    final offers = [
      for (final o in error.offers)
        if (_labels.containsKey(o) || handled.containsKey(o)) o,
    ];
    return Container(
      key: const Key('refusal-panel'),
      padding: const EdgeInsets.all(AppSizes.space4),
      decoration: BoxDecoration(
        color: AppColors.bgWarningSubtle,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(error.message, style: AppText.body.copyWith(color: AppColors.textWarningStrong)),
          if (offers.isNotEmpty) ...[
            const SizedBox(height: AppSizes.space3),
            Wrap(
              spacing: AppSizes.space2,
              runSpacing: AppSizes.space2,
              children: [
                for (final offer in offers)
                  OutlinedButton(
                    key: Key('offer-$offer'),
                    onPressed: handled[offer]?.onPressed ?? () => Navigator.of(context).pushNamed(Routes.plan),
                    child: Text(handled[offer]?.label ?? _labels[offer]!),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
