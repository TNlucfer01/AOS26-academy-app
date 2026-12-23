// AOS26: the pay-link life: open, open again, and telling listeners once a
// payment has finished.

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/data/repositories/payments/payments_repository.dart';
import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/domain/models/payment.dart';
import 'package:aos_academy_app/domain/models/plan.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../testing/fakes/services/fake_api_client.dart';
import '../../../../testing/fakes/services/fake_external_link_service.dart';
import '../../../../testing/fakes/services/fake_token_storage_service.dart';

void main() {
  late FakeExternalLinkService links;
  late PaymentsRepository payments;
  late AcademyChanges changes;
  final url = Uri.parse('https://rzp.io/i/abc');
  Future<Result<PayLink>> made() async => Result.ok(PayLink(paymentId: 7, url: url, amountPaise: 100));

  setUp(() {
    links = FakeExternalLinkService();
    changes = AcademyChanges();
    payments = PaymentsRepository(apiClient: FakeApiClient(), links: links, changes: changes);
  });

  String? code(Result<void> result) => result is Failure<void> ? (result.error as ApiException).code : null;

  test('an opened link can be opened again', () async {
    expect(payments.canReopen(7), isFalse);

    expect(await payments.openLinkOf(made()), isA<Ok<void>>());
    expect(payments.canReopen(7), isTrue);
    expect(await payments.reopen(7), isA<Ok<void>>());
    expect(links.openedOverApp, [url, url]);
  });

  test('a link that does not open is kept, says so, and the plan still hears of the payment', () async {
    links.overAppOpens = false;
    final told = <Set<Fact>>[];
    changes.addListener(() => told.add(changes.facts));

    expect(code(await payments.openLinkOf(made())), 'LINK_NOT_OPENED');
    expect(payments.canReopen(7), isTrue);
    expect(told, [
      {Fact.plan},
    ]);
  });

  test('a change with nothing to pay opens no link, and a refusal passes through', () async {
    const applied = PackageChange(paymentId: 7, amountPaise: 0, applied: true);
    expect(await payments.openLinkOf(Future.value(const Result.ok(applied))), isA<Ok<PackageChange>>());

    const refused = ApiException(status: 409, code: 'PRICE_CHANGED', message: 'The price changed.');
    expect(code(await payments.openLinkOf(Future.value(const Result<PayLink>.failure(refused)))), 'PRICE_CHANGED');

    expect(payments.canReopen(7), isFalse);
    expect(links.openedOverApp, isEmpty);
  });

  test('a payment with no link since the app started cannot reopen', () async {
    expect(code(await payments.reopen(7)), 'LINK_NOT_OPENED');
    expect(links.openedOverApp, isEmpty);
  });

  test('listeners hear once a payment has finished', () async {
    final api = FakeApiClient();
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    addTearDown(auth.dispose);
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
    await api.payEntries(1, [2]); // creates payment 500
    final repo = PaymentsRepository(apiClient: api, links: links, changes: changes);
    var told = 0;
    changes.addListener(() => told++);

    await repo.getPayment(500);
    expect(told, 0);

    api.settlePayment(500);
    await repo.getPayment(500);
    expect(told, 1);
  });
}
