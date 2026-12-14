/// Mirrors AdminChatResponse.java.
class AdminChatPerson {
  const AdminChatPerson({
    required this.id,
    required this.fullName,
    this.avatarUrl,
    this.isTeam = false,
  });

  final String id;
  final String fullName;
  final String? avatarUrl;
  final bool isTeam;

  factory AdminChatPerson.fromJson(Map<String, dynamic> j) => AdminChatPerson(
    id: j['id'] as String,
    fullName: (j['fullName'] as String?) ?? 'Unknown',
    avatarUrl: j['avatarUrl'] as String?,
    isTeam: j['isTeam'] as bool? ?? false,
  );
}

class AdminChat {
  const AdminChat({
    required this.id,
    required this.userOne,
    required this.userTwo,
    this.lastMessageAt,
    this.lastMessage,
    this.needsReply = false,
    this.unreadForTeam,
  });

  final String id;
  final AdminChatPerson userOne;
  final AdminChatPerson userTwo;
  final DateTime? lastMessageAt;
  final String? lastMessage;

  /// Team inbox: the user wrote last.
  final bool needsReply;
  final int? unreadForTeam;

  /// The user in a Team conversation (the one who is not the Team).
  AdminChatPerson get member => userOne.isTeam ? userTwo : userOne;

  factory AdminChat.fromJson(Map<String, dynamic> j) => AdminChat(
    id: j['id'] as String,
    userOne: AdminChatPerson.fromJson(j['userOne'] as Map<String, dynamic>),
    userTwo: AdminChatPerson.fromJson(j['userTwo'] as Map<String, dynamic>),
    lastMessageAt: DateTime.tryParse(j['lastMessageAt'] as String? ?? ''),
    lastMessage: j['lastMessage'] as String?,
    needsReply: j['needsReply'] as bool? ?? false,
    unreadForTeam: (j['unreadForTeam'] as num?)?.toInt(),
  );
}

class AdminChatRevision {
  const AdminChatRevision({
    required this.kind,
    required this.content,
    this.changedAt,
  });

  /// `EDIT` or `DELETE`.
  final String kind;
  final String content;
  final DateTime? changedAt;

  factory AdminChatRevision.fromJson(Map<String, dynamic> j) =>
      AdminChatRevision(
        kind: j['kind'] as String,
        content: (j['content'] as String?) ?? '',
        changedAt: DateTime.tryParse(j['changedAt'] as String? ?? ''),
      );
}

class AdminChatMessage {
  const AdminChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.messageType,
    this.attachmentUrls = const [],
    this.sentAt,
    this.isEdited = false,
    this.isDeleted = false,
    this.revisions = const [],
    this.actionRoute,
    this.actionLabel,
  });

  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final String messageType;
  final List<String> attachmentUrls;
  final DateTime? sentAt;
  final bool isEdited;
  final bool isDeleted;
  final List<AdminChatRevision> revisions;

  /// A Team message's button.
  final String? actionRoute;
  final String? actionLabel;

  factory AdminChatMessage.fromJson(Map<String, dynamic> j) => AdminChatMessage(
    id: j['id'] as String,
    senderId: j['senderId'] as String,
    senderName: (j['senderName'] as String?) ?? '',
    content: (j['content'] as String?) ?? '',
    messageType: (j['messageType'] as String?) ?? 'TEXT',
    attachmentUrls: (j['attachmentUrls'] as List<dynamic>? ?? const [])
        .cast<String>(),
    sentAt: DateTime.tryParse(j['sentAt'] as String? ?? ''),
    isEdited: j['isEdited'] as bool? ?? false,
    isDeleted: j['isDeleted'] as bool? ?? false,
    actionRoute: j['actionRoute'] as String?,
    actionLabel: j['actionLabel'] as String?,
    revisions: (j['revisions'] as List<dynamic>? ?? const [])
        .map((e) => AdminChatRevision.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class AdminPageOf<T> {
  const AdminPageOf({
    required this.content,
    required this.page,
    required this.totalElements,
    required this.totalPages,
    required this.isLast,
  });

  final List<T> content;
  final int page;
  final int totalElements;
  final int totalPages;
  final bool isLast;

  factory AdminPageOf.fromJson(
    Map<String, dynamic> j,
    T Function(Map<String, dynamic>) item,
  ) => AdminPageOf(
    content: (j['content'] as List<dynamic>? ?? const [])
        .map((e) => item(e as Map<String, dynamic>))
        .toList(),
    page: (j['page'] as num?)?.toInt() ?? 0,
    totalElements: (j['totalElements'] as num?)?.toInt() ?? 0,
    totalPages: (j['totalPages'] as num?)?.toInt() ?? 1,
    isLast: (j['isLast'] ?? j['last']) as bool? ?? true,
  );
}

/// The welcome message for one kind of new user.
class AdminWelcomeTemplate {
  const AdminWelcomeTemplate({
    required this.role,
    required this.content,
    this.buttonLabel,
    this.actionRoute,
    this.enabled = true,
  });

  /// ROOM, MATE or OTHER.
  final String role;
  final String content;
  final String? buttonLabel;

  /// Empty or null means no button.
  final String? actionRoute;
  final bool enabled;

  factory AdminWelcomeTemplate.fromJson(Map<String, dynamic> json) =>
      AdminWelcomeTemplate(
        role: json['role'] as String,
        content: (json['content'] as String?) ?? '',
        buttonLabel: json['buttonLabel'] as String?,
        actionRoute: json['actionRoute'] as String?,
        enabled: json['enabled'] as bool? ?? true,
      );
}
