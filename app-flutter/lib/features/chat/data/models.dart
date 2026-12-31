import '../../auth/data/models.dart';
import '../../posts/data/models.dart';
import '../../social/data/models.dart';

/// The names match the API.
enum MessageKind {
  text('TEXT'),
  image('IMAGE'),
  post('POST'),
  storyReply('STORY_REPLY'),

  /// A kind that a newer server sends.
  unknown('');

  const MessageKind(this.code);

  factory MessageKind.of(String code) =>
      values.firstWhere((kind) => kind.code == code, orElse: () => unknown);

  final String code;
}

/// A shared post or the story that was answered.
class MessageCard {
  const MessageCard({required this.id, required this.authorName, this.text, this.thumbUrl});

  factory MessageCard.fromJson(Json json) => MessageCard(
    id: json['id'] as String,
    authorName: json['authorName'] as String,
    text: json['text'] as String?,
    thumbUrl: json['thumbUrl'] as String?,
  );

  final String id;
  final String authorName;
  final String? text;
  final String? thumbUrl;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.clientId,
    required this.conversationId,
    required this.senderId,
    required this.kind,
    required this.createdAt,
    this.body,
    this.picture,
    this.card,
    this.removed = false,
  });

  factory ChatMessage.fromJson(Json json) => ChatMessage(
    id: json['id'] as String,
    clientId: json['clientId'] as String,
    conversationId: json['conversationId'] as String,
    senderId: json['senderId'] as String,
    kind: MessageKind.of(json['type'] as String),
    body: json['body'] as String?,
    picture: json['picture'] == null ? null : Picture.fromJson(_map(json['picture'])),
    card: json['card'] == null ? null : MessageCard.fromJson(_map(json['card'])),
    removed: json['removed'] as bool,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  // Maps inside socket events are not typed.
  static Json _map(Object? value) => Map<String, dynamic>.from(value! as Map);

  final String id;

  /// Made by the phone that sent it.
  final String clientId;
  final String conversationId;
  final String senderId;
  final MessageKind kind;
  final String? body;
  final Picture? picture;

  /// Null when this reader may not see it, or not any more.
  final MessageCard? card;
  final bool removed;
  final DateTime createdAt;
}

class Chat {
  const Chat({
    required this.id,
    required this.other,
    required this.lastMessageAt,
    this.lastMessage,
    this.unreadCount = 0,
    this.isRequest = false,
    this.isWaiting = false,
    this.muted = false,
    this.online = false,
    this.otherReadAt,
  });

  factory Chat.fromJson(Json json) => Chat(
    id: json['id'] as String,
    other: ProfileSummary.fromJson(json['other'] as Json),
    lastMessage: json['lastMessage'] == null
        ? null
        : ChatMessage.fromJson(json['lastMessage'] as Json),
    unreadCount: json['unreadCount'] as int,
    isRequest: json['isRequest'] as bool,
    isWaiting: json['isWaiting'] as bool,
    muted: json['muted'] as bool,
    online: json['online'] as bool,
    otherReadAt: DateTime.tryParse(json['otherReadAt'] as String? ?? ''),
    lastMessageAt: DateTime.parse(json['lastMessageAt'] as String),
  );

  final String id;
  final ProfileSummary other;
  final ChatMessage? lastMessage;
  final int unreadCount;

  /// Waits for this side to accept.
  final bool isRequest;

  /// Waits for the other side.
  final bool isWaiting;
  final bool muted;
  final bool online;
  final DateTime? otherReadAt;
  final DateTime lastMessageAt;

  Chat copyWith({bool? online, DateTime? otherReadAt, int? unreadCount}) => Chat(
    id: id,
    other: other,
    lastMessage: lastMessage,
    unreadCount: unreadCount ?? this.unreadCount,
    isRequest: isRequest,
    isWaiting: isWaiting,
    muted: muted,
    online: online ?? this.online,
    otherReadAt: otherReadAt ?? this.otherReadAt,
    lastMessageAt: lastMessageAt,
  );
}

/// A message on its way. It is kept on the phone until the server has it.
class OutMessage {
  const OutMessage({
    required this.clientId,
    required this.profileId,
    required this.to,
    required this.kind,
    required this.createdAt,
    this.body,
    this.refId,
    this.filePath,
    this.mediaId,
    this.errorCode,
  });

  factory OutMessage.fromJson(Json json) => OutMessage(
    clientId: json['clientId'] as String,
    profileId: json['profileId'] as String,
    to: json['to'] as String,
    kind: MessageKind.of(json['kind'] as String),
    body: json['body'] as String?,
    refId: json['refId'] as String?,
    filePath: json['filePath'] as String?,
    mediaId: json['mediaId'] as String?,
    errorCode: json['errorCode'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  final String clientId;

  /// The own profile that sends, also when another one acts meanwhile.
  final String profileId;
  final String to;
  final MessageKind kind;
  final String? body;
  final String? refId;

  /// A picture that still has to be uploaded.
  final String? filePath;
  final String? mediaId;

  /// The server refused it. The user can try again or delete it.
  final String? errorCode;
  final DateTime createdAt;

  OutMessage copyWith({String? mediaId, String? errorCode}) => OutMessage(
    clientId: clientId,
    profileId: profileId,
    to: to,
    kind: kind,
    body: body,
    refId: refId,
    filePath: filePath,
    mediaId: mediaId ?? this.mediaId,
    errorCode: errorCode,
    createdAt: createdAt,
  );

  Json toJson() => {
    'clientId': clientId,
    'profileId': profileId,
    'to': to,
    'kind': kind.code,
    'body': body,
    'refId': refId,
    'filePath': filePath,
    'mediaId': mediaId,
    'errorCode': errorCode,
    'createdAt': createdAt.toIso8601String(),
  };
}
