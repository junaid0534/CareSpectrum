import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat_models.dart';
import 'portal_registry.dart';
import 'supabase_config.dart';
import 'supabase_service.dart';

/// Handles real-time Messenger-style chat, presence, typing, read receipts, edit & delete.
class ChatService with WidgetsBindingObserver {
  ChatService._();
  static final ChatService instance = ChatService._();

  SupabaseClient? get _client => SupabaseConfig.client;
  String? get currentUserId => _client?.auth.currentUser?.id;

  bool _observerAdded = false;
  Timer? _heartbeatTimer;
  Timer? _typingIdleTimer;
  StreamSubscription<List<Map<String, dynamic>>>? _deliverySub;
  String? _activeWatcherUid;
  String? _currentTypingThreadId;
  DateTime? _lastTypingPing;

  /// Builds a deterministic thread ID shared between two Supabase auth users.
  static String buildThreadId(String userA, String userB) {
    final pair = [userA.trim(), userB.trim()]..sort();
    return '${pair[0]}_${pair[1]}';
  }

  /// Starts online presence heartbeats and automatic message delivery receipts.
  void startPresenceLoop() {
    final uid = currentUserId;
    if (_client == null || uid == null) return;

    if (!_observerAdded) {
      WidgetsBinding.instance.addObserver(this);
      _observerAdded = true;
    }

    if (_activeWatcherUid != uid) {
      _activeWatcherUid = uid;
      _deliverySub?.cancel();
      _deliverySub = _client!
          .from('chat_messages')
          .stream(primaryKey: ['id'])
          .eq('receiver_id', uid)
          .listen(
            (rows) {
              final hasSent = rows.any((r) => r['status'] == 'sent');
              if (hasSent) {
                markIncomingMessagesDelivered();
              }
            },
            onError: (e) => debugPrint('Delivery watcher error: $e'),
          );
    }

    _upsertPresence(isOnline: true);
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 25),
      (_) => _upsertPresence(isOnline: true),
    );
  }

  /// Stops presence tracking and marks the user offline with a fresh `last_seen`.
  Future<void> stopPresenceLoop() async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _typingIdleTimer?.cancel();
    _typingIdleTimer = null;
    _currentTypingThreadId = null;
    await _deliverySub?.cancel();
    _deliverySub = null;
    _activeWatcherUid = null;
    await _upsertPresence(isOnline: false, clearTyping: true);
    if (_observerAdded) {
      WidgetsBinding.instance.removeObserver(this);
      _observerAdded = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (currentUserId == null) return;
    if (state == AppLifecycleState.resumed) {
      _upsertPresence(isOnline: true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _upsertPresence(isOnline: false, clearTyping: true);
    }
  }

  Future<void> _upsertPresence({
    required bool isOnline,
    bool clearTyping = false,
  }) async {
    final client = _client;
    final uid = currentUserId;
    if (client == null || uid == null) return;
    try {
      await client.from('chat_presence').upsert({
        'user_id': uid,
        'is_online': isOnline,
        'last_seen': DateTime.now().toUtc().toIso8601String(),
        'typing_in_thread_id': clearTyping ? null : _currentTypingThreadId,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Presence upsert skipped: $e');
    }
  }

  /// Signals that the current user is typing in [threadId], auto-clearing after 2.5s.
  void notifyTyping(String threadId) {
    final now = DateTime.now();
    _typingIdleTimer?.cancel();
    _typingIdleTimer = Timer(
      const Duration(milliseconds: 2500),
      () => clearTyping(),
    );

    final alreadyPingedRecently = _currentTypingThreadId == threadId &&
        _lastTypingPing != null &&
        now.difference(_lastTypingPing!).inMilliseconds < 1200;
    if (alreadyPingedRecently) return;

    _currentTypingThreadId = threadId;
    _lastTypingPing = now;
    _upsertPresence(isOnline: true);
  }

  /// Clears typing indicator immediately (called on send or leaving chat screen).
  Future<void> clearTyping() async {
    _typingIdleTimer?.cancel();
    _typingIdleTimer = null;
    if (_currentTypingThreadId == null) return;
    _currentTypingThreadId = null;
    await _upsertPresence(isOnline: true, clearTyping: true);
  }

  /// Streams real-time presence updates for a single peer user.
  Stream<ChatPresence?> streamUserPresence(String peerUserId) {
    final client = _client;
    if (client == null || !SupabaseService.instance.isUuid(peerUserId)) {
      return Stream.value(null);
    }
    return client
        .from('chat_presence')
        .stream(primaryKey: ['user_id'])
        .eq('user_id', peerUserId)
        .map(
          (rows) => rows.isEmpty ? null : ChatPresence.fromSupabase(rows.first),
        );
  }

  /// Streams messages inside a single conversation thread in real time.
  Stream<List<ChatMessage>> streamThreadMessages(String threadId) {
    final client = _client;
    if (client == null || currentUserId == null) {
      return Stream.value(const <ChatMessage>[]);
    }
    return client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('thread_id', threadId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ChatMessage.fromSupabase).toList());
  }

  /// Fetches thread messages via REST as initial seed or manual refresh fallback.
  Future<List<ChatMessage>> fetchThreadMessages(String threadId) async {
    final client = _client;
    if (client == null || currentUserId == null) return const <ChatMessage>[];
    final rows = await client
        .from('chat_messages')
        .select()
        .eq('thread_id', threadId)
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(rows)
        .map(ChatMessage.fromSupabase)
        .toList();
  }

  /// Sends a new text message (`status: 'sent'`), clearing typing status immediately.
  Future<ChatMessage> sendMessage({
    required String threadId,
    required String receiverId,
    required String content,
  }) async {
    final client = _client;
    final uid = currentUserId;
    if (client == null || uid == null) {
      throw Exception('Please sign in to send messages.');
    }

    await clearTyping();

    final inserted = await client
        .from('chat_messages')
        .insert({
          'thread_id': threadId,
          'sender_id': uid,
          'receiver_id': receiverId,
          'content': content.trim(),
          'media_type': 'text',
          'status': 'sent',
        })
        .select()
        .single();

    return ChatMessage.fromSupabase(Map<String, dynamic>.from(inserted));
  }

  /// Uploads an image or voice note to `chat-media` and inserts a media message.
  Future<ChatMessage> sendMediaMessage({
    required String threadId,
    required String receiverId,
    required String mediaType, // 'image' or 'audio'
    required Uint8List bytes,
    required String fileName,
    String? caption,
    int? durationMs,
  }) async {
    final client = _client;
    final uid = currentUserId;
    if (client == null || uid == null) {
      throw Exception('Please sign in to send media.');
    }

    await clearTyping();

    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : (mediaType == 'image' ? 'jpg' : 'm4a');
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storagePath =
        '$threadId/${DateTime.now().millisecondsSinceEpoch}_$safeName';

    final contentType = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'jpg' || 'jpeg' => 'image/jpeg',
      'wav' => 'audio/wav',
      'webm' => 'audio/webm',
      'mp3' => 'audio/mpeg',
      'ogg' => 'audio/ogg',
      _ => mediaType == 'image' ? 'image/jpeg' : 'audio/mp4',
    };

    String activeBucket = 'chat-media';
    try {
      await client.storage.from(activeBucket).uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: true),
          );
    } on StorageException catch (e) {
      final isMissing =
          e.statusCode == '404' ||
          e.message.toLowerCase().contains('bucket not found');
      if (!isMissing) rethrow;

      activeBucket = 'chat_media';
      try {
        await client.storage.from(activeBucket).uploadBinary(
              storagePath,
              bytes,
              fileOptions: FileOptions(contentType: contentType, upsert: true),
            );
      } on StorageException {
        throw Exception(
          'Storage bucket "chat-media" not found in Supabase. Create a Public bucket named "chat-media" in Supabase Storage.',
        );
      }
    }

    final publicUrl =
        client.storage.from(activeBucket).getPublicUrl(storagePath);
    final label = (caption != null && caption.trim().isNotEmpty)
        ? caption.trim()
        : (mediaType == 'image' ? 'Photo' : 'Voice message');

    final inserted = await client
        .from('chat_messages')
        .insert({
          'thread_id': threadId,
          'sender_id': uid,
          'receiver_id': receiverId,
          'content': label,
          'media_type': mediaType,
          'media_url': publicUrl,
          if (durationMs != null) 'media_duration_ms': durationMs,
          'status': 'sent',
        })
        .select()
        .single();

    return ChatMessage.fromSupabase(Map<String, dynamic>.from(inserted));
  }

  /// Updates an existing message sent by the current user and stamps `is_edited`.
  Future<void> editMessage({
    required String messageId,
    required String newContent,
  }) async {
    final client = _client;
    final uid = currentUserId;
    if (client == null || uid == null || !SupabaseService.instance.isUuid(messageId)) {
      return;
    }
    await client
        .from('chat_messages')
        .update({
          'content': newContent.trim(),
          'is_edited': true,
          'edited_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', messageId)
        .eq('sender_id', uid);
  }

  /// Soft-deletes a text, photo, or voice message sent by the current user.
  Future<void> deleteMessage(String messageId) async {
    final client = _client;
    final uid = currentUserId;
    if (client == null || uid == null || !SupabaseService.instance.isUuid(messageId)) {
      return;
    }
    await client
        .from('chat_messages')
        .update({
          'is_deleted': true,
          'content': 'This message was deleted',
          'media_type': 'text',
          'media_url': null,
          'media_duration_ms': null,
        })
        .eq('id', messageId)
        .eq('sender_id', uid);
  }

  /// Upgrades any incoming `'sent'` messages for this user to `'delivered'`.
  Future<void> markIncomingMessagesDelivered() async {
    final client = _client;
    final uid = currentUserId;
    if (client == null || uid == null) return;
    try {
      await client
          .from('chat_messages')
          .update({'status': 'delivered'})
          .eq('receiver_id', uid)
          .eq('status', 'sent');
    } catch (_) {}
  }

  /// Marks all peer messages in [threadId] as `'read'` (turns ticks blue on sender side).
  Future<void> markThreadAsRead(String threadId) async {
    final client = _client;
    final uid = currentUserId;
    if (client == null || uid == null) return;
    try {
      await client
          .from('chat_messages')
          .update({
            'status': 'read',
            'read_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('thread_id', threadId)
          .eq('receiver_id', uid)
          .neq('status', 'read');
    } catch (_) {}
  }

  /// Streams live total unread message count for badge indicators.
  Stream<int> streamTotalUnreadCount() {
    final client = _client;
    final uid = currentUserId;
    if (client == null || uid == null) return Stream.value(0);
    return client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('receiver_id', uid)
        .map(
          (rows) => rows
              .where((r) => r['status'] != 'read' && r['is_deleted'] != true)
              .length,
        );
  }

  /// Resolves the Supabase auth `user_id` for a given `doctors.id` row.
  Future<String?> resolveDoctorUserId(String doctorId) async {
    final client = _client;
    if (client == null || !SupabaseService.instance.isUuid(doctorId)) return null;
    final row = await client
        .from('doctors')
        .select('user_id')
        .eq('id', doctorId)
        .maybeSingle();
    return row?['user_id']?.toString();
  }

  /// Streams raw updates across messages addressed to or sent by current user for Inbox refresh.
  Stream<void> streamInboxTriggers() {
    final client = _client;
    final uid = currentUserId;
    if (client == null || uid == null) return const Stream.empty();
    final controller = StreamController<void>.broadcast();
    final s1 = client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('receiver_id', uid)
        .listen((_) => controller.add(null), onError: (_) {});
    final s2 = client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('sender_id', uid)
        .listen((_) => controller.add(null), onError: (_) {});
    final s3 = client
        .from('chat_presence')
        .stream(primaryKey: ['user_id'])
        .listen((_) => controller.add(null), onError: (_) {});

    controller.onCancel = () {
      s1.cancel();
      s2.cancel();
      s3.cancel();
    };
    return controller.stream;
  }

  /// Builds the full list of conversations (appointments + existing messages + presence).
  Future<List<ChatConversation>> fetchConversations({
    required bool isDoctorPortal,
  }) async {
    final client = _client;
    final uid = currentUserId;
    if (client == null || uid == null) return const <ChatConversation>[];

    // Seed peers from booked appointments & verified doctors
    final Map<String, ({
      String name,
      String subtitle,
      String role,
      String? doctorId,
      String? appointmentId,
    })> peerMeta = {};

    if (isDoctorPortal) {
      var docId = (PortalRegistry.instance.activeDoctor['id'] ?? '').toString();
      if (!SupabaseService.instance.isUuid(docId)) {
        await PortalRegistry.instance.loadCurrentDoctorProfile();
        docId = (PortalRegistry.instance.activeDoctor['id'] ?? '').toString();
      }
      if (SupabaseService.instance.isUuid(docId)) {
        final appts = await client
            .from('appointments')
            .select('id, patient_id, patient_name, token_number, reason')
            .eq('doctor_id', docId)
            .neq('status', 'Cancelled')
            .order('created_at', ascending: false);

        for (final raw in List<Map<String, dynamic>>.from(appts)) {
          final pUid = raw['patient_id']?.toString() ?? '';
          if (!SupabaseService.instance.isUuid(pUid) || pUid == uid) continue;
          peerMeta.putIfAbsent(
            pUid,
            () => (
              name: (raw['patient_name'] as String? ?? 'Patient').trim(),
              subtitle:
                  'Token ${raw['token_number'] ?? "#01"} • ${(raw['reason'] as String? ?? "Consultation").trim()}',
              role: 'patient',
              doctorId: docId,
              appointmentId: raw['id']?.toString(),
            ),
          );
        }
      }
    } else {
      final appts = await client
          .from('appointments')
          .select('id, doctor_id, doctor_name, specialty, hospital')
          .eq('patient_id', uid)
          .neq('status', 'Cancelled')
          .order('created_at', ascending: false);

      final doctorIds = List<Map<String, dynamic>>.from(appts)
          .map((a) => a['doctor_id']?.toString() ?? '')
          .where(SupabaseService.instance.isUuid)
          .toSet()
          .toList();

      final Map<String, Map<String, dynamic>> docById = {};
      if (doctorIds.isNotEmpty) {
        final docs = await client
            .from('doctors')
            .select('id, user_id, full_name, specialty, primary_hospital_name')
            .inFilter('id', doctorIds);
        for (final d in List<Map<String, dynamic>>.from(docs)) {
          docById[d['id'].toString()] = d;
        }
      }

      for (final raw in List<Map<String, dynamic>>.from(appts)) {
        final dId = raw['doctor_id']?.toString() ?? '';
        final docRow = docById[dId];
        final dUid = docRow?['user_id']?.toString() ?? '';
        if (!SupabaseService.instance.isUuid(dUid) || dUid == uid) continue;
        peerMeta.putIfAbsent(
          dUid,
          () => (
            name: (docRow?['full_name'] ?? raw['doctor_name'] ?? 'Doctor')
                .toString(),
            subtitle:
                '${docRow?['specialty'] ?? raw['specialty'] ?? 'Specialist'} • ${docRow?['primary_hospital_name'] ?? raw['hospital'] ?? ''}',
            role: 'doctor',
            doctorId: dId,
            appointmentId: raw['id']?.toString(),
          ),
        );
      }

      // Also include verified active doctors so patient can initiate a chat anytime
      final verifiedDocs = await client
          .from('doctors')
          .select('id, user_id, full_name, specialty, primary_hospital_name')
          .eq('status', 'Verified')
          .eq('is_active', true);
      for (final d in List<Map<String, dynamic>>.from(verifiedDocs)) {
        final dUid = d['user_id']?.toString() ?? '';
        if (!SupabaseService.instance.isUuid(dUid) || dUid == uid) continue;
        peerMeta.putIfAbsent(
          dUid,
          () => (
            name: (d['full_name'] as String? ?? 'Doctor').trim(),
            subtitle:
                '${d['specialty'] ?? 'Specialist'} • ${d['primary_hospital_name'] ?? ''}',
            role: 'doctor',
            doctorId: d['id']?.toString(),
            appointmentId: null,
          ),
        );
      }
    }

    // Fetch existing messages involving current user
    final msgRows = await client
        .from('chat_messages')
        .select()
        .or('sender_id.eq.$uid,receiver_id.eq.$uid')
        .order('created_at', ascending: false);

    final messages = List<Map<String, dynamic>>.from(msgRows)
        .map(ChatMessage.fromSupabase)
        .toList();

    final Map<String, ChatMessage> latestByThread = {};
    final Map<String, int> unreadByThread = {};
    final Map<String, String> peerIdByThread = {};

    for (final msg in messages) {
      final peerUid = msg.senderId == uid ? msg.receiverId : msg.senderId;
      if (!SupabaseService.instance.isUuid(peerUid)) continue;
      peerIdByThread.putIfAbsent(msg.threadId, () => peerUid);
      latestByThread.putIfAbsent(msg.threadId, () => msg);
      if (msg.receiverId == uid &&
          msg.status != 'read' &&
          !msg.isDeleted) {
        unreadByThread[msg.threadId] = (unreadByThread[msg.threadId] ?? 0) + 1;
      }
    }

    // Lookup names for any message peers not found in appointments
    final missingPeerIds = peerIdByThread.values
        .where((id) => !peerMeta.containsKey(id))
        .toSet()
        .toList();
    if (missingPeerIds.isNotEmpty) {
      try {
        final users = await client
            .from('users')
            .select('id, full_name, role')
            .inFilter('id', missingPeerIds);
        for (final u in List<Map<String, dynamic>>.from(users)) {
          final pUid = u['id'].toString();
          peerMeta[pUid] = (
            name: (u['full_name'] as String? ?? 'CareSpectrum User').trim(),
            subtitle: (u['role'] as String? ?? 'Consultation Chat').trim(),
            role: (u['role'] as String? ?? 'patient').toLowerCase(),
            doctorId: null,
            appointmentId: null,
          );
        }
      } catch (_) {}
    }

    // Ensure every peerMeta entry has a deterministic thread ID
    for (final entry in peerMeta.entries) {
      final tid = buildThreadId(uid, entry.key);
      peerIdByThread.putIfAbsent(tid, () => entry.key);
    }

    final allPeerIds = peerIdByThread.values.toSet().toList();
    final Map<String, ChatPresence> presenceMap = {};
    if (allPeerIds.isNotEmpty) {
      try {
        final presRows = await client
            .from('chat_presence')
            .select()
            .inFilter('user_id', allPeerIds);
        for (final r in List<Map<String, dynamic>>.from(presRows)) {
          final p = ChatPresence.fromSupabase(r);
          presenceMap[p.userId] = p;
        }
      } catch (_) {}
    }

    final conversations = <ChatConversation>[];
    for (final entry in peerIdByThread.entries) {
      final tid = entry.key;
      final peerUid = entry.value;
      final meta = peerMeta[peerUid];
      conversations.add(
        ChatConversation(
          threadId: tid,
          peerUserId: peerUid,
          peerName: meta?.name ?? 'CareSpectrum User',
          peerSubtitle: meta?.subtitle ?? 'CareSpectrum Network',
          peerRole: meta?.role ?? (isDoctorPortal ? 'patient' : 'doctor'),
          doctorId: meta?.doctorId,
          appointmentId: meta?.appointmentId,
          lastMessage: latestByThread[tid],
          unreadCount: unreadByThread[tid] ?? 0,
          presence: presenceMap[peerUid],
        ),
      );
    }

    conversations.sort((a, b) {
      if (a.unreadCount != b.unreadCount) {
        return b.unreadCount.compareTo(a.unreadCount);
      }
      final aTime = a.lastMessage?.createdAt;
      final bTime = b.lastMessage?.createdAt;
      if (aTime != null && bTime != null) return bTime.compareTo(aTime);
      if (aTime != null) return -1;
      if (bTime != null) return 1;
      if (a.isOnline != b.isOnline) return a.isOnline ? -1 : 1;
      return a.peerName.compareTo(b.peerName);
    });

    return conversations;
  }
}
