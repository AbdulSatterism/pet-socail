import 'package:barksocial/features/auth/presentation/providers/session.dart';
import 'package:barksocial/features/core/services/api_exception.dart';
import 'package:barksocial/features/core/services/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _tokens = {'accessToken': 'a', 'refreshToken': 'r'};

/// Knows one code, 123456.
FakeServer _newUserServer() => FakeServer()
  ..me = FakeServer.newUser
  ..on('/auth/signup/start', (_) => {'resendAfterSeconds': 60})
  ..on('/auth/password/forgot', (_) => {'resendAfterSeconds': 60})
  ..on('/auth/signup/verify', (body) => _check(body, 'signupToken'))
  ..on('/auth/password/verify', (body) => _check(body, 'resetToken'))
  ..on('/auth/password/reset', (_) => null)
  ..on('/auth/signup/complete', (_) => _tokens);

Map<String, String> _check(Object? body, String key) {
  if ((body! as Map)['code'] != '123456') {
    throw const ApiException(ApiException.codeInvalid, status: 400);
  }
  return {key: 'proof'};
}

Future<void> _enterEmail(WidgetTester tester) async {
  await tester.enterText(findField('Email'), 'nadia@example.test');
  await tapText(tester, 'Continue');
}

Future<void> _enterPasswords(WidgetTester tester) async {
  await tester.enterText(findField('Password'), 'Good-Pass-1');
  await tester.enterText(findField('Confirm password'), 'Good-Pass-1');
}

void main() {
  testWidgets('a new user reaches Home, and a restart keeps every step', (tester) async {
    final server = _newUserServer();
    final storage = MemoryStorage();
    Future<void> restart() async => pumpApp(tester, server: server, storage: storage);

    await restart();
    await tapText(tester, "Let's go");
    expect(find.text('Continue with Google'), findsOneWidget);
    await tapText(tester, 'Continue with email');

    await tester.enterText(findField('Email'), 'nadia');
    await tapText(tester, 'Continue');
    expect(find.text('Enter a valid email.'), findsOneWidget);
    await _enterEmail(tester);
    expect(find.text('Enter the code sent to nadia@example.test'), findsOneWidget);
    expect(find.textContaining('You can ask for a new code in'), findsOneWidget);

    await restart();
    expect(find.text('6-digit code'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pumpAndSettle();
    expect(find.textContaining('This code is not right'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();

    await restart();
    await _enterPasswords(tester);
    await tapText(tester, 'Continue');
    expect(find.text('Please confirm this to continue.'), findsOneWidget);
    await tapText(tester, 'I am 13 or older and I accept the terms.');
    await tapText(tester, 'Continue');
    expect(storage.values.containsKey('auth_draft'), isFalse);

    await restart();
    expect(find.text('Owner profile setup'), findsOneWidget);
    await tapText(tester, 'Next');
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Select your city.'), findsOneWidget);
    await tester.enterText(findField('Full name'), 'Nadia');
    await tapText(tester, 'Select your city');
    await tapText(tester, 'Dhaka');
    await tapText(tester, 'Next');
    expect(find.text('Select your area.'), findsOneWidget);
    await tapText(tester, 'Select your area');
    await tapText(tester, 'Banani');
    await tapText(tester, 'Next');

    await restart();
    expect(find.text('Primary pet profile setup'), findsOneWidget);
    await tester.enterText(findField('Pet name'), 'Milo');
    await tapText(tester, 'Complete and enter BarkSocial');
    expect(find.text('Select a species.'), findsOneWidget);
    await tapText(tester, 'Cat 🐱');
    await tapText(tester, 'Complete and enter BarkSocial');
    expect(find.text('No posts yet'), findsOneWidget);

    await restart();
    expect(find.text('No posts yet'), findsOneWidget);
    final pet = server.sent.lastWhere((r) => r.$1 == 'POST /me/pets').$2! as Map;
    expect(pet, containsPair('species', 'CAT'));
    expect(pet.containsKey('avatarMediaId'), isFalse);
  });

  testWidgets('back goes from the pet page to the owner page', (tester) async {
    await pumpApp(
      tester,
      server: FakeServer()..me = {...FakeServer.newUser, 'nextStep': 'PET_PROFILE'},
      storage: signedInStorage({...FakeServer.newUser, 'nextStep': 'PET_PROFILE'}),
    );
    expect(find.text('Primary pet profile setup'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Owner profile setup'), findsOneWidget);
  });

  testWidgets('a forgotten password ends on the login page', (tester) async {
    final server = _newUserServer();
    await pumpApp(tester, server: server, storage: MemoryStorage({'welcomed': '1'}));
    await tapText(tester, 'Log in');
    await tapText(tester, 'Forgot password?');
    await _enterEmail(tester);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
    expect(find.text('Create new password'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing);
    await _enterPasswords(tester);
    await tapText(tester, 'Continue');
    expect(find.textContaining('Your password is changed'), findsOneWidget);
    expect(server.sent.last.$2, {'resetToken': 'proof', 'password': 'Good-Pass-1'});
  });

  testWidgets('login explains a suspension', (tester) async {
    final server = FakeServer()
      ..on('/auth/login', (_) => throw const ApiException(ApiException.suspended, status: 403));
    await pumpApp(tester, server: server, storage: MemoryStorage({'welcomed': '1'}));
    await tapText(tester, 'Log in');
    await tester.enterText(findField('Email'), 'nadia@example.test');
    await tester.enterText(findField('Password'), 'Good-Pass-1');
    await tapText(tester, 'Log in');
    expect(find.textContaining('This account is suspended'), findsOneWidget);
  });

  testWidgets('a suspended user is signed out with the reason', (tester) async {
    final storage = signedInStorage();
    final container = await pumpApp(tester, storage: storage);
    expect(find.text('No posts yet'), findsOneWidget);
    await container.read(tokensProvider).end(ApiException.suspended);
    await tester.pumpAndSettle();
    expect(find.textContaining('This account is suspended'), findsOneWidget);
    expect(storage.values.keys, ['welcomed']);
  });

  testWidgets('opens without network and offers a retry when nothing is saved', (tester) async {
    var online = false;
    final server = FakeServer()
      ..on('/me', (_) {
        if (!online) throw const ApiException(ApiException.network);
        return FakeServer.doneUser;
      });
    await pumpApp(tester, server: server, storage: signedInStorage());
    expect(find.text('No posts yet'), findsOneWidget);

    final storage = signedInStorage()..values.remove('me');
    await pumpApp(tester, server: server, storage: storage);
    expect(find.textContaining('Cannot reach the server'), findsOneWidget);
    online = true;
    await tapText(tester, 'Try again');
    expect(find.text('No posts yet'), findsOneWidget);
  });

  testWidgets('log out asks first and removes everything about the user', (tester) async {
    final storage = signedInStorage()..values['recent_profiles'] = '["p9"]';
    final server = FakeServer();
    final container = await pumpApp(tester, server: server, storage: storage);
    await tester.tap(findTab('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(findTab('Settings'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Log out');
    expect(container.read(sessionProvider).value, isA<SignedIn>());
    await tapText(tester, 'Log out');
    expect(find.text('Continue with email'), findsOneWidget);
    expect(storage.values.keys, ['welcomed']);
    // The live connection belongs to the old user.
    expect(server.socket.connectionBus.hasListener, isFalse);
  });

  testWidgets('the setup pages fit a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpApp(tester, storage: MemoryStorage());
    await tapText(tester, "Let's go");
    await tapText(tester, 'Log in');
    await pumpApp(tester, server: _newUserServer(), storage: signedInStorage(FakeServer.newUser));
    expect(tester.takeException(), isNull);
    // The input accepts text while the keyboard covers half of the page.
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    await tester.enterText(findField('Bio'), 'Hello');
    expect(tester.takeException(), isNull);
  });
}
