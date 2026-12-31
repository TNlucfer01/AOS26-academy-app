// AOS26: the one way to the Waiting for payment / Paid screen (A-17), once a
// pay link has opened.

import 'package:material_ui/material_ui.dart';

import '../../routing/routes.dart';

/// False once the academy has left the screen of [context], also while it still
/// slides away. An answer that comes later must not close or replace another page.
bool isScreenOpen(BuildContext context) => context.mounted && (ModalRoute.of(context)?.isActive ?? false);

/// Shows the payment in place of the form that made it, which is finished.
/// [keepScreen] leaves the screen underneath, for a page to come back to.
/// Does nothing when the academy has left that screen: the payment waits on the plan page.
Future<void> showPayment(BuildContext context, int paymentId, {bool keepScreen = false}) async {
  if (!isScreenOpen(context)) return;
  final navigator = Navigator.of(context);
  final route = Routes.payment(paymentId);
  await (keepScreen ? navigator.pushNamed(route) : navigator.pushReplacementNamed(route));
}
