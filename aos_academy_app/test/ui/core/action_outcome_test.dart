// AOS26: widget tests for runAndReport / runAndReport1 and CommandApiError.refusal.

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/ui/core/action_outcome.dart';
import 'package:aos_academy_app/ui/core/command_api_error.dart';
import 'package:aos_academy_app/utils/command.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('runAndReport shows success message on Ok and errorMessage on Failure', (tester) async {
    var shouldFail = false;
    final cmd = Command0<int>(() async {
      if (shouldFail) {
        return const Result.failure(ApiException(status: 409, code: 'FAIL', message: 'Not allowed.'));
      }
      return const Result.ok(3);
    });
    addTearDown(cmd.dispose);

    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    final okValue = await runAndReport(captured, cmd, success: (n) => 'Done $n.');
    await tester.pump();
    expect(okValue, 3);
    expect(find.text('Done 3.'), findsOneWidget);

    shouldFail = true;
    final failValue = await runAndReport(captured, cmd, success: (n) => 'Done $n.');
    await tester.pump();
    expect(failValue, isNull);
    expect(find.text('Not allowed.'), findsOneWidget);
  });

  test('CommandApiError.refusal never drops a refusal, also one about a field', () async {
    final fieldErr = Command0<void>(
      () async => const Result.failure(ApiException.invalid(field: 'name', message: 'Required.')),
    );
    final refusalErr = Command0<void>(
      () async => const Result.failure(
        ApiException(
          status: 409,
          code: ApiErrorCodes.studentLimit,
          message: 'Limit reached.',
          details: {
            'offers': ['buy_addon'],
          },
        ),
      ),
    );
    addTearDown(() {
      fieldErr.dispose();
      refusalErr.dispose();
    });

    await fieldErr.execute();
    await refusalErr.execute();
    expect(fieldErr.refusal?.message, 'Required.');
    expect(refusalErr.refusal?.message, 'Limit reached.');
    expect(refusalErr.refusal?.offers, ['buy_addon']);
  });
}
