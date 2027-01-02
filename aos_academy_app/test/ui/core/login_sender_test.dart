// AOS26: approving many students and sending their logins, a few in each call
// (#200): the order, stopping, going on, and what is reported at the end.

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/students/students_repository.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/ui/core/login_sender.dart';
import 'package:aos_academy_app/utils/command.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeApiClient api;
  late StudentsRepository repository;
  late LoginSender sender;
  late List<Student> twelve;
  var reloads = 0;

  setUp(() async {
    twelve = [for (var id = 201; id <= 212; id++) fakeStudent(id, 'Student $id', 1, waiting: true)];
    api = FakeApiClient(students: [for (final s in twelve) FakeStudent(1, s)]);
    final signedIn = await api.login(email: 'sri@abacus.test', password: 'right password');
    if (signedIn case Ok(:final value)) api.session.setToken(value.token);
    repository = StudentsRepository(apiClient: api, changes: AcademyChanges());
    reloads = 0;
    repository.addListener(() => reloads++);
    sender = LoginSender(students: repository);
  });

  tearDown(() => repository.dispose());

  test('sends 5 at a time, in order, and the lists reload once', () async {
    final seen = <int>[];
    sender.addListener(() => seen.add(sender.done));
    await sender.start(twelve);

    expect([for (final call in api.approveCalls) call.length], [5, 5, 2]);
    expect([for (final call in api.approveCalls) ...call], [for (final s in twelve) s.id]);
    expect(seen.toSet(), {0, 5, 10, 12});
    expect((sender.finished, sender.approved), (true, 12));
    expect(sender.notSent, isEmpty);
    expect(sender.refused, isEmpty);
    expect(reloads, 1);
    sender.dispose();
  });

  test('no internet part way: it stops, says so, and goes on from there', () async {
    void loseInternet() {
      if (sender.done == 5) api.offline = true;
    }

    sender.addListener(loseInternet);
    await sender.start(twelve);
    expect((sender.done, sender.finished, sender.running), (5, false, false));
    expect(sender.stopped?.message, offlineErrorMessage);
    expect(reloads, 1, reason: 'the 5 approved ones show in the lists');

    sender.removeListener(loseInternet);
    api.offline = false;
    await sender.resume();
    expect((sender.finished, sender.approved, sender.stopped), (true, 12, null));
    sender.dispose();
  });

  test('a call whose answer was lost: students approved by it count as approved', () async {
    api.students.first.student = fakeStudent(201, 'Student 201', 1); // the server did approve them
    await sender.start(twelve);
    expect(sender.approved, 12);
    expect(sender.refused, isEmpty);
    sender.dispose();
  });

  test('the plan ends part way: it stops with Renew and counts nobody it refused', () async {
    for (final s in twelve.skip(7)) {
      api.approveRefusals[s.id] = (code: 'NOT_ACTIVE', message: 'Your plan has ended.', offers: const ['renew']);
    }
    await sender.start(twelve);
    expect(sender.stopped, isNotNull);
    expect((sender.stopped!.message, sender.stopped!.offers.single), ('Your plan has ended.', 'renew'));
    expect((sender.done, sender.approved), (7, 7));
    expect(sender.refused, isEmpty);

    api.approveRefusals.clear();
    await sender.resume();
    expect((sender.finished, sender.approved), (true, 12));
    sender.dispose();
  });

  test('a login that went on one channel is not listed, even when the other failed', () async {
    api.loginChannels = const ['email', 'whatsapp'];
    api.loginFails[201] = const ['email'];
    api.loginFails[202] = const ['email', 'whatsapp'];
    await sender.start(twelve);
    expect([for (final n in sender.notSent) n.student.id], [202]);
    expect(sender.notSent.single.words, allOf(contains('Email · '), contains('WhatsApp · ')));
    sender.dispose();
  });

  test('says whose login did not go, and who was not approved', () async {
    api.loginFails[202] = const ['whatsapp'];
    api.approveRefusals[203] = (code: 'INVALID', message: 'No level.', offers: const []);
    await sender.start(twelve);
    expect((sender.finished, sender.approved), (true, 11));
    expect([for (final n in sender.notSent) n.student.id], [202]);
    expect(sender.notSent.single.words, 'WhatsApp · 98765 43210 · Not sent: the provider refused it');
    expect([for (final r in sender.refused) (r.student.id, r.words)], [(203, 'No level.')]);
    sender.dispose();
  });

  test('closing the screen stops after the call under way', () async {
    final sending = sender.start(twelve);
    sender.dispose();
    await sending;
    expect(api.approveCalls, hasLength(1));
    expect(reloads, 1);
  });
}
