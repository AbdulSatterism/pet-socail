import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:barksocial/app/app.dart';
import 'package:barksocial/features/core/presentation/widgets/app_picture.dart';
import 'package:barksocial/features/core/services/api_exception.dart';
import 'package:barksocial/features/core/services/app_storage.dart';
import 'package:barksocial/features/core/services/dio_client.dart';
import 'package:barksocial/features/core/services/socket_service.dart';
import 'package:barksocial/features/notifications/presentation/providers/push.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A transparent PNG of one pixel.
final onePixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class MemoryStorage implements AppStorage {
  MemoryStorage([Map<String, String>? values]) : values = {...?values};

  final Map<String, String> values;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

/// A phone without Google services.
class NoPush implements PushSource {
  const NoPush();

  @override
  Future<void> register() async {}

  @override
  Stream<String> get ids => const Stream.empty();

  @override
  Stream<Map<String, dynamic>> get opened => const Stream.empty();
}

class FakeSocket implements SocketService {
  final answers = StreamController<String>.broadcast();
  final kicks = StreamController<void>.broadcast();

  @override
  Stream<String> get pongs => answers.stream;

  final eventBus = StreamController<SocketEvent>.broadcast();
  final connectionBus = StreamController<bool>.broadcast();
  final told = <String>[];
  final requests = <(String, Map<String, dynamic>)>[];

  /// Answers `request`. Throws like the real one when the server refuses.
  Object? Function(String event, Map<String, dynamic> payload) onRequest = (_, _) => null;

  void send(String name, [Map<String, dynamic> data = const {}]) =>
      eventBus.add((name: name, data: data));

  void setConnected(bool value) {
    isConnected = value;
    connectionBus.add(value);
  }

  @override
  bool isConnected = true;

  @override
  Stream<SocketEvent> get events => eventBus.stream;

  @override
  Future<Object?> request(String event, Map<String, dynamic> payload) async {
    if (!isConnected) throw const ApiException(ApiException.network);
    requests.add((event, payload));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    return onRequest(event, payload);
  }

  @override
  void tell(String event, Map<String, dynamic> payload) => told.add(event);

  @override
  void pause() => setConnected(false);

  @override
  Stream<bool> get connection async* {
    yield isConnected;
    yield* connectionBus.stream;
  }

  @override
  Stream<void> get kicked => kicks.stream;

  @override
  void connect() {}

  @override
  void dispose() {}
}

typedef Handler = Object? Function(Object? body);

/// Answers requests by path and remembers what was sent.
class FakeServer implements DioClient {
  FakeServer() {
    // The live answer comes before the HTTP reply, which is the harder order.
    on('/dev/ping', (_) {
      socket.answers.add('job-1');
      return {'requestId': 'job-1'};
    });
    on('/places/cities', (_) => cities);
    on('/search/suggested', (_) => <Object>[]);
    on('/feed', (_) => <Object>[]);
    on('/reels', (_) => <Object>[]);
    on('/stories', (_) => <Object>[]);
    on('/counters', (_) => {'notifications': 0, 'profiles': <Object>[]});
    on('/profiles/p1', (_) => profileJson('p1', 'Milo', isOwn: true));
    on('/me', (body) {
      if (body is Map<String, dynamic>) {
        me = {
          ...me,
          'fullName': body['fullName'],
          'city': {'id': 1, 'name': 'Dhaka'},
          'nextStep': 'PET_PROFILE',
        };
      }
      return me;
    });
    on('/me/pets', (body) {
      me = {
        ...me,
        'nextStep': 'DONE',
        'activeProfileId': 'p1',
        'profiles': [
          {...milo, 'name': (body! as Map)['name']},
        ],
      };
      return milo;
    });
  }

  static const milo = {
    'id': 'p1',
    'kind': 'PET',
    'handle': 'milo',
    'name': 'Milo',
    'species': 'CAT',
    'breed': 'Persian',
  };
  /// A profile as the API sends it.
  static Map<String, dynamic> profileJson(
    String id,
    String name, {
    bool isOwn = false,
    bool isPrivate = false,
    String kind = 'PET',
    String follow = 'NONE',
    String friend = 'NONE',
    bool muted = false,
    int followers = 3,
  }) => {
    'id': id,
    'kind': kind,
    'handle': name.toLowerCase(),
    'name': name,
    'ownerName': '$name Owner',
    'species': kind == 'PET' ? 'CAT' : null,
    'pageCategory': kind == 'PAGE' ? 'PET_SHOP' : null,
    'verified': false,
    'isPrivate': isPrivate,
    'canSeeContent': isOwn || !isPrivate || follow == 'FOLLOWING',
    'postCount': 0,
    'followerCount': followers,
    'followingCount': 2,
    'friendCount': 1,
    'traits': ['Playful'],
    'relation': {
      'isOwn': isOwn,
      'follow': follow,
      'followsMe': false,
      'friend': friend,
      'muted': muted,
    },
  };

  static const cities = [
    {
      'id': 1,
      'name': 'Dhaka',
      'areas': [
        {'id': 11, 'name': 'Banani'},
      ],
    },
    {'id': 2, 'name': 'Sylhet', 'areas': <Object>[]},
  ];
  static const newUser = <String, dynamic>{
    'id': 'u1',
    'email': 'nadia@example.test',
    'fullName': null,
    'nextStep': 'OWNER_PROFILE',
    'profiles': <Object>[],
  };
  static final doneUser = <String, dynamic>{
    ...newUser,
    'fullName': 'Nadia',
    'nextStep': 'DONE',
    'activeProfileId': 'p1',
    'profiles': [milo],
  };

  static final _emptyList = RegExp(r'^/profiles/\w+/(posts|stories)$|messages\?after=');

  final socket = FakeSocket();
  final sent = <(String, Object?)>[];
  final _handlers = <String, Handler>{};
  Map<String, dynamic> me = doneUser;

  /// [path] alone answers every method; `PUT /x` answers only that one.
  void on(String path, Handler handler) => _handlers[path] = handler;

  /// The next cursor for a page of a list, by path and the cursor that was sent.
  final cursors = <(String, String?), String>{};

  Future<T> _answer<T>(String path, Object? body, [String method = 'GET']) async {
    sent.add((method == 'GET' ? path : '$method $path', body));
    // Profiles without posts and stories, unless a test gives them some.
    if (!_handlers.containsKey(path) && _emptyList.hasMatch(path)) return <dynamic>[] as T;
    final handler = _handlers['$method $path'] ?? _handlers[path] ?? (throw StateError('No fake answer for $path'));
    final answer = handler(body);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    // As decoded from JSON.
    return (answer == null ? null : jsonDecode(jsonEncode(answer))) as T;
  }

  @override
  Future<T> get<T>(String path, {Map<String, dynamic>? query}) => _answer(path, null);

  @override
  Future<T> post<T>(String path, {Object? body, String? actingAs}) =>
      _answer(path, body, 'POST');

  @override
  Future<T> patch<T>(String path, {Object? body}) => _answer(path, body, 'PATCH');

  @override
  Future<T> put<T>(String path, {Object? body}) => _answer(path, body, 'PUT');

  @override
  Future<T> delete<T>(String path) => _answer(path, null, 'DELETE');

  /// The handler of a list gets the cursor.
  @override
  Future<PageOf<Map<String, dynamic>>> getPage(String path, {String? cursor}) async {
    final items = await _answer<List<dynamic>>(path, cursor);
    return PageOf(items.cast<Map<String, dynamic>>(), cursors[(path, cursor)]);
  }

  @override
  Future<void> upload(String url, Uint8List bytes) => _answer(url, bytes);

  @override
  Future<void> uploadStream(
    String url,
    Stream<List<int>> data,
    int length, {
    void Function(double progress)? onProgress,
  }) async {
    final bytes = <int>[];
    await for (final chunk in data) {
      bytes.addAll(chunk);
    }
    onProgress?.call(1);
    await _answer<void>(url, Uint8List.fromList(bytes));
  }
}

MemoryStorage signedInStorage([Map<String, dynamic>? me]) => MemoryStorage({
  'welcomed': '1',
  'access_token': 'a',
  'refresh_token': 'r',
  'me': jsonEncode(me ?? FakeServer.doneUser),
});

Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  FakeServer? server,
  MemoryStorage? storage,
  PushSource push = const NoPush(),
}) async {
  final fake = server ?? FakeServer();
  AppPicture.load = (_) => MemoryImage(onePixel);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(), // a second call is a fresh start of the app
      overrides: [
        appStorageProvider.overrideWithValue(storage ?? MemoryStorage()),
        socketServiceProvider.overrideWithValue(fake.socket),
        dioClientProvider.overrideWithValue(fake),
        pushSourceProvider.overrideWithValue(push),
      ],
      child: const BarkSocialApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(BarkSocialApp)));
}

// find.byTooltip only knows the tooltip of the old Material library.
Finder findTab(String label) =>
    find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == label);

/// The input under a visible label.
Finder findField(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label),
  matching: find.byType(TextField),
);

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
