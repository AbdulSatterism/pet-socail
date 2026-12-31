import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/services/dio_client.dart';
import '../../data/models.dart';

part 'stories.g.dart';

/// Stories on Home: the own ones first, then follows and friends with something new.
@riverpod
class StoryRow extends _$StoryRow {
  @override
  Future<List<StoryGroup>> build() async {
    ref.watch(activeProfileIdProvider);
    final data = await ref.read(dioClientProvider).get<List<dynamic>>('/stories');
    return [for (final group in data) StoryGroup.fromJson(group as Json)];
  }
}

/// Running stories of one profile, for the ring on its page.
@riverpod
Future<List<Story>> profileStories(Ref ref, String profileId) async {
  ref.watch(activeProfileIdProvider);
  final client = ref.read(dioClientProvider);
  final data = await client.get<List<dynamic>>('/profiles/$profileId/stories');
  return [for (final story in data) Story.fromJson(story as Json)];
}

/// Actions on one story. The viewer keeps what it shows itself.
@Riverpod(keepAlive: true)
StoryActions storyActions(Ref ref) => StoryActions(ref.watch(dioClientProvider));

class StoryActions {
  const StoryActions(this._client);

  final DioClient _client;

  Future<void> markSeen(String id) => _client.post('/stories/$id/view');

  Future<Story> setPaw(String id, bool on) async => Story.fromJson(
    on
        ? await _client.put<Json>('/stories/$id/paw')
        : await _client.delete<Json>('/stories/$id/paw'),
  );

  Future<void> delete(String id) => _client.delete('/stories/$id');
}
