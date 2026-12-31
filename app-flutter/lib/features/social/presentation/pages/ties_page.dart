import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../widgets/profile_list_view.dart';

/// Followers, following and friends of one profile.
class TiesPage extends StatelessWidget {
  const TiesPage({required this.id, required this.list, super.key});

  static const lists = {'followers', 'following', 'friends'};

  final String id;
  final String list;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        titleTextStyle: Theme.of(context).textTheme.titleMedium,
        title: Text(switch (list) {
          'followers' => l10n.titleFollowers,
          'following' => l10n.titleFollowing,
          _ => l10n.titleFriends,
        }),
      ),
      body: ProfileListView(path: '/profiles/$id/$list'),
    );
  }
}
