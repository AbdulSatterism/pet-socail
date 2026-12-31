import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/paged.dart';
import '../../../core/services/dio_client.dart';
import '../../data/models.dart';

part 'paged_list.g.dart';

/// Profiles from any list of the API, such as `/profiles/x/followers`.
@riverpod
class ProfileList extends _$ProfileList with PagedLoader<ProfileSummary> {
  @override
  Future<PagedItems<ProfileSummary>> build(String path) {
    ref.watch(activeProfileIdProvider);
    return loadPage();
  }

  @override
  Future<PageOf<ProfileSummary>> fetch(String? cursor) async {
    final page = await ref.read(dioClientProvider).getPage(path, cursor: cursor);
    return PageOf([...page.items.map(ProfileSummary.fromJson)], page.nextCursor);
  }

  @override
  String idOf(ProfileSummary item) => item.id;
}
