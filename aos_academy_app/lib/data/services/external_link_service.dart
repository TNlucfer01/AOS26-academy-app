// AOS26: opens what isn't ours: links outside the app (WhatsApp Markitech,
// payment pages) and Razorpay's checkout.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

abstract class ExternalLinkService {
  /// Opens [url] in another app. Returns false when nothing could open it.
  Future<bool> open(Uri url);

  /// Opens [url] in a browser view over the app (a Razorpay payment link,
  /// #15), so closing it comes back to the app.
  Future<bool> openOverApp(Uri url);

  /// Opens Razorpay's checkout and waits until it closes. Returns false when it
  /// could not open. True doesn't mean paid: only the server knows that.
  Future<bool> openCheckout(Map<String, dynamic> options);
}

class UrlLauncherLinkService implements ExternalLinkService {
  @override
  Future<bool> open(Uri url) => _launch(url, LaunchMode.externalApplication);

  @override
  Future<bool> openOverApp(Uri url) => _launch(url, LaunchMode.inAppBrowserView);

  Future<bool> _launch(Uri url, LaunchMode mode) async {
    try {
      return await launchUrl(url, mode: mode);
    } on PlatformException {
      return false; // Android says "no app for this" with an error
    }
  }

  @override
  Future<bool> openCheckout(Map<String, dynamic> options) {
    final closed = Completer<bool>();
    void close(bool opened) {
      if (!closed.isCompleted) closed.complete(opened);
    }

    final razorpay = Razorpay();
    // The plugin doesn't hand back a failure to open, so it is caught here.
    runZonedGuarded(() {
      razorpay
        ..on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse _) => close(true))
        ..on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse _) => close(true))
        ..on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) => close(r.code != Razorpay.INVALID_OPTIONS))
        ..open(options);
    }, (_, _) => close(false));
    return closed.future.whenComplete(razorpay.clear);
  }
}
