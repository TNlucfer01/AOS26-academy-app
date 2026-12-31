// AOS26: buying from a Quote, for Renew, Change package and Buy add-on: pick a
// choice, pay the amount shown, and read the Quote again when the server says
// the price changed. Each screen's view model says which Quote and which call.

import 'package:flutter/foundation.dart';

import '../../data/services/api/api_exception.dart';
import '../../domain/models/payment.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';
import '../../utils/screen_loader.dart';
import 'command_api_error.dart';

/// [Q] is the Quote, [C] one choice in it, [R] the server's answer to paying.
abstract class QuotePurchase<Q, C, R extends HasPayLink> extends ChangeNotifier {
  QuotePurchase({required Future<Result<Q>> Function() getQuote}) {
    load = ScreenLoader<Q>(getQuote);
    pay = Command0<R>(_pay);
  }

  late final ScreenLoader<Q> load;

  /// Buys the picked choice and opens its payment link, if there is one.
  late final Command0<R> pay;

  /// The choices that can be picked.
  @protected
  List<C> choicesOf(Q quote);

  @protected
  int idOf(C choice);

  /// The call that buys [choice] at the amount it shows.
  @protected
  Future<Result<R>> buy(C choice);

  /// What Pay says when nothing is picked.
  @protected
  ApiException get nothingPicked;

  /// What is picked before the academy picks one; nothing, unless a screen says so.
  @protected
  C? firstPick(Q quote) => null;

  Q? get quote => load.value;
  String? get loadError => load.errorMessage;

  int? _pickedId;

  /// The picked choice as the latest Quote has it, or null.
  C? get picked {
    final q = quote;
    if (q == null) return null;
    for (final c in choicesOf(q)) {
      if (idOf(c) == _pickedId) return c;
    }
    return firstPick(q);
  }

  void pick(C choice) {
    _pickedId = idOf(choice);
    notifyListeners();
  }

  /// The server's words when Pay was refused, or null.
  String? get payError => pay.errorMessage;

  /// The same refusal with its ways out, when it isn't about one field.
  Refusal? get refusal => pay.refusalBeside((_) => true);

  Future<Result<R>> _pay() async {
    final choice = picked;
    if (choice == null) return Result.failure(nothingPicked);
    final result = await buy(choice);
    if (result case Failure(error: ApiException(code: ApiErrorCodes.priceChanged))) await load.execute();
    return result;
  }

  @override
  void dispose() {
    pay.dispose();
    load.dispose();
    super.dispose();
  }
}
