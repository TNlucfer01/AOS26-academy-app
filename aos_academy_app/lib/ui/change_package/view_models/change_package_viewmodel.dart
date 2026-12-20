// AOS26: Change package (ticket #24): new limits at once, the same end
// date, priced for the days left by the Quote. A package whose limit is
// below the academy's students shows the server's warning and can't be
// picked (D-23). With something to pay the payment link opens; with
// nothing to pay the change is applied at once.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/plan/plan_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class ChangePackageViewModel extends ChangeNotifier {
  ChangePackageViewModel({required PlanRepository planRepository}) : _plan = planRepository {
    load = ScreenLoader<PackageChoices>(_plan.getPackageChoices);
    change = Command0<PackageChange>(_change);
  }

  final PlanRepository _plan;

  late final ScreenLoader<PackageChoices> load;

  /// Changes to the picked package.
  late final Command0<PackageChange> change;

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;
  PackageChoices? get choices => load.value;

  PackageChoice? get current {
    for (final p in choices?.packages ?? const <PackageChoice>[]) {
      if (p.current) return p;
    }
    return null;
  }

  /// The packages to change to: every one but the current.
  List<PackageChoice> get others => [
        for (final p in choices?.packages ?? const <PackageChoice>[])
          if (!p.current) p,
      ];

  int? _pickedId;

  PackageChoice? get picked {
    for (final p in others) {
      if (p.id == _pickedId) return p;
    }
    return null;
  }

  /// A package the students don't fit can't be picked.
  void pick(PackageChoice choice) {
    if (!choice.studentsFit) return;
    _pickedId = choice.id;
    notifyListeners();
  }

  String? get changeError => change.errorMessage;

  Refusal? get refusal => change.refusal;

  Future<Result<PackageChange>> _change() async {
    final choice = picked;
    if (choice == null) {
      return const Result.failure(ApiException.invalid(field: 'packageId', message: 'Choose a package.'));
    }
    final result = await _plan.changePackageAndOpen(packageId: choice.id, expectedAmountPaise: choice.amountPaise);
    // A changed price: read the Quote again so the new total shows.
    if (result case Failure(:final error) when error is ApiException && error.code == ApiErrorCodes.priceChanged) {
      await load.execute();
    }
    return result;
  }

  @override
  void dispose() {
    change.dispose();
    load.dispose();
    super.dispose();
  }
}
