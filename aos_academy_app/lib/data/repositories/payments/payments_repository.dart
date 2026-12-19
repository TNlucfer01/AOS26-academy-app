// AOS26: the academy's payments (ticket #15): the Waiting for payment screen
// reads one until the server has settled it.

import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';

abstract class PaymentsRepository {
  Future<Result<AcademyPayment>> getPayment(int id);
}
