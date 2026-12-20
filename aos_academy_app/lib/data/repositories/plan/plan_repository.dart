// AOS26: the academy's plan, credits and payments (A-15, tickets #22 to
// #24). Screens that show the plan (Plan and payments, Home) listen and
// reload when a plan payment is opened.

import 'package:flutter/foundation.dart';

import '../../../domain/models/plan.dart';
import '../../../utils/result.dart';

abstract class PlanRepository extends ChangeNotifier {
  /// Plan and payments (#22).
  Future<Result<PlanPage>> getPlan();
}
