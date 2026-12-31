// AOS26: the pay-link life: open, open again, and telling listeners once a
// payment has finished.

import 'dart:convert';

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/data/repositories/payments/payments_repository.dart';
import 'package:aos_academy_app/data/services/api/api_client.dart';
import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/domain/models/payment.dart';
import 'package:aos_academy_app/domain/models/plan.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../../testing/fakes/services/fake_api_client.dart';
import '../../../../testing/fakes/services/fake_external_link_service.dart';
import '../../../../testing/fakes/services/fake_file_save_service.dart';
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
    payments = PaymentsRepository(apiClient: FakeApiClient(), links: links, files: FakeFileSaveService(), changes: changes);
  });

  String? code(Result<Object?> result) => result is Failure<Object?> ? (result.error as ApiException).code : null;

  test('an opened link can be opened again', () async {
    expect(payments.canReopen(7), isFalse);

    expect(await payments.openLinkOf(made()), isA<Ok<void>>());
    expect(payments.canReopen(7), isTrue);
    expect(await payments.reopen(7), isA<Ok<void>>());
    expect(links.openedOverApp, [url, url]);
  });

  test('a waiting payment can be paid after the app was closed', () async {
    final api = FakeApiClient();
    await AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService())
        .login(email: 'sri@abacus.test', password: 'right password');
    await api.payEntries(1, [2]); // payment 500, then the app is closed

    final opened = PaymentsRepository(apiClient: api, links: links, files: FakeFileSaveService(), changes: changes);
    expect(await opened.getPayment(500), isA<Ok<AcademyPayment>>());
    expect(opened.canReopen(500), isTrue);
    expect(await opened.reopen(500), isA<Ok<void>>());
    expect(links.openedOverApp.single.toString(), 'https://rzp.io/i/fake500');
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
    final repo = PaymentsRepository(apiClient: api, links: links, files: FakeFileSaveService(), changes: changes);
    var told = 0;
    changes.addListener(() => told++);

    await repo.getPayment(500);
    expect(told, 0);

    api.settlePayment(500);
    await repo.getPayment(500);
    expect(told, 1);
  });

  group('downloading a receipt (AD-32)', () {
    const path = '/api/public/receipts/MT-R-000007.pdf';
    late FakeFileSaveService files;

    /// A server that gives the address, and answers the download with [download].
    PaymentsRepository serving(Future<http.Response> Function(http.Request request) download) {
      files = FakeFileSaveService();
      return PaymentsRepository(
        apiClient: ApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((req) async {
            if (req.url.path == path) return download(req);
            expect(req.url.path, '/api/academy/payments/7/receipt');
            return http.Response(jsonEncode({'receiptNo': 'MT-R-000007', 'path': '$path?pass=abc'}), 200);
          }),
        ),
        links: links,
        files: files,
        changes: changes,
      );
    }

    test('the PDF is fetched with its pass and saved under its number', () async {
      late Uri asked;
      final repo = serving((req) async {
        asked = req.url;
        return http.Response.bytes(const [37, 80, 68, 70], 200);
      });
      final result = await repo.downloadReceipt(7);
      expect(result, isA<Ok<Object?>>());
      expect('$asked', 'https://api.test$path?pass=abc');
      expect(files.saved, {'MT-R-000007.pdf': [37, 80, 68, 70]});
      expect(links.opened, isEmpty);
    });

    test('an ended address, a server error and a lost connection save nothing and say so', () async {
      final answers = <String, Future<http.Response> Function(http.Request)>{
        'RECEIPT_NOT_DOWNLOADED': (_) async => http.Response('This link has ended.', 410),
        ApiErrorCodes.serverError: (_) async => http.Response('', 500),
        ApiErrorCodes.offline: (_) async => throw http.ClientException('Connection closed'),
      };
      for (final MapEntry(key: expected, value: answer) in answers.entries) {
        expect(code(await serving(answer).downloadReceipt(7)), expected);
        expect(files.saved, isEmpty);
      }
    });
  });
}
