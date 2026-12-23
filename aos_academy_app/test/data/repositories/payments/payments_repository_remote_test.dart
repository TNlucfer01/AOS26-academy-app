// AOS26: the pay-link life: open, open again, and telling listeners once a
// payment has finished.

import 'package:aos_academy_app/data/repositories/auth/auth_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/payments/payments_repository_remote.dart';
import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../testing/fakes/services/fake_api_client.dart';
import '../../../../testing/fakes/services/fake_external_link_service.dart';
import '../../../../testing/fakes/services/fake_token_storage_service.dart';

void main() {
  late FakeExternalLinkService links;
  late PaymentsRepositoryRemote payments;
  final url = Uri.parse('https://rzp.io/i/abc');

  setUp(() {
    links = FakeExternalLinkService();
    payments = PaymentsRepositoryRemote(apiClient: FakeApiClient(), links: links);
  });

  String? code(Result<void> result) => result is Failure<void> ? (result.error as ApiException).code : null;

  test('an opened link can be opened again', () async {
    expect(payments.canReopen(7), isFalse);

    expect(await payments.openLink(7, url), isA<Ok<void>>());
    expect(payments.canReopen(7), isTrue);
    expect(await payments.reopen(7), isA<Ok<void>>());
    expect(links.openedOverApp, [url, url]);
  });

  test('a link that does not open is kept, and says so', () async {
    links.overAppOpens = false;

    expect(code(await payments.openLink(7, url)), 'LINK_NOT_OPENED');
    expect(payments.canReopen(7), isTrue);
  });

  test('a payment with no link since the app started cannot reopen', () async {
    expect(code(await payments.reopen(7)), 'LINK_NOT_OPENED');
    expect(links.openedOverApp, isEmpty);
  });

  test('listeners hear once a payment has finished', () async {
    final api = FakeApiClient();
    final auth = AuthRepositoryRemote(apiClient: api, tokenStorage: FakeTokenStorageService());
    addTearDown(auth.dispose);
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
    await api.payEntries(1, [2]); // creates payment 500
    final repo = PaymentsRepositoryRemote(apiClient: api, links: links);
    var told = 0;
    repo.addListener(() => told++);

    await repo.getPayment(500);
    expect(told, 0);

    api.settlePayment(500);
    await repo.getPayment(500);
    expect(told, 1);
  });
}
