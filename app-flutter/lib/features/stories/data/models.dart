import '../../auth/data/models.dart';
import '../../posts/data/models.dart';
import '../../social/data/models.dart';

class Story {
  const Story({
    required this.id,
    required this.picture,
    required this.createdAt,
    required this.expiresAt,
    this.caption,
    this.seen = false,
    this.pawed = false,
    this.viewCount,
  });

  factory Story.fromJson(Json json) => Story(
    id: json['id'] as String,
    picture: Picture.fromJson(json['picture'] as Json),
    caption: json['caption'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    expiresAt: DateTime.parse(json['expiresAt'] as String),
    seen: json['seen'] as bool,
    pawed: json['pawed'] as bool,
    viewCount: json['viewCount'] as int?,
  );

  final String id;
  final Picture picture;
  final String? caption;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool seen;
  final bool pawed;

  /// Known to the author only.
  final int? viewCount;

  bool get isOver => !expiresAt.isAfter(DateTime.now());

  Story copyWith({bool? seen, bool? pawed}) => Story(
    id: id,
    picture: picture,
    caption: caption,
    createdAt: createdAt,
    expiresAt: expiresAt,
    seen: seen ?? this.seen,
    pawed: pawed ?? this.pawed,
    viewCount: viewCount,
  );
}

/// All running stories of one author.
class StoryGroup {
  const StoryGroup({required this.author, required this.stories});

  factory StoryGroup.fromJson(Json json) => StoryGroup(
    author: ProfileSummary.fromJson(json['author'] as Json),
    stories: [for (final story in json['stories'] as List) Story.fromJson(story as Json)],
  );

  final ProfileSummary author;
  final List<Story> stories;

  bool get allSeen => stories.every((story) => story.seen);
}
