import 'package:material_ui/material_ui.dart';

import '../widgets/post_grid.dart';

/// A page with nothing but a grid: saved posts and hashtags.
class PostGridPage extends StatelessWidget {
  const PostGridPage({required this.title, required this.path, this.emptyBody, super.key});

  final String title;
  final String path;
  final String? emptyBody;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      titleTextStyle: Theme.of(context).textTheme.titleMedium,
    ),
    body: PostGrid(path: path, emptyBody: emptyBody),
  );
}
