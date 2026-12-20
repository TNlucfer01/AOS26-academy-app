// AOS26: a refusal from the server with its ways out (#9 onward): at the
// student limit Buy add-on and Change package, with an ended plan Renew.
// Each opens its own screen, as in the prototype (A-08 to A-06: Buy add-on,
// Change package, Renew). An offer with no screen of its own opens Plan and
// payments. A screen can handle an offer itself, like Remove students at
// Send (#17).

import 'package:material_ui/material_ui.dart';

import '../../../routing/routes.dart';
import '../command_api_error.dart' show Refusal;
import '../themes/app_theme.dart';
import 'warning_box.dart';

export '../command_api_error.dart' show Refusal;

class RefusalPanel extends StatelessWidget {
  const RefusalPanel({
    super.key,
    required this.refusal,
    this.handled = const {},
  });

  final Refusal refusal;

  /// Offers this screen handles itself: offer -> (label, what pressing it does).
  final Map<String, ({String label, VoidCallback onPressed})> handled;

  static const _labels = {
    'buy_addon': 'Buy add-on',
    'change_package': 'Change package',
    'renew': 'Renew',
  };

  /// The screen each offer opens.
  static const _routes = {
    'buy_addon': Routes.addons,
    'change_package': Routes.changePackage,
    'renew': Routes.renew,
  };

  @override
  Widget build(BuildContext context) {
    final visibleOffers = [
      for (final o in refusal.offers)
        if (_labels.containsKey(o) || handled.containsKey(o)) o,
    ];
    return WarningBox(
      key: const Key('refusal-panel'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(refusal.message, style: AppText.body.copyWith(color: AppColors.textWarningStrong)),
          if (visibleOffers.isNotEmpty) ...[
            const SizedBox(height: AppSizes.space3),
            Wrap(
              spacing: AppSizes.space2,
              runSpacing: AppSizes.space2,
              children: [
                for (final offer in visibleOffers)
                  OutlinedButton(
                    key: Key('offer-$offer'),
                    onPressed: handled[offer]?.onPressed ??
                        () => Navigator.of(context).pushNamed(_routes[offer] ?? Routes.plan),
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
