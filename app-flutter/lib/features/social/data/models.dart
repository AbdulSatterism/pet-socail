import '../../auth/data/models.dart';

enum FollowState { none, requested, following }

enum FriendState { none, sent, received, friends }

/// What the acting profile has to do with another one.
class Relation {
  const Relation({
    required this.isOwn,
    required this.follow,
    required this.followsMe,
    required this.friend,
    required this.muted,
  });

  factory Relation.fromJson(Json json) => Relation(
    isOwn: json['isOwn'] as bool,
    follow: FollowState.values.byName((json['follow'] as String).toLowerCase()),
    followsMe: json['followsMe'] as bool,
    friend: FriendState.values.byName((json['friend'] as String).toLowerCase()),
    muted: json['muted'] as bool,
  );

  static const own = Relation(
    isOwn: true,
    follow: FollowState.none,
    followsMe: false,
    friend: FriendState.none,
    muted: false,
  );

  final bool isOwn;
  final FollowState follow;
  final bool followsMe;
  final FriendState friend;
  final bool muted;

  Relation withFollow(FollowState follow) => Relation(
    isOwn: isOwn,
    follow: follow,
    followsMe: followsMe,
    friend: friend,
    muted: muted,
  );
}

/// One row in a list.
class ProfileSummary {
  const ProfileSummary({
    required this.id,
    required this.isPage,
    required this.handle,
    required this.name,
    required this.relation,
    this.avatarUrl,
    this.ownerName,
    this.category,
    this.pawed = false,
  });

  factory ProfileSummary.fromJson(Json json) => ProfileSummary(
    id: json['id'] as String,
    isPage: json['kind'] == 'PAGE',
    handle: json['handle'] as String,
    name: json['name'] as String,
    avatarUrl: json['avatarUrl'] as String?,
    ownerName: json['ownerName'] as String?,
    category: json['pageCategory'] as String?,
    pawed: json['pawed'] as bool? ?? false,
    relation: Relation.fromJson(json['relation'] as Json),
  );

  final String id;
  final bool isPage;
  final String handle;
  final String name;
  final String? avatarUrl;
  final String? ownerName;
  final String? category;

  /// In the list of a story's viewers: gave a paw too.
  final bool pawed;
  final Relation relation;
}

/// Everything on a profile page.
class Profile extends ProfileSummary {
  const Profile({
    required super.id,
    required super.isPage,
    required super.handle,
    required super.name,
    required super.relation,
    required this.isPrivate,
    required this.canSeeContent,
    required this.postCount,
    required this.followerCount,
    required this.followingCount,
    required this.friendCount,
    required this.verified,
    super.avatarUrl,
    super.ownerName,
    super.category,
    this.bio,
    this.place,
    this.species,
    this.breed,
    this.gender,
    this.birthDate,
    this.traits = const [],
  });

  factory Profile.fromJson(Json json) {
    final summary = ProfileSummary.fromJson(json);
    return Profile(
      id: summary.id,
      isPage: summary.isPage,
      handle: summary.handle,
      name: summary.name,
      relation: summary.relation,
      avatarUrl: summary.avatarUrl,
      ownerName: summary.ownerName,
      category: summary.category,
      isPrivate: json['isPrivate'] as bool,
      canSeeContent: json['canSeeContent'] as bool,
      postCount: json['postCount'] as int,
      followerCount: json['followerCount'] as int,
      followingCount: json['followingCount'] as int,
      friendCount: json['friendCount'] as int,
      verified: json['verified'] as bool,
      bio: json['bio'] as String?,
      place: json['place'] as String?,
      species: json['species'] as String?,
      breed: json['breed'] as String?,
      gender: json['gender'] as String?,
      birthDate: DateTime.tryParse(json['birthDate'] as String? ?? ''),
      traits: (json['traits'] as List).cast<String>(),
    );
  }

  final bool isPrivate;

  /// False for a private profile that the acting one does not follow.
  final bool canSeeContent;
  final int postCount;
  final int followerCount;
  final int followingCount;
  final int friendCount;
  final bool verified;
  final String? bio;
  final String? place;
  final String? species;
  final String? breed;
  final String? gender;
  final DateTime? birthDate;
  final List<String> traits;

  /// The state shown at once after a tap, before the server answers.
  Profile withFollow(FollowState follow) {
    int count(FollowState state) => state == FollowState.following ? 1 : 0;
    return Profile(
      id: id,
      isPage: isPage,
      handle: handle,
      name: name,
      relation: relation.withFollow(follow),
      avatarUrl: avatarUrl,
      ownerName: ownerName,
      category: category,
      isPrivate: isPrivate,
      canSeeContent: canSeeContent,
      postCount: postCount,
      followerCount: followerCount + count(follow) - count(relation.follow),
      followingCount: followingCount,
      friendCount: friendCount,
      verified: verified,
      bio: bio,
      place: place,
      species: species,
      breed: breed,
      gender: gender,
      birthDate: birthDate,
      traits: traits,
    );
  }
}

class BlockedOwner {
  const BlockedOwner({required this.userId, required this.profileNames, this.ownerName});

  factory BlockedOwner.fromJson(Json json) => BlockedOwner(
    userId: json['userId'] as String,
    ownerName: json['ownerName'] as String?,
    profileNames: (json['profileNames'] as List).cast<String>(),
  );

  final String userId;
  final String? ownerName;
  final List<String> profileNames;
}

enum ReportTarget {
  profile('PROFILE'),
  post('POST'),
  comment('COMMENT'),
  story('STORY'),
  message('MESSAGE');

  const ReportTarget(this.code);

  final String code;
}

/// The names match the API. The most serious ones come first.
enum ReportReason {
  animalCruelty('ANIMAL_CRUELTY'),
  illegalWildlife('ILLEGAL_WILDLIFE'),
  scam('SCAM'),
  harassment('HARASSMENT'),
  nudityOrViolence('NUDITY_OR_VIOLENCE'),
  impersonation('IMPERSONATION'),
  spam('SPAM'),
  other('OTHER');

  const ReportReason(this.code);

  final String code;
}
