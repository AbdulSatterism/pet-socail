import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/data/auth_api.dart';
import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/ids.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/dio_client.dart';
import '../../../social/presentation/providers/social.dart';
import '../../../stories/presentation/providers/stories.dart';
import '../../data/models.dart';
import 'posts.dart';

part 'publisher.g.dart';

enum PublishState { sending, waiting, failed }

/// A post or story on its way to the server. The user can go on using the app.
class Publication {
  const Publication({
    required this.id,
    required this.isStory,
    required this.authorId,
    required this.pictures,
    this.caption = '',
    this.audience = Audience.everyone,
    this.uploaded = const [],
    this.state = PublishState.sending,
    this.error,
  });

  final String id;
  final bool isStory;

  /// The profile that started it, also when another one acts meanwhile.
  final String authorId;
  final List<XFile> pictures;
  final String caption;
  final Audience audience;

  /// Ids of the pictures that are done, in order. A retry continues after them.
  final List<String> uploaded;
  final PublishState state;
  final Object? error;

  Publication copyWith({List<String>? uploaded, PublishState? state, Object? error}) =>
      Publication(
        id: id,
        isStory: isStory,
        authorId: authorId,
        pictures: pictures,
        caption: caption,
        audience: audience,
        uploaded: uploaded ?? this.uploaded,
        state: state ?? this.state,
        error: error,
      );
}

/// Uploads pictures one by one and then publishes. A lost connection is tried again for
/// about two minutes, and once more when the app comes back to the front.
@Riverpod(keepAlive: true)
class Publisher extends _$Publisher {
  static const pauses = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 8),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];

  @override
  List<Publication> build() {
    // A logout ends all uploads.
    ref.watch(sessionProvider.select((s) => s.value is SignedIn));
    return const [];
  }

  Publication? _find(String id) => state.where((p) => p.id == id).firstOrNull;

  void _replace(Publication publication) => state = [
    for (final p in state) p.id == publication.id ? publication : p,
  ];

  void start({
    required List<XFile> pictures,
    required bool isStory,
    String caption = '',
    Audience audience = Audience.everyone,
  }) {
    final authorId = ref.read(activeProfileIdProvider);
    if (authorId == null) return;
    final publication = Publication(
      id: newId(),
      isStory: isStory,
      authorId: authorId,
      pictures: pictures,
      caption: caption,
      audience: audience,
    );
    state = [...state, publication];
    unawaited(_run(publication.id));
  }

  void discard(String id) => state = [...state.where((p) => p.id != id)];

  void retry(String id) {
    final publication = _find(id);
    if (publication?.state != PublishState.failed) return;
    _replace(publication!.copyWith(state: PublishState.sending));
    unawaited(_run(id));
  }

  /// After the app was in the background, where the network often stops.
  void retryLost() {
    for (final p in state) {
      if (p.error case ApiException(code: ApiException.network)) retry(p.id);
    }
  }

  /// Null when the user discarded it meanwhile.
  Future<T?> _patiently<T>(String id, Future<T> Function() action) async {
    for (var i = 0; ; i++) {
      if (_find(id) == null) return null;
      try {
        final result = await action();
        final now = _find(id);
        if (now?.state == PublishState.waiting) {
          _replace(now!.copyWith(state: PublishState.sending));
        }
        return result;
      } on ApiException catch (error) {
        final passing = error.code == ApiException.network || (error.status ?? 0) >= 500;
        if (!passing || i == pauses.length) rethrow;
        if (_find(id) case final now?) _replace(now.copyWith(state: PublishState.waiting));
        await Future<void>.delayed(pauses[i]);
      }
    }
  }

  Future<void> _run(String id) async {
    try {
      final api = ref.read(authApiProvider);
      while (true) {
        final p = _find(id);
        if (p == null || p.uploaded.length == p.pictures.length) break;
        final Uint8List bytes = await p.pictures[p.uploaded.length].readAsBytes();
        final mediaId = await _patiently(id, () => api.uploadImage(bytes));
        final now = _find(id);
        if (mediaId == null || now == null) return;
        _replace(now.copyWith(uploaded: [...now.uploaded, mediaId]));
      }
      final ready = _find(id);
      if (ready == null) return;
      // The same id every time, so a lost answer cannot publish twice.
      final json = await _patiently(
        id,
        () => ref
            .read(dioClientProvider)
            .post<Json>(
              ready.isStory ? '/stories' : '/posts',
              actingAs: ready.authorId,
              body: {
                'id': id,
                if (ready.caption.isNotEmpty) 'caption': ready.caption,
                if (ready.isStory)
                  'mediaId': ready.uploaded.single
                else ...{'visibility': ready.audience.code, 'mediaIds': ready.uploaded},
              },
            ),
      );
      discard(id);
      if (json != null) _published(ready, json);
    } on Exception catch (error) {
      if (_find(id) case final now?) {
        _replace(now.copyWith(state: PublishState.failed, error: error));
      }
    }
  }

  void _published(Publication publication, Json json) {
    if (publication.isStory) return ref.invalidate(storyRowProvider);
    if (publication.authorId != ref.read(activeProfileIdProvider)) return;
    final post = Post.fromJson(json);
    ref.read(postStoreProvider.notifier).put([post]);
    for (final path in ['/feed', '/profiles/${publication.authorId}/posts']) {
      // Does nothing for a list that is not open.
      ref.read(postListProvider(path).notifier).addFirst(post.id);
    }
    ref.invalidate(profileDetailProvider(publication.authorId));
  }
}
