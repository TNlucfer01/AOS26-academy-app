// AOS26: the one way to the Waiting for payment / Paid screen (A-17), once a
// pay link has opened.

import 'package:material_ui/material_ui.dart';

import '../../routing/routes.dart';

/// Shows the payment in place of the form that made it, which is finished.
/// [keepScreen] leaves the screen underneath, for a page to come back to.
Future<void> showPayment(NavigatorState navigator, int paymentId, {bool keepScreen = false}) async {
  final route = Routes.payment(paymentId);
  await (keepScreen ? navigator.pushNamed(route) : navigator.pushReplacementNamed(route));
}
