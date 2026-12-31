import 'dart:async';
import 'dart:convert';

import 'package:barksocial/features/core/router/go_route.dart';
import 'package:barksocial/features/core/router/routes.dart';
import 'package:barksocial/features/core/services/api_exception.dart';
import 'package:barksocial/features/notifications/presentation/providers/push.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

var _minute = 0;
Map<String, dynamic> _message(String id, String body, {bool mine = false, String? clientId}) => {
  'id': id,
  'clientId': clientId ?? 'client-$id',
  'conversationId': 'c1',
  'senderId': mine ? 'p1' : 'q1',
  'type': 'TEXT',
  'body': body,
  'picture': null,
  'card': null,
  'removed': false,
  'createdAt': DateTime.utc(2026, 12, 31, 10, _minute++).toIso8601String(),
};
Map<String, dynamic> _chat({
  Map<String, dynamic>? last,
  int unread = 0,
  bool isRequest = false,
  bool isWaiting = false,
  bool online = false,
}) => {
  'id': 'c1',
  'other': FakeServer.profileJson('q1', 'Quill'),
  'lastMessage': last,
  'unreadCount': unread,
  'isRequest': isRequest,
  'isWaiting': isWaiting,
  'muted': false,
  'online': online,
  'otherReadAt': null,
  'lastMessageAt': DateTime.utc(2026, 12, 31, 10).toIso8601String(),
};

/// A server with one chat, whose messages the socket adds to.
FakeServer _server({Map<String, dynamic>? chat, List<Map<String, dynamic>>? messages}) {
  final server = FakeServer();
  final saved = messages ?? [_message('m1', 'Hello Milo')];
  server
    ..on(
      '/conversations/with/q1',
      (_) => {
        'other': FakeServer.profileJson('q1', 'Quill'),
        'chat': chat ?? _chat(),
        'canWrite': true,
      },
    )
    ..on('/conversations/c1/messages', (_) => saved)
    ..on('/conversations?kind=inbox', (_) => [chat ?? _chat(last: saved.first, unread: 1)]);
  server.socket.onRequest = (event, payload) => event == 'message:send'
      ? _message(
          'new-${payload['clientId']}',
          payload['body'] as String? ?? '',
          mine: true,
          clientId: payload['clientId'] as String,
        )
      : null;
  return server;
}

Future<ProviderContainer> _open(
  WidgetTester tester,
  FakeServer server,
  String route, {
  MemoryStorage? storage,
}) async {
  final container = await pumpApp(tester, server: server, storage: storage ?? signedInStorage());
  container.read(routerProvider).push<void>(route).ignore();
  await tester.pumpAndSettle();
  return container;
}

Future<void> _say(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tester.tap(findTab('Send'));
  await tester.pump();
}

Iterable<Map<String, dynamic>> _sent(FakeServer server) =>
    server.socket.requests.where((r) => r.$1 == 'message:send').map((r) => r.$2);

class _FakePush implements PushSource {
  final openedBus = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Future<void> register() async {}

  @override
  Stream<String> get ids => Stream.value('phone-1');

  @override
  Stream<Map<String, dynamic>> get opened => openedBus.stream;
}

void main() {
  testWidgets('a message shows at once, is sent, and is seen by the other side', (tester) async {
    final server = _server();
    await _open(tester, server, Routes.chat('q1'));
    expect(find.text('Hello Milo'), findsOneWidget);
    expect(server.socket.requests.single.$1, 'message:read');

    await _say(tester, 'Hi Quill');
    expect(find.text('Hi Quill'), findsOneWidget);
    expect(find.text('Sending'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Hi Quill'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(server.socket.told, ['typing:start', 'typing:stop']);

    server.socket.send('message:read', {
      'profileId': 'p1',
      'conversationId': 'c1',
      'at': DateTime.utc(2027).toIso8601String(),
    });
    await tester.pumpAndSettle();
    expect(find.text('Seen'), findsOneWidget);
  });

  testWidgets('messages written offline go out once, in order, also after a restart', (
    tester,
  ) async {
    final server = _server();
    final storage = signedInStorage();
    await _open(tester, server, Routes.chat('q1'), storage: storage);
    server.socket.setConnected(false);
    await tester.pumpAndSettle();
    await _say(tester, 'one');
    await _say(tester, 'two');
    await tester.pumpAndSettle();
    expect(find.text('Waiting for a connection'), findsNWidgets(2));
    expect(_sent(server), isEmpty);
    expect(jsonDecode(storage.values['outbox']!), hasLength(2));

    // The app is closed; the next start finds them on the phone.
    await tester.pumpWidget(const SizedBox());
    await _open(tester, server, Routes.chat('q1'), storage: storage);
    expect(find.text('one'), findsOneWidget);
    var lost = true;
    final answer = server.socket.onRequest;
    server.socket.onRequest = (event, payload) {
      // The first answer is lost after the server has saved the message.
      if (event == 'message:send' && lost) {
        lost = false;
        throw const ApiException(ApiException.network);
      }
      return answer(event, payload);
    };
    server.socket.setConnected(true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    final sent = [..._sent(server)];
    expect(sent.map((m) => m['body']), ['one', 'one', 'two']);
    expect(sent[0]['clientId'], sent[1]['clientId']);
    expect(storage.values.containsKey('outbox'), isFalse);
    expect(find.text('one'), findsOneWidget);
  });

  testWidgets('missed messages are fetched after a reconnect', (tester) async {
    final server = _server();
    await _open(tester, server, Routes.chat('q1'));
    server.socket.setConnected(false);
    await tester.pumpAndSettle();
    final path = server.sent.length;
    final first = DateTime.utc(2026, 12, 31, 10, _minute - 1).toIso8601String();
    server.on(
      '/conversations/c1/messages?after=$first',
      (cursor) => cursor == null ? [_message('m2', 'Second')] : [_message('m3', 'Third')],
    );
    server.cursors[('/conversations/c1/messages?after=$first', null)] = 'more';
    server.socket.setConnected(true);
    // Answers take a moment and draw nothing meanwhile.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(server.sent.length, greaterThan(path));
    final second = tester.getTopLeft(find.text('Second')).dy;
    expect(tester.getTopLeft(find.text('Third')).dy, greaterThan(second));
    expect(tester.getTopLeft(find.text('Hello Milo')).dy, lessThan(second));
  });

  testWidgets('nothing is missed when own waiting messages go out first', (tester) async {
    final server = _server();
    final last = DateTime.utc(2026, 12, 31, 10, _minute - 1).toIso8601String();
    await _open(tester, server, Routes.chat('q1'));
    server.socket.setConnected(false);
    await tester.pumpAndSettle();
    await _say(tester, 'mine');
    final missed = _message('m2', 'missed');
    var failures = 1;
    server.on('/conversations/c1/messages?after=$last', (_) {
      if (failures-- > 0) throw const ApiException(ApiException.network);
      return [missed];
    });
    Future<void> reconnect() async {
      server.socket.setConnected(true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    await reconnect();
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('missed'), findsNothing); // the connection broke again
    server.socket.setConnected(false);
    await tester.pumpAndSettle();
    await reconnect();
    expect(
      tester.getTopLeft(find.text('missed')).dy,
      lessThan(tester.getTopLeft(find.text('mine')).dy),
    );
  });

  testWidgets('events add messages once, and show typing and presence', (tester) async {
    final server = _server();
    await _open(tester, server, Routes.chat('q1'));
    final event = {'profileId': 'p1', 'message': _message('m9', 'Live')};
    server.socket
      ..send('message:new', event)
      ..send('message:new', event)
      ..send('message:new', {'profileId': 'other', 'message': _message('m8', 'Not mine')});
    await tester.pumpAndSettle();
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('Not mine'), findsNothing);

    server.socket.send('typing', {'profileId': 'p1', 'conversationId': 'c1', 'on': true});
    await tester.pump();
    await tester.pump();
    expect(find.text('typing...'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('typing...'), findsNothing);
    server.socket.send('presence', {
      'profileIds': ['q1'],
      'online': true,
    });
    await tester.pumpAndSettle();
    expect(find.text('Online'), findsOneWidget);
  });

  testWidgets('a message shows a banner, except in its own chat', (tester) async {
    final server = _server();
    final container = await pumpApp(tester, server: server, storage: signedInStorage());
    void arrive(String id, String text) => server.socket.send('message:new', {
      'profileId': 'p1',
      'message': _message(id, text),
      'banner': {'title': 'Quill', 'body': text},
    });
    arrive('b1', 'Are you there?');
    await tester.pumpAndSettle();
    expect(find.text('Quill: Are you there?'), findsOneWidget);
    await tapText(tester, 'Open');
    expect(find.text('Hello Milo'), findsOneWidget);
    arrive('b2', 'Good');
    await tester.pumpAndSettle();
    expect(find.text('Quill: Good'), findsNothing);
    expect(find.text('Good'), findsOneWidget);
    // An own message from another phone has no banner.
    container.read(routerProvider).go(Routes.home);
    server.socket.send('message:new', {
      'profileId': 'p1',
      'message': _message('b3', 'Mine', mine: true),
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Mine'), findsNothing);
  });

  testWidgets('a refused message can be tried again or deleted', (tester) async {
    final server = _server();
    final answer = server.socket.onRequest;
    server.socket.onRequest = (event, payload) => event == 'message:send'
        ? throw const ApiException('CANNOT_MESSAGE')
        : answer(event, payload);
    await _open(tester, server, Routes.chat('q1'));
    await _say(tester, 'Hi');
    await tester.pumpAndSettle();
    await tapText(tester, 'Hi');
    expect(find.text('You cannot write to this profile.'), findsOneWidget);
    server.socket.onRequest = answer;
    await tapText(tester, 'Try again');
    expect(find.text('Sent'), findsOneWidget);
  });

  testWidgets('a request can be accepted', (tester) async {
    final server = _server(chat: _chat(isRequest: true))
      ..on('/conversations/c1/accept', (_) => _chat());
    await _open(tester, server, Routes.chat('q1'));
    expect(find.textContaining('Quill is not your friend'), findsOneWidget);
    await tapText(tester, 'Accept');
    expect(find.textContaining('Quill is not your friend'), findsNothing);
  });

  testWidgets('the list shows badges, and the menu deletes a chat', (tester) async {
    var deleted = false;
    final server = _server()
      ..on('/conversations?kind=inbox', (_) => deleted ? <Object>[] : [_chat(unread: 2, last: _message('m1', 'Last words'))])
      ..on(
        '/counters',
        (_) => {
          'notifications': 4,
          'profiles': [
            {'profileId': 'p1', 'chats': 1, 'requests': 2},
          ],
        },
      )
      ..on('DELETE /conversations/c1', (_) {
        deleted = true;
        return null;
      });
    await pumpApp(tester, server: server, storage: signedInStorage());
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    await tester.tap(findTab('Messages, 3 unread'));
    await tester.pumpAndSettle();
    expect(find.text('Last words'), findsOneWidget);
    expect(find.text('2 are waiting'), findsOneWidget);
    await tester.longPress(find.text('Quill'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Delete chat');
    await tapText(tester, 'Delete chat');
    expect(find.text('No chats yet'), findsOneWidget);
  });

  testWidgets('a post can be sent into a chat', (tester) async {
    final post = {
      'id': 'z1',
      'author': FakeServer.profileJson('q2', 'Rex'),
      'caption': 'Hello',
      'visibility': 'FOLLOWERS',
      'commentsLocked': false,
      'pictures': <Object>[],
      'reactionCount': 0,
      'commentCount': 0,
      'pawed': false,
      'saved': false,
      'publishedAt': DateTime.now().toIso8601String(),
      'edited': false,
      'shareUrl': null,
    };
    final server = _server()
      ..on('/feed', (_) => [post])
      ..on('/profiles/p1/friends', (_) => <Object>[]);
    await pumpApp(tester, server: server, storage: signedInStorage());
    await tester.tap(findTab('Share'));
    await tester.pumpAndSettle();
    expect(find.text('Share a link'), findsNothing); // not public
    await tapText(tester, 'Quill');
    expect(find.text('Sent to Quill'), findsOneWidget);
    expect(_sent(server).single, containsPair('refId', 'z1'));
    expect(_sent(server).single, containsPair('type', 'POST'));
  });

  testWidgets('a notification opens its page as the right pet', (tester) async {
    final two = {
      ...FakeServer.doneUser,
      'profiles': [
        FakeServer.milo,
        {...FakeServer.milo, 'id': 'p2', 'handle': 'luna', 'name': 'Luna'},
      ],
    };
    Map<String, dynamic> row(String id, String type, {String? pet, int others = 0}) => {
      'id': id,
      'type': type,
      'profileId': pet,
      'actor': pet == null ? null : {'id': 'q1', 'name': 'Quill', 'avatarUrl': null},
      'othersCount': others,
      'entityType': pet == null ? null : 'PROFILE',
      'entityId': pet == null ? null : 'q1',
      'title': pet == null ? 'Vaccine day' : null,
      'body': pet == null ? 'On Friday' : null,
      'read': false,
      'createdAt': DateTime.now().toIso8601String(),
    };
    final server = _server()
      ..me = two
      ..on('/notifications', (_) => [
        row('n1', 'FOLLOW', pet: 'p2', others: 2),
        row('n2', 'ANNOUNCEMENT'),
      ])
      ..on('/notifications/read', (_) => null)
      ..on('/profiles/q1', (_) => FakeServer.profileJson('q1', 'Quill'));
    server.on('/me/active-profile', (body) {
      return server.me = {...two, 'activeProfileId': (body! as Map)['profileId']};
    });
    await _open(tester, server, Routes.notifications, storage: signedInStorage(two));
    expect(find.text('Vaccine day'), findsOneWidget);
    await tapText(tester, 'Quill and 2 others started following Luna');
    expect(find.text('Pet profile'), findsOneWidget);
    expect((server.me)['activeProfileId'], 'p2');
    expect(server.sent.map((r) => r.$1), contains('POST /notifications/read'));
  });

  testWidgets('a tapped push opens the chat; the phone is registered and forgotten', (
    tester,
  ) async {
    final push = _FakePush();
    final server = _server()
      ..on('/me/devices', (_) => null)
      ..on('/me/devices/remove', (_) => null);
    final container = await pumpApp(
      tester,
      server: server,
      storage: signedInStorage(),
      push: push,
    );
    expect(server.sent.map((r) => r.$1), contains('PUT /me/devices'));
    push.openedBus.add({'type': 'MESSAGE', 'profileId': 'p1', 'entityType': 'CHAT', 'entityId': 'q1'});
    await tester.pumpAndSettle();
    expect(find.text('Hello Milo'), findsOneWidget);

    container.read(routerProvider).go(Routes.settings);
    await tester.pumpAndSettle();
    await tapText(tester, 'Log out');
    await tapText(tester, 'Log out');
    expect(server.sent.map((r) => r.$1), contains('POST /me/devices/remove'));
    expect(find.text('Continue with email'), findsOneWidget);
  });

  testWidgets('push settings can be changed', (tester) async {
    final all = {'MESSAGES': true, 'FRIENDS': true, 'REACTIONS': true, 'COMMENTS': true, 'ANNOUNCEMENTS': true};
    final server = _server()
      ..on('GET /me/push-settings', (_) => all)
      ..on('PATCH /me/push-settings', (body) => {...all, ...(body! as Map).cast<String, bool>()});
    await _open(tester, server, Routes.push);
    await tapText(tester, 'Paws');
    expect(server.sent.last.$2, {'REACTIONS': false});
    expect(tester.widget<Switch>(find.byType(Switch).at(2)).value, isFalse);
  });

  testWidgets('chat fits a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final server = _server(
      chat: _chat(isRequest: true, online: true),
      messages: [_message('m1', 'A longer message that needs more than one line on a phone')],
    );
    await _open(tester, server, Routes.chat('q1'));
    expect(tester.takeException(), isNull);
    await _open(tester, server, Routes.messages);
    expect(tester.takeException(), isNull);
  });
}
