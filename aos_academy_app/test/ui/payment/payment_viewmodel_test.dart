// AOS26: focused tests for PaymentViewModel polling and settlement notification.

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/data/repositories/competitions/competitions_repository.dart';
import 'package:aos_academy_app/data/repositories/payments/payments_repository.dart';
import 'package:aos_academy_app/ui/payment/view_models/payment_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fakes/services/fake_external_link_service.dart';
import '../../../testing/fakes/services/fake_file_save_service.dart';
import '../../../testing/fakes/services/fake_token_storage_service.dart';

Future<void> _pumpMicrotasks([int ticks = 5]) async {
  for (var i = 0; i < ticks; i += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('CompetitionsRepository notifies listeners on payment settlement and PaymentViewModel stops polling', () async {
    final api = FakeApiClient();
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    final changes = AcademyChanges();
    final payments = PaymentsRepository(apiClient: api, links: FakeExternalLinkService(), files: FakeFileSaveService(), changes: changes);
    final competitions = CompetitionsRepository(apiClient: api, paymentsRepository: payments, changes: changes);
    addTearDown(() {
      competitions.dispose();
      auth.dispose();
    });
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
    await competitions.pay(1, [2]); // creates payment 500

    var notified = 0;
    competitions.addListener(() => notified += 1);

    final vm = PaymentViewModel(
      paymentsRepository: payments,
      paymentId: 500,
      every: const Duration(milliseconds: 25),
    );
    await _pumpMicrotasks();
    expect(vm.waiting, isTrue);
    expect(notified, 0);

    api.settlePayment(500);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await _pumpMicrotasks();
    expect(vm.waiting, isFalse);
    expect(notified, 1);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(notified, 1, reason: 'polling timer must stop once settled');
    vm.dispose();
  });
}
