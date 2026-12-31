import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/services/app_storage.dart';
import '../../../core/services/dio_client.dart';
import '../../../posts/presentation/providers/comments.dart';
import '../../../posts/presentation/providers/posts.dart';
import '../../../stories/presentation/providers/stories.dart';
import '../../data/models.dart';
import 'paged_list.dart';

part 'social.g.dart';

/// One profile, seen by the acting one. Every action answers with the new state.
@riverpod
class ProfileDetail extends _$ProfileDetail {
  @override
  Future<Profile> build(String id) async {
    ref.watch(activeProfileIdProvider);
    return Profile.fromJson(await _client.get<Json>('/profiles/$id'));
  }

  DioClient get _client => ref.read(dioClientProvider);

  /// Keeps this provider until [action] ends, also when its page closes meanwhile.
  Future<void> _hold(Future<void> Function() action) async {
    final link = ref.keepAlive();
    try {
      await action();
    } finally {
      link.close();
    }
  }

  /// Shows the new state at once and goes back to the old one when it fails.
  Future<void> setFollow({required bool follow}) => _hold(() async {
    final before = await future;
    final next = !follow
        ? FollowState.none
        : before.isPrivate
        ? FollowState.requested
        : FollowState.following;
    state = AsyncData(before.withFollow(next));
    try {
      await _apply(
        follow ? _client.put('/profiles/$id/follow') : _client.delete('/profiles/$id/follow'),
      );
    } on Exception {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    }
  });

  /// Adds a friend, or accepts a request that is waiting.
  Future<void> addFriend() => _applyTies(_client.put('/profiles/$id/friend'));

  /// Unfriends, or takes the request back.
  Future<void> removeFriend() => _applyTies(_client.delete('/profiles/$id/friend'));

  Future<void> answerFriend({required bool accept}) =>
      _applyTies(_client.post('/requests/friends/$id/${accept ? 'accept' : 'decline'}'));

  Future<void> answerFollower({required bool accept}) =>
      _applyTies(_client.post('/requests/followers/$id/${accept ? 'accept' : 'decline'}'));

  Future<void> setMuted({required bool muted}) => _hold(
    () => _apply(
      muted ? _client.put('/profiles/$id/mute') : _client.delete('/profiles/$id/mute'),
    ),
  );

  Future<void> block() => _hold(() async {
    await _client.post<void>('/profiles/$id/block');
    ref
      ..invalidate(profileListProvider)
      ..invalidate(suggestedProvider)
      ..invalidate(recentProfilesProvider)
      ..invalidate(postListProvider)
      ..invalidate(commentListProvider)
      ..invalidate(storyRowProvider)
      ..invalidate(profileDetailProvider);
  });

  Future<void> _apply(Future<Json> request) async {
    final profile = Profile.fromJson(await request);
    if (!ref.mounted) return;
    state = AsyncData(profile);
    // The own numbers have changed too.
    if (ref.read(activeProfileIdProvider) case final own?) {
      ref.invalidate(profileDetailProvider(own));
    }
  }

  Future<void> _applyTies(Future<Json> request) => _hold(() async {
    await _apply(request);
    ref.invalidate(profileListProvider);
  });
}

typedef ReportSender =
    Future<void> Function(ReportTarget target, String id, ReportReason reason, String details);

@Riverpod(keepAlive: true)
ReportSender sendReport(Ref ref) {
  final client = ref.watch(dioClientProvider);
  return (target, id, reason, details) => client.post<void>(
    '/reports',
    body: {
      'target': target.code,
      'targetId': id,
      'reason': reason.code,
      'details': details,
    },
  );
}

@riverpod
Future<List<ProfileSummary>> suggested(Ref ref) async {
  ref.watch(activeProfileIdProvider);
  final data = await ref.read(dioClientProvider).get<List<dynamic>>('/search/suggested');
  return [for (final item in data) ProfileSummary.fromJson(item as Json)];
}

/// Profiles opened from the search page. Only their ids are kept on the phone, so
/// a profile that is blocked or gone does not show up here either.
@riverpod
class RecentProfiles extends _$RecentProfiles {
  static const _limit = 10;

  AppStorage get _storage => ref.read(appStorageProvider);

  Future<List<String>> _ids() async {
    final saved = await _storage.read(Session.recentKey);
    return saved == null ? [] : (jsonDecode(saved) as List).cast<String>();
  }

  @override
  Future<List<ProfileSummary>> build() async {
    ref.watch(activeProfileIdProvider);
    final ids = await _ids();
    if (ids.isEmpty) return const [];
    final data = await ref
        .read(dioClientProvider)
        .get<List<dynamic>>('/profiles', query: {'ids': ids.join(',')});
    return [for (final item in data) ProfileSummary.fromJson(item as Json)];
  }

  Future<void> add(String id) async {
    final ids = [id, ...(await _ids()).where((known) => known != id)].take(_limit).toList();
    await _storage.write(Session.recentKey, jsonEncode(ids));
    if (ref.mounted) ref.invalidateSelf();
  }

  Future<void> clear() async {
    await _storage.write(Session.recentKey, null);
    if (ref.mounted) state = const AsyncData([]);
  }
}

/// All owners this user has blocked. Few people block more than one page of them.
@riverpod
class BlockedOwners extends _$BlockedOwners {
  @override
  Future<List<BlockedOwner>> build() async {
    final client = ref.read(dioClientProvider);
    final all = <BlockedOwner>[];
    String? cursor;
    do {
      final page = await client.getPage('/blocks', cursor: cursor);
      all.addAll(page.items.map(BlockedOwner.fromJson));
      cursor = page.nextCursor;
    } while (cursor != null);
    return all;
  }

  Future<void> unblock(String userId) async {
    await ref.read(dioClientProvider).delete<void>('/blocks/$userId');
    if (!ref.mounted) return;
    ref
      ..invalidate(profileListProvider)
      ..invalidate(suggestedProvider)
      ..invalidateSelf();
  }
}
