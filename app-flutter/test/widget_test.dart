import 'package:barksocial/features/core/presentation/widgets/app_avatar.dart';
import 'package:barksocial/features/core/presentation/widgets/app_button.dart';
import 'package:barksocial/features/core/presentation/widgets/app_sheet.dart';
import 'package:barksocial/features/core/presentation/widgets/app_text_field.dart';
import 'package:barksocial/features/core/presentation/widgets/state_views.dart';
import 'package:barksocial/features/core/services/api_exception.dart';
import 'package:barksocial/features/core/theme/app_theme.dart';
import 'package:barksocial/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Future<void> pumpWidgets(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: buildAppTheme(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  ),
);

Future<void> runCheck(WidgetTester tester) async {
  await tester.tap(findTab('Profile'));
  await tester.pumpAndSettle();
  // "Run check" lives in the profile grid's footer, so scroll that grid — not the
  // empty-state's own inner scroll view, which may be last in the tree.
  await tester.scrollUntilVisible(
    find.text('Run check'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Run check'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('every tab opens its own page', (tester) async {
    await pumpApp(tester, storage: signedInStorage());
    expect(find.text('No posts yet'), findsOneWidget);

    for (final (tab, title) in [
      ('Events', 'No events yet'),
      ('Pet Hub', 'No listings yet'),
      ('Reels', 'No reels yet'),
      ('Profile', 'Edit profile'),
      ('Home', 'No posts yet'),
    ]) {
      await tester.tap(findTab(tab));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
    }
  });

  testWidgets('a sheet opens, shows its content and returns a value', (tester) async {
    String? result;
    await pumpWidgets(
      tester,
      Builder(
        builder: (context) => AppButton(
          label: 'Open',
          onPressed: () async {
            result = await showAppSheet<String>(
              context,
              title: 'Choose',
              builder: (context) => AppButton(
                label: 'First',
                onPressed: () => Navigator.of(context).pop('first'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Choose'), findsOneWidget);
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    expect(result, 'first');
  });

  testWidgets('connection check passes when the answer comes first', (tester) async {
    await pumpApp(tester, storage: signedInStorage());
    await runCheck(tester);
    expect(find.textContaining('Answer received'), findsOneWidget);
  });

  testWidgets('connection check explains a network error', (tester) async {
    final server = FakeServer()
      ..on('/dev/ping', (_) => throw const ApiException(ApiException.network));
    await pumpApp(tester, server: server, storage: signedInStorage());
    await runCheck(tester);
    expect(find.textContaining('Cannot reach the server'), findsOneWidget);
  });

  testWidgets('a loading button ignores taps', (tester) async {
    var taps = 0;
    Widget button({required bool loading}) =>
        AppButton(label: 'Save', loading: loading, onPressed: () => taps++);

    await pumpWidgets(tester, button(loading: false));
    await tester.tap(find.byType(AppButton));
    await pumpWidgets(tester, button(loading: true));
    await tester.tap(find.byType(AppButton));
    expect(taps, 1);
  });

  testWidgets('input, avatar and error view show their content', (tester) async {
    var retries = 0;
    await pumpWidgets(
      tester,
      Column(
        children: [
          const AppTextField(label: 'Email', errorText: 'Not valid'),
          const AppAvatar(name: 'Milo'),
          Expanded(
            child: ErrorView(
              error: const ApiException(ApiException.rateLimited),
              onRetry: () => retries++,
            ),
          ),
        ],
      ),
    );
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Not valid'), findsOneWidget);
    expect(find.bySemanticsLabel('Milo'), findsOneWidget);
    expect(find.textContaining('Too many attempts'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retries, 1);
  });

  test('server errors keep their code', () {
    final options = RequestOptions(path: '/x');
    final error = ApiException.fromDio(
      DioException(
        requestOptions: options,
        response: Response(
          requestOptions: options,
          statusCode: 429,
          data: {
            'error': {'code': 'RATE_LIMITED', 'message': 'Too many'},
          },
        ),
      ),
    );
    expect(error.code, ApiException.rateLimited);
    expect(error.status, 429);
    expect(ApiException.fromDio(DioException(requestOptions: options)).code, ApiException.network);
  });
}
