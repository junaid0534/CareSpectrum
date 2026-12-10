import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/chat_service.dart';
import '../../../models/chat_models.dart';
import 'chat_room_screen.dart';
import 'widgets/message_bubble.dart';

/// Shared Messenger-style Inbox listing active contacts & conversations for Patient or Doctor.
class ChatInboxScreen extends StatefulWidget {
  final bool isDoctorPortal;

  const ChatInboxScreen({
    super.key,
    required this.isDoctorPortal,
  });

  @override
  State<ChatInboxScreen> createState() => _ChatInboxScreenState();
}

class _ChatInboxScreenState extends State<ChatInboxScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<ChatConversation> _conversations = [];
  String _activeFilter = 'All'; // 'All', 'Unread', 'Active'
  bool _isLoading = true;
  String? _error;
  StreamSubscription<void>? _triggerSub;
  Timer? _debounceRefresh;

  @override
  void initState() {
    super.initState();
    ChatService.instance.startPresenceLoop();
    _loadConversations();
    _triggerSub = ChatService.instance.streamInboxTriggers().listen((_) {
      _debounceRefresh?.cancel();
      _debounceRefresh = Timer(const Duration(milliseconds: 350), () {
        if (mounted) _loadConversations(silent: true);
      });
    });
  }

  @override
  void dispose() {
    _debounceRefresh?.cancel();
    _triggerSub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadConversations({bool silent = false}) async {
    if (!silent && mounted && _conversations.isEmpty) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final list = await ChatService.instance.fetchConversations(
        isDoctorPortal: widget.isDoctorPortal,
      );
      if (!mounted) return;
      setState(() {
        _conversations = list;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  List<ChatConversation> get _filtered {
    Iterable<ChatConversation> list = _conversations;
    if (_activeFilter == 'Unread') {
      list = list.where((c) => c.unreadCount > 0);
    } else if (_activeFilter == 'Active') {
      list = list.where((c) => c.isOnline);
    }

    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return list.toList();
    return list.where((c) {
      return c.peerName.toLowerCase().contains(q) ||
          c.peerSubtitle.toLowerCase().contains(q) ||
          (c.lastMessage?.content.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<void> _openConversation(ChatConversation convo) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(
          peerUserId: convo.peerUserId,
          peerName: convo.peerName,
          peerSubtitle: convo.peerSubtitle,
          peerRole: convo.peerRole,
        ),
      ),
    );
    if (mounted) _loadConversations(silent: true);
  }

  String _formatListTime(DateTime dt) {
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    if (isToday) return ChatPresence.formatClockTime(dt);

    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = dt.year == yesterday.year &&
        dt.month == yesterday.month &&
        dt.day == yesterday.day;
    if (isYesterday) return 'Yesterday';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    final onlineContacts = _conversations.where((c) => c.isOnline).toList();
    final unreadThreads = _conversations.where((c) => c.unreadCount > 0).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(52),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(22),
              bottomRight: Radius.circular(22),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.isDoctorPortal ? 'Patient Chats' : 'Chats',
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.2,
                            ),
                          ),
                          if (onlineContacts.isNotEmpty) ...[
                            const SizedBox(width: 7),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: AppColors.secondary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${onlineContacts.length} online',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF047857),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    tooltip: 'Refresh chats',
                    onPressed: _loadConversations,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          _buildProfessionalSearchBar(),
          _buildFilterChips(
            totalCount: _conversations.length,
            unreadCount: unreadThreads,
            activeCount: onlineContacts.length,
          ),
          if (_error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Could not load chats: $_error',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadConversations,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadConversations,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        if (_activeFilter == 'All' &&
                            _searchCtrl.text.trim().isEmpty &&
                            onlineContacts.isNotEmpty)
                          _buildActiveStrip(onlineContacts),
                        if (items.isEmpty)
                          _buildEmptyInbox()
                        else
                          Container(
                            margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.border),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: List.generate(items.length, (index) {
                                final isLast = index == items.length - 1;
                                return Column(
                                  children: [
                                    _buildConversationTile(items[index]),
                                    if (!isLast)
                                      Divider(
                                        height: 1,
                                        indent: 64,
                                        endIndent: 14,
                                        color: AppColors.border
                                            .withValues(alpha: 0.65),
                                      ),
                                  ],
                                );
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfessionalSearchBar() {
    final hasText = _searchCtrl.text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: hasText
                ? AppColors.primary.withValues(alpha: 0.45)
                : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            filled: false,
            isDense: true,
            hintText: widget.isDoctorPortal
                ? 'Search patients or messages...'
                : 'Search doctors, specialties or chats...',
            hintStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 14, right: 8),
              child: Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.primary,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 42,
            ),
            suffixIcon: hasText
                ? Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                      icon: Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: AppColors.background,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                : null,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips({
    required int totalCount,
    required int unreadCount,
    required int activeCount,
  }) {
    final filters = [
      ('All', 'All ($totalCount)'),
      ('Unread', unreadCount > 0 ? 'Unread ($unreadCount)' : 'Unread'),
      ('Active', activeCount > 0 ? 'Active Now ($activeCount)' : 'Active Now'),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final key = filters[index].$1;
          final label = filters[index].$2;
          final isSel = _activeFilter == key;

          return InkWell(
            onTap: () => setState(() => _activeFilter = key),
            borderRadius: BorderRadius.circular(18),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              decoration: BoxDecoration(
                color: isSel ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSel ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSel ? FontWeight.w600 : FontWeight.w500,
                    color: isSel ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActiveStrip(List<ChatConversation> online) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 6, 16, 6),
          child: Text(
            'ACTIVE NOW',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: AppColors.textMuted,
            ),
          ),
        ),
        SizedBox(
          height: 70,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
            itemCount: online.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, index) {
              final c = online[index];
              final shortName = c.peerName
                  .replaceFirst(RegExp(r'^Dr\.\s*', caseSensitive: false), '')
                  .split(' ')
                  .first;
              return InkWell(
                onTap: () => _openConversation(c),
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 52,
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(1.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.secondary.withValues(alpha: 0.65),
                                width: 1.5,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 19,
                              backgroundColor: AppColors.primaryLight,
                              child: Text(
                                c.initials,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 11,
                              height: 11,
                              decoration: BoxDecoration(
                                color: AppColors.secondary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.background,
                                  width: 1.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        shortName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _buildConversationTile(ChatConversation c) {
    final myUid = ChatService.instance.currentUserId ?? '';
    final last = c.lastMessage;
    final sentByMe = last != null && last.senderId == myUid;
    final hasUnread = c.unreadCount > 0;

    final String preview;
    if (c.isPeerTyping) {
      preview = 'typing...';
    } else if (last == null) {
      preview = c.peerSubtitle.isNotEmpty
          ? c.peerSubtitle
          : 'Tap to start chatting';
    } else if (last.isDeleted) {
      preview = 'This message was deleted';
    } else if (last.isImage) {
      preview = 'Photo';
    } else if (last.isAudio) {
      preview = 'Voice message';
    } else {
      preview = last.content;
    }

    return Material(
      color: hasUnread
          ? AppColors.primaryLight.withValues(alpha: 0.28)
          : Colors.transparent,
      child: InkWell(
        onTap: () => _openConversation(c),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: c.isOnline
                            ? [AppColors.primaryLight, const Color(0xFFBAE6FD)]
                            : [const Color(0xFFF1F5F9), const Color(0xFFE2E8F0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        c.initials,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: c.isOnline
                              ? AppColors.primaryDark
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  if (c.isOnline)
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 11.5,
                        height: 11.5,
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.surface, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            c.peerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight:
                                  hasUnread ? FontWeight.w700 : FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          last != null
                              ? _formatListTime(last.createdAt)
                              : (c.isOnline ? 'Active' : ''),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight:
                                hasUnread ? FontWeight.w700 : FontWeight.w500,
                            color: hasUnread
                                ? AppColors.primary
                                : (c.isOnline
                                    ? AppColors.secondary
                                    : AppColors.textMuted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (last != null &&
                            sentByMe &&
                            !c.isPeerTyping &&
                            !last.isDeleted) ...[
                          ChatTickIcon(status: last.status),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontStyle: (last?.isDeleted ?? false)
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                              fontWeight: (c.isPeerTyping || hasUnread)
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: c.isPeerTyping
                                  ? AppColors.secondary
                                  : (hasUnread
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary),
                            ),
                          ),
                        ),
                        if (hasUnread) ...[
                          const SizedBox(width: 6),
                          Container(
                            constraints: const BoxConstraints(minWidth: 18),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5.5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Text(
                                c.unreadCount > 99
                                    ? '99+'
                                    : '${c.unreadCount}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyInbox() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 72),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 30,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _searchCtrl.text.trim().isNotEmpty
                ? 'No Matching Chats'
                : 'No Conversations Yet',
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _searchCtrl.text.trim().isNotEmpty
                ? 'Try searching with a different name or keyword.'
                : (widget.isDoctorPortal
                    ? 'Booked patients will appear here so you can chat in real time.'
                    : 'Verified doctors and your booked consultations will appear here.'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
