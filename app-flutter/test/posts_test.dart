import 'dart:typed_data';

import 'package:barksocial/features/core/presentation/widgets/app_button.dart';
import 'package:barksocial/features/core/router/go_route.dart';
import 'package:barksocial/features/core/router/routes.dart';
import 'package:barksocial/features/core/services/api_exception.dart';
import 'package:barksocial/features/posts/presentation/pages/composer_page.dart';
import 'package:barksocial/features/posts/presentation/providers/posts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _long =
    'Morning zoomies at Dhanmondi Lake! Met two new golden retriever friends today and ran '
    'around until the sun was high over the water. #DhakaPets #মিনি';

Map<String, dynamic> _picture(int n) => {
  'id': 'm$n',
  'url': '/files/$n.webp',
  'thumbUrl': '/files/$n-s.webp',
  'width': 1080,
  'height': 1080,
};
Map<String, dynamic> _post(
  String id, {
  bool mine = false,
  String? caption = 'Hello',
  int pictures = 1,
  int paws = 3,
  int comments = 0,
  bool pawed = false,
  bool saved = false,
  bool locked = false,
}) => {
  'id': id,
  'author': mine
      ? FakeServer.profileJson('p1', 'Milo', isOwn: true)
      : FakeServer.profileJson('q1', 'Quill'),
  'caption': caption,
  'visibility': 'PUBLIC',
  'commentsLocked': locked,
  'pictures': [for (var i = 0; i < pictures; i++) _picture(i)],
  'reactionCount': paws,
  'commentCount': comments,
  'pawed': pawed,
  'saved': saved,
  'publishedAt': DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String(),
  'edited': false,
  'shareUrl': null,
};
Map<String, dynamic> _comment(
  String id,
  String body, {
  String? parent,
  int replies = 0,
  bool mine = false,
}) => {
  'id': id,
  'parentId': parent,
  'author': mine
      ? FakeServer.profileJson('p1', 'Milo', isOwn: true)
      : FakeServer.profileJson('q1', 'Quill'),
  'body': body,
  'reactionCount': 0,
  'replyCount': replies,
  'pawed': false,
  'canDelete': mine,
  'createdAt': DateTime.now().toIso8601String(),
};

class _Picker extends ImagePicker {
  _Picker(this.count);

  final int count;

  @override
  Future<List<XFile>> pickMultiImage({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    int? limit,
    bool requestFullMetadata = true,
  }) async => [
    for (var i = 0; i < count; i++)
      XFile.fromData(Uint8List.fromList([...onePixel, i]), path: 'photo$i.png'),
  ];

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async => XFile.fromData(onePixel, path: 'photo.png');
}

Future<void> _tip(WidgetTester tester, String label) async {
  final finder = findTab(label).first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _start(WidgetTester tester, FakeServer server, [String? route]) async {
  final container = await pumpApp(tester, server: server, storage: signedInStorage());
  if (route != null) container.read(routerProvider).push<void>(route).ignore();
  await tester.pumpAndSettle();
}

/// Uploads that work, except that the connection is gone for the first [failures] calls.
void _acceptUploads(FakeServer server, {int failures = 0}) {
  var left = failures;
  var next = 0;
  server
    ..on('/media/presign', (_) {
      if (left-- > 0) throw const ApiException(ApiException.network);
      return {'id': 'up${next++}', 'uploadUrl': '/put'};
    })
    ..on('/put', (_) => null);
  for (var i = 0; i < 12; i++) {
    server.on('/media/up$i/complete', (_) => {'status': 'READY'});
  }
}

void main() {
  testWidgets('paw and save show at once and follow the last tap', (tester) async {
    var pawed = false;
    final server = FakeServer()
      ..on('/feed', (_) => [_post('a')])
      ..on('PUT /posts/a/save', (_) => _post('a', saved: true));
    for (final (method, on) in [('PUT', true), ('DELETE', false)]) {
      server.on('$method /posts/a/paw', (_) {
        pawed = on;
        return _post('a', pawed: on, paws: on ? 4 : 3);
      });
    }
    await _start(tester, server);
    await tester.ensureVisible(findTab('Give a paw'));
    await tester.pumpAndSettle();
    await tester.tap(findTab('Give a paw'));
    await tester.pump();
    expect(find.text('4'), findsOneWidget); // before any answer
    await tester.tap(findTab('Take the paw back'));
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    await tester.tap(findTab('Give a paw'));
    await tester.pumpAndSettle();
    expect(find.text('4'), findsOneWidget);
    expect(pawed, isTrue);
    await _tip(tester, 'Save post');
    expect(findTab('Remove from saved'), findsOneWidget);
  });

  testWidgets('a paw that fails is taken back', (tester) async {
    final server = FakeServer()
      ..on('/feed', (_) => [_post('a')])
      ..on('/posts/a/paw', (_) => throw const ApiException(ApiException.network));
    await _start(tester, server);
    await _tip(tester, 'Give a paw');
    expect(find.text('3'), findsOneWidget);
    expect(find.textContaining('Cannot reach the server'), findsOneWidget);
  });

  testWidgets('a long text opens and closes; a hashtag opens its page', (tester) async {
    final server = FakeServer()
      ..on('/feed', (_) => [_post('a', caption: _long)])
      ..on('/hashtags/dhakapets/posts', (_) => <Object>[]);
    await _start(tester, server);
    await tapText(tester, 'more');
    expect(find.text('less'), findsOneWidget);
    await tester.tapOnText(find.textRange.ofSubstring('#DhakaPets'));
    await tester.pumpAndSettle();
    expect(find.text('#dhakapets'), findsOneWidget);
  });

  testWidgets('comments and replies show at once; a refused one gives the text back', (
    tester,
  ) async {
    var refuse = false;
    final server = FakeServer()
      ..on('/feed', (_) => [_post('a', comments: 2)])
      ..on('/posts/a/comments', (_) => [_comment('c1', 'So cute', replies: 1)])
      ..on('/comments/c1/replies', (_) => [_comment('r1', 'Indeed', parent: 'c1')])
      ..on('POST /posts/a/comments', (body) {
        if (refuse) throw const ApiException(ApiException.network);
        final sent = body! as Map;
        return _comment(
          sent['id'] as String,
          sent['body'] as String,
          parent: sent['parentId'] == null ? null : 'c1',
          mine: true,
        );
      });
    await _start(tester, server);
    await _tip(tester, 'Comments');
    await tapText(tester, 'View 1 reply');
    expect(find.text('Indeed'), findsOneWidget);

    await tapText(tester, 'Reply');
    expect(find.text('Replying to Quill'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(find.byType(TextField), 'Thank you');
    await tester.pump();
    await tester.tap(findTab('Send'));
    await tester.pump();
    expect(find.text('Thank you'), findsOneWidget);
    await tester.pumpAndSettle();
    expect((server.sent.last.$2! as Map)['parentId'], 'r1');

    refuse = true;
    await tester.enterText(find.byType(TextField), 'Lost words');
    await tester.pump();
    await tester.tap(findTab('Send'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Lost words'), findsOneWidget);
    expect(find.text('Lost words'), findsOneWidget);
    Navigator.of(tester.element(find.byType(TextField))).pop();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('3 comments'), findsOneWidget);
  });

  testWidgets('closed comments have no input', (tester) async {
    final server = FakeServer()
      ..on('/feed', (_) => [_post('a', locked: true)])
      ..on('/posts/a/comments', (_) => <Object>[]);
    await _start(tester, server);
    await _tip(tester, 'Comments');
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('ten photos survive a lost connection and appear on Home', (tester) async {
    postPicker = _Picker(12);
    final server = FakeServer();
    _acceptUploads(server, failures: 3);
    var refusals = 1;
    server.on('/posts', (body) {
      if (refusals-- > 0) throw const ApiException(ApiException.network);
      return _post((body! as Map)['id'] as String, mine: true, caption: 'Ten', pictures: 10);
    });
    await _start(tester, server);
    await tapText(tester, 'Share a bark or meow...');
    await tester.enterText(find.byType(TextField), 'Ten');
    await _tip(tester, 'Add photos');
    expect(find.text('10 of 10 photos'), findsOneWidget);
    await tester.tap(find.text('Publish'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('No connection. Trying again…'), findsOneWidget);

    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(find.text('Publishing your post'), findsNothing);
    expect(find.text('1/10'), findsOneWidget);
    final sent = [...server.sent.where((r) => r.$1 == 'POST /posts').map((r) => r.$2! as Map)];
    expect(sent, hasLength(2));
    expect(sent.first['id'], sent.last['id']); // the retry is the same post
    expect(sent.last['mediaIds'], [for (var i = 0; i < 10; i++) 'up$i']);
  });

  testWidgets('a post that cannot go out waits for the user', (tester) async {
    postPicker = _Picker(1);
    final server = FakeServer();
    _acceptUploads(server);
    var refuse = true;
    server.on('/posts', (body) {
      if (refuse) throw const ApiException(ApiException.rateLimited, status: 429);
      return _post((body! as Map)['id'] as String, mine: true);
    });
    await _start(tester, server);
    await tapText(tester, 'Share a bark or meow...');
    await _tip(tester, 'Add photos');
    await tapText(tester, 'Publish');
    expect(find.textContaining('This was not published'), findsOneWidget);
    refuse = false;
    await tapText(tester, 'Try again');
    expect(find.textContaining('This was not published'), findsNothing);
    expect(server.sent.where((r) => r.$1 == 'POST /media/presign'), hasLength(1));
  });

  testWidgets('the composer asks before text is lost', (tester) async {
    await _start(tester, FakeServer(), Routes.newPost);
    expect(tester.widget<AppButton>(find.widgetWithText(AppButton, 'Publish')).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'Something');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapText(tester, 'Keep editing');
    expect(find.text('Something'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapText(tester, 'Discard');
    expect(find.text('Create post'), findsNothing);
  });

  testWidgets('an own post can be edited and deleted', (tester) async {
    final server = FakeServer()
      ..on('/feed', (_) => [_post('a', mine: true)])
      ..on('PATCH /posts/a', (body) => _post('a', mine: true, caption: (body! as Map)['caption'] as String))
      ..on('DELETE /posts/a', (_) => null);
    await _start(tester, server);
    await _tip(tester, 'More actions');
    await tapText(tester, 'Edit');
    await tester.enterText(find.byType(TextField), 'Changed');
    await tester.pump();
    await tapText(tester, 'Save');
    expect(find.textRange.ofSubstring('Changed'), findsOne);
    await _tip(tester, 'More actions');
    await tapText(tester, 'Delete');
    await tapText(tester, 'Delete post');
    expect(find.textRange.ofSubstring('Changed'), findsNothing);
    expect(find.text('The post is deleted.'), findsOneWidget);
  });

  testWidgets('a story plays, is marked as seen, and moves to the next author', (tester) async {
    Map<String, dynamic> story(String id, {int? views}) => {
      'id': id,
      'picture': _picture(1),
      'caption': 'Text $id',
      'createdAt': DateTime.now().toIso8601String(),
      'expiresAt': DateTime.now().add(const Duration(hours: 3)).toIso8601String(),
      'seen': false,
      'pawed': false,
      'viewCount': views,
    };
    final server = FakeServer()
      ..on(
        '/stories',
        (_) => [
          {
            'author': FakeServer.profileJson('q1', 'Quill'),
            'stories': [story('s1'), story('s2')],
          },
          {
            'author': FakeServer.profileJson('q2', 'Rex'),
            'stories': [story('s3')],
          },
        ],
      )
      ..on('/stories/s1/paw', (_) => {...story('s1'), 'pawed': true});
    for (final id in ['s1', 's2', 's3']) {
      server.on('/stories/$id/view', (_) => null);
    }
    await _start(tester, server);
    // The clock runs, so settling would play everything.
    Future<void> frames() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.tap(find.bySemanticsLabel('Story of Quill'));
    await frames();
    expect(find.text('Text s1'), findsOneWidget);
    await tester.tap(findTab('Give a paw').last);
    await frames();
    expect(findTab('Take the paw back'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Next story'));
    await frames();
    expect(find.text('Text s2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await frames();
    expect(find.text('Text s3'), findsOneWidget);
    await tester.tap(findTab('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Text s3'), findsNothing);
    final seen = server.sent.map((r) => r.$1).where((path) => path.endsWith('/view'));
    expect(seen, ['POST /stories/s1/view', 'POST /stories/s2/view', 'POST /stories/s3/view']);
  });

  testWidgets('a tap on the own story plays it, and only the plus adds one', (tester) async {
    final server = FakeServer()
      ..on(
        '/stories',
        (_) => [
          {
            'author': FakeServer.profileJson('p1', 'Milo', isOwn: true),
            'stories': [
              {
                'id': 's1',
                'picture': _picture(1),
                'caption': 'Mine',
                'createdAt': DateTime.now().toIso8601String(),
                'expiresAt': DateTime.now().add(const Duration(hours: 3)).toIso8601String(),
                'seen': false,
                'pawed': false,
                'viewCount': 2,
              },
            ],
          },
        ],
      );
    await _start(tester, server);
    await tester.tap(find.bySemanticsLabel('Your story'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Seen by 2'), findsOneWidget);
    await tester.tap(findTab('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add to your story'));
    await tester.pumpAndSettle();
    expect(find.text('New story'), findsOneWidget);
  });

  testWidgets('a shared link opens the post after the start', (tester) async {
    final server = FakeServer()
      ..on('/posts/z', (_) => _post('z', caption: 'From a link'))
      ..on('/posts/z/comments', (_) => <Object>[]);
    tester.platformDispatcher.defaultRouteNameTestValue = 'barksocial://app/post/z';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpApp(tester, server: server, storage: signedInStorage());
    expect(find.textRange.ofSubstring('From a link'), findsOne);
  });

  testWidgets('a post that is gone says so', (tester) async {
    final server = FakeServer()
      ..on('/posts/z', (_) => throw const ApiException('NOT_FOUND', status: 404));
    await _start(tester, server, Routes.post('z'));
    expect(find.text('This post is not available.'), findsOneWidget);
  });

  testWidgets('the grid of a profile leaves out a deleted post', (tester) async {
    final server = FakeServer()
      ..on('/feed', (_) => [_post('a', mine: true)])
      ..on('/profiles/p1/posts', (_) => [_post('a', mine: true), _post('b', mine: true)])
      ..on('DELETE /posts/a', (_) => null);
    final container = await pumpApp(tester, server: server, storage: signedInStorage());
    await tester.tap(findTab('Profile'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Milo. Hello'), findsNWidgets(2));
    container.read(postStoreProvider.notifier).delete('a').ignore();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Milo. Hello'), findsOneWidget);
  });

  testWidgets('feed, composer and comments fit a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final server = FakeServer()
      ..on('/feed', (_) => [_post('a', caption: _long, paws: 12345, comments: 678)])
      ..on('/posts/a/comments', (_) => [_comment('c1', _long, replies: 2)]);
    await _start(tester, server);
    expect(tester.takeException(), isNull);
    await _tip(tester, 'Comments');
    expect(tester.takeException(), isNull);
    await _start(tester, server, Routes.newPost);
    expect(tester.takeException(), isNull);
  });
}
