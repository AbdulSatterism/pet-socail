import 'dart:async';

import 'package:barksocial/app/app.dart';
import 'package:barksocial/features/core/presentation/widgets/app_avatar.dart';
import 'package:barksocial/features/core/presentation/widgets/app_button.dart';
import 'package:barksocial/features/core/presentation/widgets/app_sheet.dart';
import 'package:barksocial/features/core/presentation/widgets/app_text_field.dart';
import 'package:barksocial/features/core/presentation/widgets/state_views.dart';
import 'package:barksocial/features/core/services/api_exception.dart';
import 'package:barksocial/features/core/services/dio_client.dart';
import 'package:barksocial/features/core/services/socket_service.dart';
import 'package:barksocial/features/core/theme/app_theme.dart';
import 'package:barksocial/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeSocket implements SocketService {
  final controller = StreamController<String>.broadcast();

  @override
  Stream<String> get pongs => controller.stream;

  @override
  Stream<bool> get connection => Stream.value(true);

  @override
  void dispose() {}
}

/// Answers over the socket before the HTTP reply, which is the harder order.
class _FakeClient implements DioClient {
  _FakeClient(this.socket, {this.error});

  final _FakeSocket socket;
  final ApiException? error;

  @override
  Future<T> post<T>(String path, {Object? body}) async {
    if (error case final error?) throw error;
    socket.controller.add('job-1');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    return <String, dynamic>{'requestId': 'job-1'} as T;
  }

  @override
  Future<T> get<T>(String path, {Map<String, dynamic>? query}) => throw UnimplementedError();
}

Future<void> pumpApp(WidgetTester tester, {ApiException? error}) async {
  final socket = _FakeSocket();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        socketServiceProvider.overrideWithValue(socket),
        dioClientProvider.overrideWithValue(_FakeClient(socket, error: error)),
      ],
      child: const BarkSocialApp(),
    ),
  );
  await tester.pumpAndSettle();
}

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

// find.byTooltip only knows the tooltip of the old Material library.
Finder findTab(String label) =>
    find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == label);

Future<void> runCheck(WidgetTester tester) async {
  await tester.tap(findTab('Profile'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Run check'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Run check'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('every tab opens its own page', (tester) async {
    await pumpApp(tester);
    expect(find.text('No posts yet'), findsOneWidget);

    for (final (tab, title) in [
      ('Events', 'No events yet'),
      ('Pet Hub', 'No listings yet'),
      ('Reels', 'No reels yet'),
      ('Profile', 'No pet profile yet'),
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
    await pumpApp(tester);
    await runCheck(tester);
    expect(find.textContaining('Answer received'), findsOneWidget);
  });

  testWidgets('connection check explains a network error', (tester) async {
    await pumpApp(tester, error: const ApiException(ApiException.network));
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
