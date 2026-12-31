import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/ids.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/dio_client.dart';
import '../../../posts/data/models.dart';
import '../../../posts/presentation/providers/posts.dart';
import '../../../social/presentation/providers/social.dart';

part 'reels.g.dart';

/// One sound control for every reel: a tap on any reel mutes them all.
@Riverpod(keepAlive: true)
class ReelMuted extends _$ReelMuted {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

enum ReelState { uploading, processing, waiting, failed, done }

/// A reel on its way to the server. The user can keep using the app while it uploads.
class ReelUpload {
  const ReelUpload({
    required this.id,
    required this.authorId,
    required this.file,
    required this.caption,
    required this.audience,
    required this.coverMs,
    this.progress = 0,
    this.state = ReelState.uploading,
    this.error,
  });

  final String id;
  final String authorId;
  final XFile file;
  final String caption;
  final Audience audience;
  final int coverMs;
  final double progress;
  final ReelState state;
  final Object? error;

  ReelUpload copyWith({double? progress, ReelState? state, Object? error}) => ReelUpload(
    id: id,
    authorId: authorId,
    file: file,
    caption: caption,
    audience: audience,
    coverMs: coverMs,
    progress: progress ?? this.progress,
    state: state ?? this.state,
    error: error,
  );
}

/// Uploads a reel video with progress, then publishes it. A lost connection is tried again.
@Riverpod(keepAlive: true)
class ReelUploader extends _$ReelUploader {
  static const _pauses = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 8),
    Duration(seconds: 15),
    Duration(seconds: 30),
  ];

  @override
  List<ReelUpload> build() {
    // A logout ends every upload.
    ref.watch(sessionProvider.select((s) => s.value is SignedIn));
    return const [];
  }

  ReelUpload? _find(String id) => state.where((u) => u.id == id).firstOrNull;

  void _replace(ReelUpload upload) =>
      state = [for (final u in state) u.id == upload.id ? upload : u];

  /// Starts a new reel. Returns its post id so the page can follow it.
  String start({
    required XFile file,
    required String caption,
    required Audience audience,
    required int coverMs,
  }) {
    final authorId = ref.read(activeProfileIdProvider);
    final id = newId();
    if (authorId == null) return id;
    final upload = ReelUpload(
      id: id,
      authorId: authorId,
      file: file,
      caption: caption,
      audience: audience,
      coverMs: coverMs,
    );
    state = [...state, upload];
    unawaited(_run(id));
    return id;
  }

  void discard(String id) => state = [...state.where((u) => u.id != id)];

  void retry(String id) {
    final upload = _find(id);
    if (upload?.state != ReelState.failed) return;
    _replace(upload!.copyWith(state: ReelState.uploading, progress: 0));
    unawaited(_run(id));
  }

  /// After the app was in the background, where the network often stops.
  void retryLost() {
    for (final u in state) {
      if (u.error case ApiException(code: ApiException.network)) retry(u.id);
    }
  }

  Future<T?> _patiently<T>(String id, Future<T> Function() action) async {
    for (var i = 0; ; i++) {
      if (_find(id) == null) return null;
      try {
        final result = await action();
        if (_find(id) case final now? when now.state == ReelState.waiting) {
          _replace(now.copyWith(state: ReelState.uploading));
        }
        return result;
      } on ApiException catch (error) {
        final passing = error.code == ApiException.network || (error.status ?? 0) >= 500;
        if (!passing || i == _pauses.length) rethrow;
        if (_find(id) case final now?) _replace(now.copyWith(state: ReelState.waiting));
        await Future<void>.delayed(_pauses[i]);
      }
    }
  }

  Future<void> _run(String id) async {
    final client = ref.read(dioClientProvider);
    try {
      final upload = _find(id);
      if (upload == null) return;
      final length = await upload.file.length();

      // 1. Reserve the upload. 2. Stream the bytes with progress. 3. Start processing.
      final mediaId = await _patiently(id, () async {
        final target = await client.post<Json>(
          '/media/presign',
          actingAs: upload.authorId,
          body: {'type': 'VIDEO', 'sizeBytes': length},
        );
        await client.uploadStream(
          target['uploadUrl'] as String,
          File(upload.file.path).openRead(),
          length,
          onProgress: (p) {
            if (_find(id) case final now?) _replace(now.copyWith(progress: p));
          },
        );
        await client.post<Json>(
          '/media/${target['id']}/complete',
          actingAs: upload.authorId,
          body: {'coverMs': upload.coverMs},
        );
        return target['id'] as String;
      });
      if (mediaId == null) return;
      if (_find(id) case final now?) _replace(now.copyWith(state: ReelState.processing));

      // 4. Publish. The same id every time, so a lost answer cannot publish twice.
      final json = await _patiently(
        id,
        () => client.post<Json>(
          '/reels',
          actingAs: upload.authorId,
          body: {
            'id': id,
            if (upload.caption.isNotEmpty) 'caption': upload.caption,
            'visibility': upload.audience.code,
            'videoId': mediaId,
          },
        ),
      );
      if (json == null) return;
      discard(id);
      _published(upload, json, mediaId);
    } on Exception catch (error) {
      if (_find(id) case final now?) {
        _replace(now.copyWith(state: ReelState.failed, error: error));
      }
    }
  }

  void _published(ReelUpload upload, Json json, String mediaId) {
    if (upload.authorId != ref.read(activeProfileIdProvider)) return;
    final post = Post.fromJson(json);
    final store = ref.read(postStoreProvider.notifier);
    store.put([post]);
    ref.read(postListProvider('/profiles/${upload.authorId}/reels').notifier).addFirst(post.id);
    // Follow the video and refresh when it is ready, so it appears in the reels feed.
    unawaited(_whenReady(post.id, mediaId, upload.authorId));
  }

  Future<void> _whenReady(String postId, String mediaId, String authorId) async {
    final client = ref.read(dioClientProvider);
    for (var i = 0; i < 90; i++) {
      final media = await client.get<Json>('/media/$mediaId').catchError((_) => <String, dynamic>{});
      if (media['status'] != 'PROCESSING') break;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    await ref.read(postStoreProvider.notifier).load(postId).catchError((_) {});
    ref.read(postListProvider('/reels').notifier).addFirst(postId);
    ref.invalidate(profileDetailProvider(authorId));
  }
}
