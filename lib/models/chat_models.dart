/// Represents a real-time chat message between a patient and a doctor.
class ChatMessage {
  final String id;
  final String threadId;
  final String senderId;
  final String receiverId;
  final String content;
  final String mediaType; // 'text', 'image', 'audio'
  final String? mediaUrl;
  final int? mediaDurationMs;
  final String status; // 'sent', 'delivered', 'read'
  final bool isEdited;
  final DateTime? editedAt;
  final bool isDeleted;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.threadId,
    required this.senderId,
    required this.receiverId,
    required this.content,
    this.mediaType = 'text',
    this.mediaUrl,
    this.mediaDurationMs,
    this.status = 'sent',
    this.isEdited = false,
    this.editedAt,
    this.isDeleted = false,
    required this.createdAt,
  });

  bool get isImage =>
      mediaType == 'image' && mediaUrl != null && mediaUrl!.isNotEmpty;
  bool get isAudio =>
      mediaType == 'audio' && mediaUrl != null && mediaUrl!.isNotEmpty;

  factory ChatMessage.fromSupabase(Map<String, dynamic> row) {
    final rawCreated = DateTime.tryParse(row['created_at']?.toString() ?? '');
    final rawEdited = DateTime.tryParse(row['edited_at']?.toString() ?? '');

    return ChatMessage(
      id: (row['id'] ?? '').toString(),
      threadId: (row['thread_id'] ?? '').toString(),
      senderId: (row['sender_id'] ?? '').toString(),
      receiverId: (row['receiver_id'] ?? '').toString(),
      content: (row['content'] ?? '').toString(),
      mediaType: (row['media_type'] as String? ?? 'text').trim(),
      mediaUrl: row['media_url']?.toString(),
      mediaDurationMs: (row['media_duration_ms'] as num?)?.toInt(),
      status: (row['status'] as String? ?? 'sent').trim(),
      isEdited: row['is_edited'] == true,
      editedAt: rawEdited?.toLocal(),
      isDeleted: row['is_deleted'] == true,
      createdAt: (rawCreated ?? DateTime.now()).toLocal(),
    );
  }

  ChatMessage copyWith({
    String? id,
    String? threadId,
    String? senderId,
    String? receiverId,
    String? content,
    String? mediaType,
    String? mediaUrl,
    int? mediaDurationMs,
    String? status,
    bool? isEdited,
    DateTime? editedAt,
    bool? isDeleted,
    DateTime? createdAt,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      threadId: threadId ?? this.threadId,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      content: content ?? this.content,
      mediaType: mediaType ?? this.mediaType,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      mediaDurationMs: mediaDurationMs ?? this.mediaDurationMs,
      status: status ?? this.status,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Real-time online presence, last-seen timestamp, and typing status for a user.
class ChatPresence {
  final String userId;
  final bool isOnline;
  final DateTime lastSeen;
  final String? typingInThreadId;

  const ChatPresence({
    required this.userId,
    required this.isOnline,
    required this.lastSeen,
    this.typingInThreadId,
  });

  factory ChatPresence.fromSupabase(Map<String, dynamic> row) {
    final parsedLastSeen =
        DateTime.tryParse(row['last_seen']?.toString() ?? '') ?? DateTime.now();
    return ChatPresence(
      userId: (row['user_id'] ?? '').toString(),
      isOnline: row['is_online'] == true,
      lastSeen: parsedLastSeen.toLocal(),
      typingInThreadId: row['typing_in_thread_id']?.toString(),
    );
  }

  /// Guards against stale `is_online = true` flags if the app closed abruptly.
  bool get isActivelyOnline {
    if (!isOnline) return false;
    return DateTime.now().difference(lastSeen).inSeconds <= 70;
  }

  bool isTypingIn(String threadId) {
    if (typingInThreadId == null || typingInThreadId != threadId) return false;
    return DateTime.now().difference(lastSeen).inSeconds <= 70;
  }

  String formattedStatus({required String currentThreadId}) {
    if (isTypingIn(currentThreadId)) return 'typing...';
    if (isActivelyOnline) return 'Active now';
    return formatLastSeen(lastSeen);
  }

  static String formatLastSeen(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60) return 'Last seen just now';
    if (diff.inMinutes < 60) return 'Last seen ${diff.inMinutes}m ago';

    final timeStr = formatClockTime(dt);
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    if (isToday) return 'Last seen today at $timeStr';

    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = dt.year == yesterday.year &&
        dt.month == yesterday.month &&
        dt.day == yesterday.day;
    if (isYesterday) return 'Last seen yesterday at $timeStr';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return 'Last seen ${dt.day} ${months[dt.month - 1]}';
  }

  static String formatClockTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$min $period';
  }
}

/// Summary model for a conversation item in the Messenger-style Inbox.
class ChatConversation {
  final String threadId;
  final String peerUserId;
  final String peerName;
  final String peerSubtitle;
  final String peerRole; // 'doctor' or 'patient'
  final String? doctorId;
  final String? appointmentId;
  final ChatMessage? lastMessage;
  final int unreadCount;
  final ChatPresence? presence;

  const ChatConversation({
    required this.threadId,
    required this.peerUserId,
    required this.peerName,
    required this.peerSubtitle,
    required this.peerRole,
    this.doctorId,
    this.appointmentId,
    this.lastMessage,
    this.unreadCount = 0,
    this.presence,
  });

  bool get isOnline => presence?.isActivelyOnline ?? false;
  bool get isPeerTyping => presence?.isTypingIn(threadId) ?? false;

  String get initials {
    final clean =
        peerName.replaceFirst(RegExp(r'^Dr\.\s*', caseSensitive: false), '');
    final parts =
        clean.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return (clean.length >= 2 ? clean.substring(0, 2) : clean).toUpperCase();
  }
}
