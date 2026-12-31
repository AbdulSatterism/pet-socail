import 'package:material_ui/material_ui.dart';

import '../widgets/reel_feed.dart';

/// Passed to the viewer route: which list and which reel to start on.
class ReelViewerArgs {
  const ReelViewerArgs(this.path, this.initialIndex);

  final String path;
  final int initialIndex;
}

/// Full-screen reels opened from a profile grid or a shared link.
class ReelViewerPage extends StatelessWidget {
  const ReelViewerPage({required this.path, this.initialIndex = 0, super.key});

  final String path;
  final int initialIndex;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: ReelFeed(
        path: path,
        initialIndex: initialIndex,
        onTop: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              BackButton(
                color: Colors.white,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
