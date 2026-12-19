// AOS26: A-09 Competitions tab (ticket #13): open competitions, and later
// ones this academy has students in. Works with an expired plan (D-64).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../domain/models/competition.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class CompetitionsViewModel extends ChangeNotifier {
  CompetitionsViewModel({required CompetitionsRepository competitionsRepository})
      : _competitions = competitionsRepository {
    load = ScreenLoader<List<Competition>>(
      _competitions.getCompetitions,
      reloadOn: _competitions,
    );
  }

  final CompetitionsRepository _competitions;

  late final ScreenLoader<List<Competition>> load;

  List<Competition> get competitions => load.value ?? const [];
  bool get loaded => load.loaded;

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
