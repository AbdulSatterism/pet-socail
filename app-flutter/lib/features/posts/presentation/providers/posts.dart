import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/paged.dart';
import '../../../core/services/dio_client.dart';
import '../../../social/presentation/providers/social.dart';
import '../../data/models.dart';

part 'posts.g.dart';

/// Every loaded post by id. Lists hold ids only, so a paw given in one place shows in all.
@Riverpod(keepAlive: true)
class PostStore extends _$PostStore {
  /// The last state the user asked for, per switch that is being sent.
  final _wanted = <String, bool>{};

  @override
  Map<String, Post> build() {
    // Paws and saves belong to the acting profile.
    ref.watch(activeProfileIdProvider);
    _wanted.clear();
    return const {};
  }

  DioClient get _client => ref.read(dioClientProvider);

  void put(Iterable<Post> posts) =>
      state = {...state, for (final post in posts) post.id: post};

  void update(String id, Post Function(Post post) change) {
    if (state[id] case final post?) put([change(post)]);
  }

  Future<void> load(String id) async =>
      put([Post.fromJson(await _client.get<Json>('/posts/$id'))]);

  /// Counts that the user watched a reel. The server counts it once per viewer.
  Future<void> recordReelView(String id) async {
    try {
      put([Post.fromJson(await _client.post<Json>('/reels/$id/view'))]);
    } on Exception {
      // A missed view count is not worth bothering the user about.
    }
  }

  /// Processes a reel's failed video again and follows it until it is ready or fails.
  Future<void> retryReelMedia(String postId, String mediaId) async {
    await _client.post<Json>('/media/$mediaId/retry');
    for (var i = 0; i < 90; i++) {
      final media = await _client.get<Json>('/media/$mediaId');
      if (media['status'] != 'PROCESSING') break;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    await load(postId);
  }

  Future<void> setPaw(String id, bool on) =>
      _switch(id, 'paw', on, (post, on) => post.withPaw(on), (post) => post.pawed);

  Future<void> setSaved(String id, bool on) => _switch(
    id,
    'save',
    on,
    (post, on) => post.copyWith(saved: on),
    (post) => post.saved,
  );

  /// Shows [on] at once. While a request runs, more taps only change what is wanted;
  /// the last one wins. A failure goes back to what the server has.
  Future<void> _switch(
    String id,
    String name,
    bool on,
    Post Function(Post, bool) show,
    bool Function(Post) current,
  ) async {
    final post = state[id];
    if (post == null) return;
    final key = '$name/$id';
    final running = _wanted.containsKey(key);
    _wanted[key] = on;
    put([show(post, on)]);
    if (running) return;

    var confirmed = current(post);
    try {
      while (true) {
        final target = _wanted[key];
        if (target == null || target == confirmed) break;
        final path = '/posts/$id/$name';
        final json = target ? await _client.put<Json>(path) : await _client.delete<Json>(path);
        confirmed = target;
        if (_wanted[key] == target) put([Post.fromJson(json)]);
      }
    } on Exception {
      update(id, (post) => show(post, confirmed));
      rethrow;
    } finally {
      _wanted.remove(key);
    }
  }

  Future<void> edit(String id, Json changes) async =>
      put([Post.fromJson(await _client.patch<Json>('/posts/$id', body: changes))]);

  /// The id stays in the lists, which skip posts that are not here.
  Future<void> delete(String id) async {
    await _client.delete<void>('/posts/$id');
    state = {...state}..remove(id);
    if (ref.read(activeProfileIdProvider) case final own?) {
      ref.invalidate(profileDetailProvider(own));
    }
  }
}

@riverpod
Post? post(Ref ref, String id) => ref.watch(postStoreProvider)[id];

/// Ids of the posts of any list of the API, such as `/feed`.
@riverpod
class PostList extends _$PostList with PagedLoader<String> {
  @override
  Future<PagedItems<String>> build(String path) {
    ref.watch(activeProfileIdProvider);
    return loadPage();
  }

  @override
  Future<PageOf<String>> fetch(String? cursor) async {
    final store = ref.read(postStoreProvider.notifier);
    final page = await ref.read(dioClientProvider).getPage(path, cursor: cursor);
    final posts = [...page.items.map(Post.fromJson)];
    store.put(posts);
    return PageOf([for (final post in posts) post.id], page.nextCursor);
  }

  @override
  String idOf(String item) => item;

  void addFirst(String id) => change((ids) => [id, ...ids.where((known) => known != id)]);
}
