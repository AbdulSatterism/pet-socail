import 'package:barksocial/features/posts/presentation/providers/posts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import 'support.dart';

/// A reel post as the API sends it. [status] is the video media state.
Map<String, dynamic> _reel(
  String id, {
  bool mine = true,
  String status = 'READY',
  String caption = 'Zoomies',
  int views = 0,
}) => {
  'id': id,
  'kind': 'REEL',
  'author': mine
      ? FakeServer.profileJson('p1', 'Milo', isOwn: true)
      : FakeServer.profileJson('q1', 'Quill'),
  'caption': caption,
  'visibility': 'PUBLIC',
  'commentsLocked': false,
  'pictures': <Object>[],
  'video': {
    'mediaId': 'v$id',
    'status': status,
    'url': status == 'READY' ? '/vid/$id/720.mp4' : null,
    'poster': status == 'FAILED' ? null : '/vid/$id/cover.webp',
    'width': 720,
    'height': 1280,
    'durationMs': 12000,
  },
  'reactionCount': 2,
  'commentCount': 1,
  'viewCount': views,
  'pawed': false,
  'saved': false,
  'publishedAt': status == 'READY'
      ? DateTime.now().subtract(const Duration(minutes: 3)).toIso8601String()
      : null,
  'edited': false,
  'shareUrl': null,
};

void main() {
  testWidgets('the profile reels tab lists reels and marks the ready one', (tester) async {
    final server = FakeServer()
      ..on('/profiles/p1/posts', (_) => <Object>[])
      ..on(
        '/profiles/p1/reels',
        (_) => [_reel('r1'), _reel('r2', status: 'PROCESSING')],
      );
    await pumpApp(tester, server: server, storage: signedInStorage());
    await tester.tap(findTab('Profile'));
    await tester.pumpAndSettle();

    // Switch to the Reels tab on the profile.
    await tester.tap(find.bySemanticsLabel('Reels'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Milo. Zoomies'), findsNWidgets(2));
    // The one still processing says so; the ready one shows the play mark.
    expect(find.text('Processing'), findsOneWidget);
    expect(find.byIcon(Iconsax.play), findsOneWidget);
  });

  testWidgets('a failed reel offers a retry that re-runs the video', (tester) async {
    var status = 'FAILED';
    final server = FakeServer()
      ..on('/profiles/p1/posts', (_) => <Object>[])
      ..on('/profiles/p1/reels', (_) => [_reel('r1', status: status)])
      ..on('POST /media/vr1/retry', (_) {
        status = 'READY';
        return <String, dynamic>{};
      })
      ..on('/media/vr1', (_) => {'status': status})
      ..on('/posts/r1', (_) => _reel('r1', status: status));
    await pumpApp(tester, server: server, storage: signedInStorage());
    await tester.tap(findTab('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Reels'));
    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Milo. Zoomies'));
    await tester.pumpAndSettle();

    // The video processed again and the failed overlay is gone.
    expect(find.text('Try again'), findsNothing);
    expect(find.byIcon(Iconsax.play), findsOneWidget);
    expect(server.sent.any((r) => r.$1 == 'POST /media/vr1/retry'), isTrue);
  });

  testWidgets('recording a view keeps the newest count from the server', (tester) async {
    final server = FakeServer()..on('POST /reels/r1/view', (_) => _reel('r1', views: 42));
    final container = await pumpApp(tester, server: server, storage: signedInStorage());
    // The fake server answers after a short timer, so pump the clock while it is in flight.
    final done = container.read(postStoreProvider.notifier).recordReelView('r1');
    await tester.pump(const Duration(milliseconds: 20));
    await done;
    expect(container.read(postProvider('r1'))?.viewCount, 42);
  });
}
