import '../../auth/data/models.dart';
import '../../social/data/models.dart';

class Picture {
  const Picture({
    required this.id,
    required this.url,
    required this.thumbUrl,
    required this.width,
    required this.height,
  });

  factory Picture.fromJson(Json json) => Picture(
    id: json['id'] as String,
    url: json['url'] as String,
    thumbUrl: json['thumbUrl'] as String,
    width: json['width'] as int,
    height: json['height'] as int,
  );

  final String id;
  final String url;
  final String thumbUrl;
  final int width;
  final int height;
}

enum Audience {
  everyone('PUBLIC'),
  followers('FOLLOWERS'),
  friends('FRIENDS');

  const Audience(this.code);

  factory Audience.of(String code) => values.firstWhere((a) => a.code == code);

  final String code;
}

class Post {
  const Post({
    required this.id,
    required this.author,
    required this.audience,
    required this.pictures,
    required this.publishedAt,
    this.breed,
    this.caption,
    this.commentsLocked = false,
    this.reactionCount = 0,
    this.commentCount = 0,
    this.pawed = false,
    this.saved = false,
    this.edited = false,
    this.shareUrl,
  });

  factory Post.fromJson(Json json) => Post(
    id: json['id'] as String,
    author: ProfileSummary.fromJson(json['author'] as Json),
    breed: (json['author'] as Json)['breed'] as String?,
    caption: json['caption'] as String?,
    audience: Audience.of(json['visibility'] as String),
    commentsLocked: json['commentsLocked'] as bool,
    pictures: [for (final p in json['pictures'] as List) Picture.fromJson(p as Json)],
    reactionCount: json['reactionCount'] as int,
    commentCount: json['commentCount'] as int,
    pawed: json['pawed'] as bool,
    saved: json['saved'] as bool,
    publishedAt: DateTime.parse(json['publishedAt'] as String),
    edited: json['edited'] as bool,
    shareUrl: json['shareUrl'] as String?,
  );

  final String id;
  final ProfileSummary author;
  final String? breed;
  final String? caption;
  final Audience audience;
  final bool commentsLocked;
  final List<Picture> pictures;
  final int reactionCount;
  final int commentCount;
  final bool pawed;
  final bool saved;
  final DateTime publishedAt;
  final bool edited;

  /// Null when people outside the app may not see it.
  final String? shareUrl;

  Post copyWith({int? reactionCount, int? commentCount, bool? pawed, bool? saved}) => Post(
    id: id,
    author: author,
    breed: breed,
    caption: caption,
    audience: audience,
    commentsLocked: commentsLocked,
    pictures: pictures,
    reactionCount: reactionCount ?? this.reactionCount,
    commentCount: commentCount ?? this.commentCount,
    pawed: pawed ?? this.pawed,
    saved: saved ?? this.saved,
    publishedAt: publishedAt,
    edited: edited,
    shareUrl: shareUrl,
  );

  /// The state right after a tap, before the server answers.
  Post withPaw(bool on) => on == pawed
      ? this
      : copyWith(pawed: on, reactionCount: reactionCount + (on ? 1 : -1));
}

class Comment {
  const Comment({
    required this.id,
    required this.author,
    required this.body,
    required this.createdAt,
    this.parentId,
    this.reactionCount = 0,
    this.replyCount = 0,
    this.pawed = false,
    this.canDelete = false,
    this.sending = false,
  });

  factory Comment.fromJson(Json json) => Comment(
    id: json['id'] as String,
    parentId: json['parentId'] as String?,
    author: ProfileSummary.fromJson(json['author'] as Json),
    body: json['body'] as String,
    reactionCount: json['reactionCount'] as int,
    replyCount: json['replyCount'] as int,
    pawed: json['pawed'] as bool,
    canDelete: json['canDelete'] as bool,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  final String id;
  final String? parentId;
  final ProfileSummary author;
  final String body;
  final int reactionCount;
  final int replyCount;
  final bool pawed;
  final bool canDelete;
  final DateTime createdAt;

  /// Shown already, but the server has not answered yet.
  final bool sending;

  Comment copyWith({int? reactionCount, int? replyCount, bool? pawed}) => Comment(
    id: id,
    parentId: parentId,
    author: author,
    body: body,
    reactionCount: reactionCount ?? this.reactionCount,
    replyCount: replyCount ?? this.replyCount,
    pawed: pawed ?? this.pawed,
    canDelete: canDelete,
    createdAt: createdAt,
    sending: sending,
  );

  Comment withPaw(bool on) => on == pawed
      ? this
      : copyWith(pawed: on, reactionCount: reactionCount + (on ? 1 : -1));
}
