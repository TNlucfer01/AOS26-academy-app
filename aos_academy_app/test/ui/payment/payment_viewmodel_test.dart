// AOS26: focused tests for PaymentViewModel polling and settlement notification.

import 'package:aos_academy_app/data/repositories/auth/auth_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/competitions/competitions_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/payments/payments_repository_remote.dart';
import 'package:aos_academy_app/ui/payment/view_models/payment_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fakes/services/fake_external_link_service.dart';
import '../../../testing/fakes/services/fake_token_storage_service.dart';

Future<void> _pumpMicrotasks([int ticks = 5]) async {
  for (var i = 0; i < ticks; i += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('CompetitionsRepository notifies listeners on payment settlement and PaymentViewModel stops polling', () async {
    final api = FakeApiClient();
    final auth = AuthRepositoryRemote(apiClient: api, tokenStorage: FakeTokenStorageService());
    final payments = PaymentsRepositoryRemote(apiClient: api, links: FakeExternalLinkService());
    final competitions = CompetitionsRepositoryRemote(apiClient: api, paymentsRepository: payments);
    addTearDown(() {
      competitions.dispose();
      payments.dispose();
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
