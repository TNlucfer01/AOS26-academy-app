// AOS26: the shared loading, offline, error and empty looks (#131).

import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:aos_academy_app/ui/core/ui/async_load_view.dart';
import 'package:aos_academy_app/ui/core/ui/empty_state.dart';
import 'package:aos_academy_app/utils/command.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('loading shows skeleton rows, not a lone spinner', (tester) async {
    await tester.pumpWidget(_host(AsyncLoadView(running: true, error: null, onRetry: () {})));
    expect(find.byKey(const Key('async-load-skeleton')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('no connection shows the offline look with Try again, not a server error', (tester) async {
    var retried = false;
    await tester.pumpWidget(_host(AsyncLoadView(
      running: false,
      error: offlineErrorMessage,
      retryKey: const Key('retry'),
      onRetry: () => retried = true,
    )));
    expect(find.byKey(const Key('async-load-offline')), findsOneWidget);
    expect(find.text("You're offline"), findsOneWidget);
    expect(find.text(offlineErrorMessage), findsNothing);
    await tester.tap(find.byKey(const Key('retry')));
    expect(retried, isTrue);
  });

  testWidgets('a server error shows its message and Try again', (tester) async {
    await tester.pumpWidget(_host(AsyncLoadView(running: false, error: 'Server busy.', onRetry: () {})));
    expect(find.text('Server busy.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byKey(const Key('async-load-offline')), findsNothing);
  });

  testWidgets('an empty list shows a title, one sentence and its one action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(_host(EmptyState(
      titleKey: const Key('empty-title'),
      title: 'No tests yet',
      body: 'Send a test to one level or a few students.',
      actionLabel: 'New test',
      actionKey: const Key('empty-action'),
      onAction: () => tapped = true,
    )));
    expect(find.byKey(const Key('empty-title')), findsOneWidget);
    expect(find.text('Send a test to one level or a few students.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('empty-action')));
    expect(tapped, isTrue);
  });

  testWidgets('an empty look with no action shows no button', (tester) async {
    await tester.pumpWidget(_host(const EmptyState(title: 'No messages yet', body: 'Messages show here.')));
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('the empty look does not overflow at 1.3x text on a small phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.3)),
      child: _host(EmptyState(title: 'No students yet', body: 'Add your first student.', actionLabel: 'Add student', onAction: () {})),
    ));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed refresh keeps the rows and says so above them, with Retry', (tester) async {
    var retried = false;
    await tester.pumpWidget(_host(Column(children: [
      RefreshErrorBanner(message: "Couldn't refresh students.", onRetry: () => retried = true, retryKey: const Key('r')),
      const Text('Anu'),
    ])));
    expect(find.byKey(const Key('refresh-error')), findsOneWidget);
    expect(find.text('Anu'), findsOneWidget);
    await tester.tap(find.byKey(const Key('r')));
    expect(retried, isTrue);
  });

  testWidgets('the empty look has an icon circle and a blue main button', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: EmptyState(
          title: 'No tests yet',
          body: 'Send a test.',
          actionLabel: 'New test',
          actionKey: const Key('a'),
          onAction: () {},
        ),
      ),
    ));
    expect(find.byType(CircleIcon), findsOneWidget);
    final box = find.descendant(of: find.byKey(const Key('a')), matching: find.byType(Material)).first;
    expect(tester.widget<Material>(box).color, AppColors.bgBrand);
  });
}
