import '../../auth/data/models.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.read,
    required this.createdAt,
    this.profileId,
    this.actorName,
    this.actorAvatarUrl,
    this.othersCount = 0,
    this.entityType,
    this.entityId,
    this.title,
    this.body,
  });

  factory AppNotification.fromJson(Json json) {
    final actor = json['actor'] as Json?;
    return AppNotification(
      id: json['id'] as String,
      type: json['type'] as String,
      profileId: json['profileId'] as String?,
      actorName: actor?['name'] as String?,
      actorAvatarUrl: actor?['avatarUrl'] as String?,
      othersCount: json['othersCount'] as int,
      entityType: json['entityType'] as String?,
      entityId: json['entityId'] as String?,
      title: json['title'] as String?,
      body: json['body'] as String?,
      read: json['read'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  final String id;
  final String type;

  /// The own pet or page it is about.
  final String? profileId;
  final String? actorName;
  final String? actorAvatarUrl;
  final int othersCount;
  final String? entityType;
  final String? entityId;
  final String? title;
  final String? body;
  final bool read;
  final DateTime createdAt;

  AppNotification asRead() => AppNotification(
    id: id,
    type: type,
    profileId: profileId,
    actorName: actorName,
    actorAvatarUrl: actorAvatarUrl,
    othersCount: othersCount,
    entityType: entityType,
    entityId: entityId,
    title: title,
    body: body,
    read: true,
    createdAt: createdAt,
  );
}

/// Numbers for the badges.
class Counters {
  const Counters({this.notifications = 0, this.profiles = const {}});

  factory Counters.fromJson(Json json) => Counters(
    notifications: json['notifications'] as int,
    profiles: {
      for (final p in (json['profiles'] as List).cast<Json>())
        p['profileId'] as String: (chats: p['chats'] as int, requests: p['requests'] as int),
    },
  );

  /// For all own profiles together.
  final int notifications;
  final Map<String, ({int chats, int requests})> profiles;

  int chatsOf(String? id) => profiles[id]?.chats ?? 0;
  int requestsOf(String? id) => profiles[id]?.requests ?? 0;
  int allOf(String? id) => chatsOf(id) + requestsOf(id);
}
