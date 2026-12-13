/// Mirrors AdminUserActivity.java: how someone is using the app.
class AdminUserActivity {
  const AdminUserActivity({
    this.online = false,
    this.lastSeenAt,
    this.pushEnabled = false,
    this.lookingForRoom = false,
    this.roomFinderGoal,
    this.rooms = 0,
    this.likes = 0,
    this.chats = 0,
    this.messagesSent = 0,
    this.reportsAgainst = 0,
    this.blockedByOthers = 0,
  });

  final bool online;
  final DateTime? lastSeenAt;

  /// A push notification can reach them.
  final bool pushEnabled;
  final bool lookingForRoom;
  final String? roomFinderGoal;
  final int rooms;
  final int likes;
  final int chats;
  final int messagesSent;
  final int reportsAgainst;
  final int blockedByOthers;

  static AdminUserActivity? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    int n(String key) => (json[key] as num?)?.toInt() ?? 0;
    return AdminUserActivity(
      online: json['online'] as bool? ?? false,
      lastSeenAt: DateTime.tryParse(json['lastSeenAt'] as String? ?? ''),
      pushEnabled: json['pushEnabled'] as bool? ?? false,
      lookingForRoom: json['lookingForRoom'] as bool? ?? false,
      roomFinderGoal: json['roomFinderGoal'] as String?,
      rooms: n('rooms'),
      likes: n('likes'),
      chats: n('chats'),
      messagesSent: n('messagesSent'),
      reportsAgainst: n('reportsAgainst'),
      blockedByOthers: n('blockedByOthers'),
    );
  }

  /// "Online now", "Seen 3 h ago" or "Not seen yet".
  String get seenLabel {
    if (online) return 'Online now';
    final seen = lastSeenAt;
    if (seen == null) return 'Not seen yet';
    final ago = DateTime.now().difference(seen);
    if (ago.inMinutes < 60) return 'Seen ${ago.inMinutes.clamp(1, 59)} min ago';
    if (ago.inHours < 24) return 'Seen ${ago.inHours} h ago';
    return 'Seen ${ago.inDays} d ago';
  }

  String get usageLabel =>
      '$rooms rooms · $likes likes · $chats chats · $messagesSent messages';
}
