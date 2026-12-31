import 'package:barksocial/features/core/presentation/widgets/app_button.dart';
import 'package:barksocial/features/core/router/go_route.dart';
import 'package:barksocial/features/core/router/routes.dart';
import 'package:barksocial/features/core/services/api_exception.dart';
import 'package:barksocial/features/core/services/dio_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// Answers every action on one profile and keeps its state.
FakeServer _withQuill({bool isPrivate = false, String friend = 'NONE', String kind = 'PET'}) {
  final server = FakeServer();
  var follow = 'NONE', friendNow = friend, muted = false;
  Object profile(Object? _) => FakeServer.profileJson(
    'q1',
    'Quill',
    kind: kind,
    isPrivate: isPrivate,
    follow: follow,
    friend: friendNow,
    muted: muted,
    followers: follow == 'FOLLOWING' ? 4 : 3,
  );
  void act(String path, void Function() change) => server.on(path, (body) {
    change();
    return profile(body);
  });
  server.on('/profiles/q1', profile);
  act('PUT /profiles/q1/follow', () => follow = isPrivate ? 'REQUESTED' : 'FOLLOWING');
  act('DELETE /profiles/q1/follow', () => follow = 'NONE');
  act('PUT /profiles/q1/friend', () => friendNow = 'SENT');
  act('DELETE /profiles/q1/friend', () => friendNow = 'NONE');
  act('/requests/friends/q1/accept', () => (friendNow, follow) = ('FRIENDS', 'FOLLOWING'));
  act('PUT /profiles/q1/mute', () => muted = true);
  act('DELETE /profiles/q1/mute', () => muted = false);
  server.on('/profiles/q1/block', (_) => null);
  server.on('/reports', (_) => null);
  return server;
}

Future<void> _open(WidgetTester tester, FakeServer server, String route) async {
  final container = await pumpApp(tester, server: server, storage: signedInStorage());
  container.read(routerProvider).push<void>(route).ignore();
  await tester.pumpAndSettle();
}

Future<void> _tapTip(WidgetTester tester, String label) async {
  await tester.tap(findTab(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('follow and unfollow from the profile page', (tester) async {
    await _open(tester, _withQuill(), Routes.profileOf('q1'));
    expect(find.text('Owner: Quill Owner · @quill'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await tapText(tester, 'Follow');
    expect(find.text('4'), findsOneWidget);
    await tapText(tester, 'Following ▾');
    await tapText(tester, 'Unfollow');
    expect(find.text('Follow'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('a failed follow goes back and says why', (tester) async {
    final server = _withQuill()
      ..on('PUT /profiles/q1/follow', (_) => throw const ApiException(ApiException.network));
    await _open(tester, server, Routes.profileOf('q1'));
    await tapText(tester, 'Follow');
    expect(find.widgetWithText(AppButton, 'Follow'), findsOneWidget);
    expect(find.textContaining('Cannot reach the server'), findsOneWidget);
  });

  testWidgets('a private profile is asked first and shows no lists', (tester) async {
    await _open(tester, _withQuill(isPrivate: true), Routes.profileOf('q1'));
    expect(find.text('This profile is private'), findsOneWidget);
    await tapText(tester, 'followers');
    expect(find.text('Followers'), findsNothing);
    await tapText(tester, 'Follow');
    expect(find.text('Requested'), findsOneWidget);
  });

  testWidgets('every friend state has its button', (tester) async {
    await _open(tester, _withQuill(), Routes.profileOf('q1'));
    await _tapTip(tester, 'Add friend');
    await _tapTip(tester, 'Cancel friend request');
    expect(findTab('Add friend'), findsOneWidget);

    await _open(tester, _withQuill(friend: 'RECEIVED'), Routes.profileOf('q1'));
    await _tapTip(tester, 'Accept request');
    await _tapTip(tester, 'Friends');
    await tapText(tester, 'Unfriend');
    expect(findTab('Add friend'), findsOneWidget);
  });

  testWidgets('a page has no friend button', (tester) async {
    await _open(tester, _withQuill(kind: 'PAGE'), Routes.profileOf('q1'));
    expect(find.textContaining('Pet shop'), findsOneWidget);
    expect(find.text('Follow'), findsOneWidget);
    expect(findTab('Add friend'), findsNothing);
    expect(find.text('Message'), findsOneWidget);
  });

  testWidgets('mute, report and block from the menu', (tester) async {
    final server = _withQuill();
    await _open(tester, server, Routes.profileOf('q1'));
    await _tapTip(tester, 'More actions');
    await tapText(tester, 'Mute');
    expect(find.textContaining('They are not told'), findsOneWidget);
    await _tapTip(tester, 'More actions');
    expect(find.text('Unmute'), findsOneWidget);

    await tapText(tester, 'Report');
    await tapText(tester, 'Send report');
    expect(find.text('Choose a reason.'), findsOneWidget);
    await tapText(tester, 'Animal cruelty');
    await tapText(tester, 'Send report');
    expect(find.textContaining('Our team will look at it'), findsOneWidget);
    expect(server.sent.last.$2, containsPair('reason', 'ANIMAL_CRUELTY'));

    await _tapTip(tester, 'More actions');
    await tapText(tester, 'Block');
    expect(find.text('Block Quill Owner?'), findsOneWidget);
    await tapText(tester, 'Block');
    // The page of a blocked profile closes.
    expect(find.text('No posts yet'), findsOneWidget);
    expect(find.text('Pet profile'), findsNothing);
    expect(find.textContaining('You can undo this'), findsOneWidget);
  });

  testWidgets('search shows results, remembers what was opened and loads more', (tester) async {
    const pets = '/search/profiles?q=qu&kind=PET';
    final server = _withQuill()
      ..on(
        pets,
        (cursor) => cursor == null
            ? [FakeServer.profileJson('q1', 'Quill')]
            : [FakeServer.profileJson('q2', 'Quincy')],
      )
      ..cursors[(pets, null)] = 'next'
      ..on('/search/profiles?q=qu&kind=PAGE', (_) => <Object>[])
      ..on('/search/suggested', (_) => [FakeServer.profileJson('s1', 'Simba')])
      ..on('/profiles', (_) => [FakeServer.profileJson('q1', 'Quill')]);
    final storage = signedInStorage();
    await pumpApp(tester, server: server, storage: storage);
    await _tapTip(tester, 'Search');
    expect(find.text('Simba'), findsOneWidget);
    expect(find.text('Recent'), findsNothing);

    await tester.enterText(find.byType(TextField), 'qu');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Quincy'), findsOneWidget); // the second page
    await tapText(tester, 'Pages');
    expect(find.text('Nothing found'), findsOneWidget);
    await tapText(tester, 'Pets');
    await tapText(tester, 'Quill');
    expect(find.text('Pet profile'), findsOneWidget);
    expect(storage.values['recent_profiles'], '["q1"]');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tapTip(tester, 'Clear');
    expect(find.text('Recent'), findsOneWidget);
    await tapText(tester, 'Clear');
    expect(find.text('Recent'), findsNothing);
  });

  testWidgets('switching the profile changes who acts and what is shown', (tester) async {
    final two = {
      ...FakeServer.doneUser,
      'profiles': [
        FakeServer.milo,
        {...FakeServer.milo, 'id': 'p2', 'handle': 'luna', 'name': 'Luna'},
      ],
    };
    final server = FakeServer()
      ..me = two
      ..on('/profiles/p2', (_) => FakeServer.profileJson('p2', 'Luna', isOwn: true));
    server.on('/me/active-profile', (body) {
      return server.me = {...two, 'activeProfileId': (body! as Map)['profileId']};
    });
    final container = await pumpApp(tester, server: server, storage: signedInStorage(two));
    expect(container.read(actingProfileProvider).id, 'p1');
    await _tapTip(tester, 'Profile');
    await tapText(tester, 'Milo');
    await tapText(tester, 'Luna');
    expect(container.read(actingProfileProvider).id, 'p2');
    expect(find.text('You are Luna now'), findsOneWidget);
    expect(find.textContaining('@luna'), findsOneWidget);
  });

  testWidgets('a new page becomes the acting profile', (tester) async {
    final server = FakeServer();
    server
      ..on('/me/pages', (_) {
        server.me = {
          ...server.me,
          'profiles': [
            FakeServer.milo,
            {'id': 'g1', 'kind': 'PAGE', 'handle': 'paws', 'name': 'Paws', 'pageCategory': 'SHELTER'},
          ],
        };
        return <String, dynamic>{};
      })
      ..on('/me/active-profile', (_) => server.me = {...server.me, 'activeProfileId': 'g1'})
      ..on('/profiles/g1', (_) => FakeServer.profileJson('g1', 'Paws', kind: 'PAGE', isOwn: true));
    final container = await pumpApp(tester, server: server, storage: signedInStorage());
    await _tapTip(tester, 'Profile');
    await tapText(tester, 'Milo');
    await tapText(tester, 'Create a page');
    await tapText(tester, 'Create');
    expect(find.text('Select a category.'), findsOneWidget);
    await tester.enterText(findField('Page name'), 'Paws');
    await tapText(tester, 'Select a category');
    await tapText(tester, 'Shelter');
    await tapText(tester, 'Create');
    expect(container.read(actingProfileProvider).id, 'g1');
    expect(find.text('You are Paws now'), findsOneWidget);
  });

  testWidgets('editing a pet sends every field, and null for a cleared one', (tester) async {
    final server = FakeServer()..on('/me/profiles/p1', (_) => <String, dynamic>{});
    await pumpApp(tester, server: server, storage: signedInStorage());
    await _tapTip(tester, 'Profile');
    await tapText(tester, 'Edit profile');
    expect(find.text('Milo'), findsWidgets);
    await tester.enterText(findField('Traits (optional)'), 'Loves naps');
    await tapText(tester, 'Save');
    final sent = server.sent.firstWhere((r) => r.$1 == 'PATCH /me/profiles/p1').$2! as Map;
    expect(sent, containsPair('breed', 'Persian'));
    expect(sent, containsPair('gender', null));
    expect(sent['traits'], ['Loves naps']);
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('friend requests can be accepted', (tester) async {
    var waiting = true;
    final server = _withQuill(friend: 'RECEIVED')
      ..on(
        '/requests/friends',
        (_) => waiting ? [FakeServer.profileJson('q1', 'Quill')] : <Object>[],
      )
      ..on('/requests/friends/q1/accept', (_) {
        waiting = false;
        return FakeServer.profileJson('q1', 'Quill', friend: 'FRIENDS');
      });
    await _open(tester, server, Routes.requests);
    await _tapTip(tester, 'Accept');
    expect(find.text('Quill'), findsNothing);
    expect(find.text('No requests'), findsOneWidget);
  });

  testWidgets('blocked owners can be unblocked', (tester) async {
    var blocked = true;
    final server = FakeServer()
      ..on(
        '/blocks',
        (_) => [
          if (blocked)
            {
              'userId': 'u2',
              'ownerName': 'Ben',
              'profileNames': ['Rex', 'Tom'],
            },
        ],
      )
      ..on('DELETE /blocks/u2', (_) {
        blocked = false;
        return null;
      });
    await _open(tester, server, Routes.blocked);
    expect(find.text('Rex, Tom'), findsOneWidget);
    await tapText(tester, 'Unblock');
    expect(find.text('Nobody is blocked'), findsOneWidget);
  });

  testWidgets('deleting the account logs out; a later login offers to keep it', (tester) async {
    final server = FakeServer()
      ..on('POST /me/deletion', (body) {
        if ((body! as Map)['password'] != 'Good-Pass-1') {
          throw const ApiException('PASSWORD_WRONG', status: 400);
        }
        return null;
      });
    final storage = signedInStorage();
    final container = await pumpApp(tester, server: server, storage: storage);
    container.read(routerProvider).push<void>(Routes.deleteAccount).ignore();
    await tester.pumpAndSettle();
    await tester.enterText(findField('Password'), 'nope');
    await tester.pump();
    await tapText(tester, 'Delete my account');
    expect(find.text('The password is wrong.'), findsOneWidget);
    await tester.enterText(findField('Password'), 'Good-Pass-1');
    await tester.pump();
    await tapText(tester, 'Delete my account');
    expect(find.textContaining('will be deleted in 14 days'), findsOneWidget);
    expect(storage.values.keys, ['welcomed']);

    final waiting = {...FakeServer.doneUser, 'deleteAfter': '2027-01-14T10:00:00.000Z'};
    server
      ..me = waiting
      ..on('DELETE /me/deletion', (_) => server.me = FakeServer.doneUser);
    await pumpApp(tester, server: server, storage: signedInStorage(waiting));
    expect(find.text('Your account is being deleted'), findsOneWidget);
    await tapText(tester, 'Keep my account');
    expect(find.text('No posts yet'), findsOneWidget);
  });

  testWidgets('a profile fits a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _open(tester, _withQuill(friend: 'RECEIVED'), Routes.profileOf('q1'));
    expect(tester.takeException(), isNull);
    await _tapTip(tester, 'More actions');
    expect(tester.takeException(), isNull);
  });
}
