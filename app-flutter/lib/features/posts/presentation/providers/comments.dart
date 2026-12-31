import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/ids.dart';
import '../../../core/data/paged.dart';
import '../../../core/services/dio_client.dart';
import '../../../social/data/models.dart';
import '../../data/models.dart';
import 'posts.dart';

part 'comments.g.dart';

String commentsPath(String postId) => '/posts/$postId/comments';
String repliesPath(String commentId) => '/comments/$commentId/replies';

/// Comments of a post (newest first) or replies to a comment (oldest first).
@riverpod
class CommentList extends _$CommentList with PagedLoader<Comment> {
  @override
  Future<PagedItems<Comment>> build(String path) {
    ref.watch(activeProfileIdProvider);
    return loadPage();
  }

  DioClient get _client => ref.read(dioClientProvider);

  @override
  Future<PageOf<Comment>> fetch(String? cursor) async {
    final page = await _client.getPage(path, cursor: cursor);
    return PageOf([...page.items.map(Comment.fromJson)], page.nextCursor);
  }

  @override
  String idOf(Comment item) => item.id;

  void replace(Comment comment) => change(
    (items) => [for (final item in items) item.id == comment.id ? comment : item],
  );

  void updateItem(String id, Comment Function(Comment) edit) =>
      change((items) => [for (final item in items) item.id == id ? edit(item) : item]);

  Future<void> setPaw(Comment comment, bool on) async {
    updateItem(comment.id, (item) => item.withPaw(on));
    final path = '/comments/${comment.id}/paw';
    try {
      final json = on ? await _client.put<Json>(path) : await _client.delete<Json>(path);
      if (ref.mounted) replace(Comment.fromJson(json));
    } on Exception {
      if (ref.mounted) updateItem(comment.id, (item) => item.withPaw(!on));
      rethrow;
    }
  }
}

/// Writes and deletes. Both show at once and are undone when the server refuses.
@riverpod
class CommentWriter extends _$CommentWriter {
  @override
  void build(String postId) {
    // The numbers under the post and the lists must survive until the answer comes.
    ref.watch(commentListProvider(commentsPath(postId)).notifier);
  }

  DioClient get _client => ref.read(dioClientProvider);
  CommentList get _comments => ref.read(commentListProvider(commentsPath(postId)).notifier);
  CommentList _replies(String id) => ref.read(commentListProvider(repliesPath(id)).notifier);

  void _count(int by, String? parentId) {
    ref
        .read(postStoreProvider.notifier)
        .update(postId, (post) => post.copyWith(commentCount: post.commentCount + by));
    if (parentId != null) {
      _comments.updateItem(parentId, (c) => c.copyWith(replyCount: c.replyCount + by));
    }
  }

  /// [answered] may be a reply itself; the new one goes under the same comment.
  Future<void> send(String body, {Comment? answered}) async {
    final me = ref.read(meProvider)?.active;
    if (me == null) return;
    final parentId = answered == null ? null : answered.parentId ?? answered.id;
    final comment = Comment(
      id: newId(),
      parentId: parentId,
      author: ProfileSummary(
        id: me.id,
        isPage: me.isPage,
        handle: me.handle,
        name: me.name,
        avatarUrl: me.avatarUrl,
        relation: Relation.own,
      ),
      body: body,
      createdAt: DateTime.now(),
      canDelete: true,
      sending: true,
    );
    final link = ref.keepAlive();
    final list = parentId == null ? _comments : _replies(parentId);
    parentId == null
        ? list.change((items) => [comment, ...items])
        : list.change((items) => [...items, comment]);
    _count(1, parentId);
    try {
      final json = await _client.post<Json>(
        '/posts/$postId/comments',
        body: {'id': comment.id, 'body': body, 'parentId': ?answered?.id},
      );
      if (list.isOpen) list.replace(Comment.fromJson(json));
    } on Exception {
      if (list.isOpen) list.remove(comment.id);
      _count(-1, parentId);
      rethrow;
    } finally {
      link.close();
    }
  }

  Future<void> delete(Comment comment) async {
    final link = ref.keepAlive();
    try {
      await _client.delete<void>('/comments/${comment.id}');
      final parentId = comment.parentId;
      final list = parentId == null ? _comments : _replies(parentId);
      list.remove(comment.id);
      _count(-1 - comment.replyCount, null);
      if (parentId != null) {
        _comments.updateItem(parentId, (c) => c.copyWith(replyCount: c.replyCount - 1));
      }
    } finally {
      link.close();
    }
  }
}
