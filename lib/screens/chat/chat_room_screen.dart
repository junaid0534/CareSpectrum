import 'dart:async';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../../../core/app_colors.dart';
import '../../../core/chat_service.dart';
import '../../../models/chat_models.dart';
import 'widgets/message_bubble.dart';

/// Messenger-style real-time 1-to-1 chat room with text, photo, and voice messages.
class ChatRoomScreen extends StatefulWidget {
  final String peerUserId;
  final String peerName;
  final String peerSubtitle;
  final String peerRole; // 'doctor' or 'patient'

  const ChatRoomScreen({
    super.key,
    required this.peerUserId,
    required this.peerName,
    this.peerSubtitle = '',
    this.peerRole = 'doctor',
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final AudioRecorder _recorder = AudioRecorder();

  late final String _myUid;
  late final String _threadId;

  List<ChatMessage> _messages = [];
  ChatPresence? _peerPresence;
  bool _isLoading = true;
  bool _isSending = false;
  bool _isUploadingMedia = false;
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  ChatMessage? _editingMessage;
  String? _loadError;

  StreamSubscription<List<ChatMessage>>? _msgSub;
  StreamSubscription<ChatPresence?>? _presSub;

  @override
  void initState() {
    super.initState();
    _myUid = ChatService.instance.currentUserId ?? '';
    _threadId = ChatService.buildThreadId(_myUid, widget.peerUserId);
    ChatService.instance.startPresenceLoop();
    _initStreams();
  }

  void _initStreams() {
    _loadInitialMessages();
    _msgSub = ChatService.instance.streamThreadMessages(_threadId).listen(
      (rows) {
        if (!mounted) return;
        final hasUnread = rows.any(
          (m) => m.receiverId == _myUid && m.status != 'read',
        );
        if (hasUnread) {
          ChatService.instance.markThreadAsRead(_threadId);
        }
        setState(() {
          _messages = rows;
          _isLoading = false;
          _loadError = null;
        });
        _scrollToBottom();
      },
      onError: (e) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          if (_messages.isEmpty) _loadError = e.toString();
        });
      },
    );

    _presSub = ChatService.instance.streamUserPresence(widget.peerUserId).listen(
      (presence) {
        if (!mounted) return;
        setState(() => _peerPresence = presence);
        if (presence?.isTypingIn(_threadId) == true) {
          _scrollToBottom();
        }
      },
      onError: (_) {},
    );
  }

  Future<void> _loadInitialMessages() async {
    try {
      final rows = await ChatService.instance.fetchThreadMessages(_threadId);
      if (!mounted) return;
      await ChatService.instance.markThreadAsRead(_threadId);
      setState(() {
        _messages = rows;
        _isLoading = false;
        _loadError = null;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = e.toString();
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recorder.dispose();
    ChatService.instance.clearTyping();
    _msgSub?.cancel();
    _presSub?.cancel();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _initials() {
    final clean = widget.peerName
        .replaceFirst(RegExp(r'^Dr\.\s*', caseSensitive: false), '');
    final parts =
        clean.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return (clean.length >= 2 ? clean.substring(0, 2) : clean).toUpperCase();
  }

  Future<void> _handleSendOrSaveEdit() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    try {
      if (_editingMessage != null) {
        final target = _editingMessage!;
        _inputCtrl.clear();
        setState(() => _editingMessage = null);
        await ChatService.instance.editMessage(
          messageId: target.id,
          newContent: text,
        );
      } else {
        _inputCtrl.clear();
        await ChatService.instance.sendMessage(
          threadId: _threadId,
          receiverId: widget.peerUserId,
          content: text,
        );
      }
      _scrollToBottom();
    } catch (e) {
      _showError('Could not send message: $e');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _pickAndSendImage() async {
    if (_isUploadingMedia || _isSending || _isRecording) return;
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Select Image',
        type: FileType.image,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        _showError('Could not read the selected image.');
        return;
      }

      if (!mounted) return;
      setState(() => _isUploadingMedia = true);

      await ChatService.instance.sendMediaMessage(
        threadId: _threadId,
        receiverId: widget.peerUserId,
        mediaType: 'image',
        bytes: bytes,
        fileName: picked.name,
      );
      _scrollToBottom();
    } catch (e) {
      _showError('Image send failed: $e');
    } finally {
      if (mounted) setState(() => _isUploadingMedia = false);
    }
  }

  Future<void> _startVoiceRecording() async {
    if (_isUploadingMedia || _isSending || _isRecording) return;
    try {
      final hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        _showError('Microphone permission is required to record voice notes.');
        return;
      }

      String recordPath = 'voice_note.webm';
      RecordConfig config = const RecordConfig();
      if (!kIsWeb) {
        final dir = await getTemporaryDirectory();
        recordPath =
            '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
        config = const RecordConfig(encoder: AudioEncoder.aacLc);
      }

      await _recorder.start(config, path: recordPath);
      if (!mounted) return;

      _recordTimer?.cancel();
      setState(() {
        _isRecording = true;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _recordSeconds += 1);
      });
    } catch (e) {
      _showError('Could not start voice recording: $e');
    }
  }

  Future<void> _cancelVoiceRecording() async {
    _recordTimer?.cancel();
    _recordTimer = null;
    try {
      await _recorder.cancel();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });
    }
  }

  Future<void> _stopAndSendVoiceNote() async {
    _recordTimer?.cancel();
    _recordTimer = null;
    final durationMs = (_recordSeconds < 1 ? 1 : _recordSeconds) * 1000;

    setState(() {
      _isRecording = false;
      _isUploadingMedia = true;
    });

    try {
      final recordedPath = await _recorder.stop();
      if (recordedPath == null || recordedPath.isEmpty) {
        throw Exception('No audio captured.');
      }

      final bytes = await XFile(recordedPath).readAsBytes();
      if (bytes.isEmpty) {
        throw Exception('Empty voice note.');
      }

      final fileName = kIsWeb
          ? 'voice_${DateTime.now().millisecondsSinceEpoch}.webm'
          : 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await ChatService.instance.sendMediaMessage(
        threadId: _threadId,
        receiverId: widget.peerUserId,
        mediaType: 'audio',
        bytes: bytes,
        fileName: fileName,
        durationMs: durationMs,
      );
      _scrollToBottom();
    } catch (e) {
      _showError('Voice note failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingMedia = false;
          _recordSeconds = 0;
        });
      }
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _deleteMessageWithFeedback(ChatMessage msg) async {
    try {
      setState(() {
        final idx = _messages.indexWhere((m) => m.id == msg.id);
        if (idx != -1) {
          _messages[idx] = msg.copyWith(
            isDeleted: true,
            content: 'This message was deleted',
            mediaType: 'text',
            mediaUrl: null,
          );
        }
      });
      await ChatService.instance.deleteMessage(msg.id);
    } catch (e) {
      _showError('Could not delete: $e');
    }
  }

  void _showMessageActions(ChatMessage msg) {
    if (msg.isDeleted) return;
    final isMe = msg.senderId == _myUid;
    final isText = msg.mediaType == 'text';
    if (!isText && !isMe) return;

    final deleteLabel = msg.isImage
        ? 'Delete Photo'
        : (msg.isAudio ? 'Delete Voice Note' : 'Delete Message');

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              if (isText)
                ListTile(
                  leading:
                      const Icon(Icons.copy_rounded, color: AppColors.primary),
                  title: const Text('Copy Message'),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: msg.content));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Copied to clipboard'),
                        behavior: SnackBarBehavior.floating,
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              if (isMe && isText)
                ListTile(
                  leading: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Edit Message'),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _editingMessage = msg;
                      _inputCtrl.text = msg.content;
                      _inputCtrl.selection = TextSelection.fromPosition(
                        TextPosition(offset: _inputCtrl.text.length),
                      );
                    });
                    _focusNode.requestFocus();
                  },
                ),
              if (isMe)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                  title: Text(
                    deleteLabel,
                    style: const TextStyle(color: AppColors.error),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _deleteMessageWithFeedback(msg);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _dateLabel(DateTime dt) {
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    if (isToday) return 'Today';
    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = dt.year == yesterday.year &&
        dt.month == yesterday.month &&
        dt.day == yesterday.day;
    if (isYesterday) return 'Yesterday';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]}, ${dt.year}';
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatRecordingClock(int totalSecs) {
    final mins = (totalSecs ~/ 60).toString();
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final isPeerOnline = _peerPresence?.isActivelyOnline ?? false;
    final isPeerTyping = _peerPresence?.isTypingIn(_threadId) ?? false;
    final statusText = _peerPresence != null
        ? _peerPresence!.formattedStatus(currentThreadId: _threadId)
        : (widget.peerSubtitle.isNotEmpty ? widget.peerSubtitle : 'Offline');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(62),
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
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isPeerOnline
                                ? [
                                    AppColors.primaryLight,
                                    const Color(0xFFBAE6FD),
                                  ]
                                : [
                                    const Color(0xFFF1F5F9),
                                    const Color(0xFFE2E8F0),
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            _initials(),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: isPeerOnline
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      if (isPeerOnline)
                        Positioned(
                          right: -1,
                          bottom: -1,
                          child: Container(
                            width: 12.5,
                            height: 12.5,
                            decoration: BoxDecoration(
                              color: AppColors.secondary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.surface,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.peerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          statusText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: (isPeerTyping || isPeerOnline)
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: (isPeerTyping || isPeerOnline)
                                ? AppColors.secondary
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isUploadingMedia)
                    const Padding(
                      padding: EdgeInsets.only(right: 14),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (_loadError != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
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
                      'Chat sync issue: $_loadError',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadInitialMessages,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty && !isPeerTyping
                    ? _buildEmptyChatState()
                    : ListView.builder(
                        controller: _scrollCtrl,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                        itemCount: _messages.length + (isPeerTyping ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (isPeerTyping && index == _messages.length) {
                            return const TypingIndicatorBubble();
                          }

                          final msg = _messages[index];
                          final isMe = msg.senderId == _myUid;
                          final showDateHeader = index == 0 ||
                              !_isSameDay(
                                _messages[index - 1].createdAt,
                                msg.createdAt,
                              );
                          final isFirstInGroup = showDateHeader ||
                              _messages[index - 1].senderId != msg.senderId;
                          final isLastInGroup =
                              index == _messages.length - 1 ||
                                  _messages[index + 1].senderId != msg.senderId ||
                                  !_isSameDay(
                                    msg.createdAt,
                                    _messages[index + 1].createdAt,
                                  );

                          return Column(
                            children: [
                              if (showDateHeader)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.border
                                            .withValues(alpha: 0.7),
                                      ),
                                    ),
                                    child: Text(
                                      _dateLabel(msg.createdAt),
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              MessengerBubble(
                                message: msg,
                                isMe: isMe,
                                isFirstInGroup: isFirstInGroup,
                                isLastInGroup: isLastInGroup,
                                onLongPress: () => _showMessageActions(msg),
                                onDelete: isMe
                                    ? () => _deleteMessageWithFeedback(msg)
                                    : null,
                              ),
                            ],
                          );
                        },
                      ),
          ),
          _buildInputComposer(),
        ],
      ),
    );
  }

  Widget _buildEmptyChatState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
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
              child: Center(
                child: Text(
                  _initials(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.peerName,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (widget.peerSubtitle.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                widget.peerSubtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Text(
              'Send a message, photo, or voice note to begin.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputComposer() {
    final hasText = _inputCtrl.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_editingMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.edit_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Editing message',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            _editingMessage!.content,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _editingMessage = null;
                          _inputCtrl.clear();
                        });
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
            if (_isRecording)
              Row(
                children: [
                  InkWell(
                    onTap: _cancelVoiceRecording,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEF2F2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.fiber_manual_record_rounded,
                            size: 11,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'Recording ${_formatRecordingClock(_recordSeconds)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF991B1B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _stopAndSendVoiceNote,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppColors.secondary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.send_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  if (_editingMessage == null) ...[
                    _CompactComposerIcon(
                      icon: Icons.image_outlined,
                      tooltip: 'Send photo',
                      onTap: _isUploadingMedia ? null : _pickAndSendImage,
                    ),
                    const SizedBox(width: 4),
                    _CompactComposerIcon(
                      icon: Icons.mic_none_rounded,
                      tooltip: 'Voice note',
                      onTap: _isUploadingMedia ? null : _startVoiceRecording,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 38),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: TextField(
                        controller: _inputCtrl,
                        focusNode: _focusNode,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 1,
                        maxLines: 4,
                        onChanged: (val) {
                          setState(() {});
                          if (val.trim().isNotEmpty && _editingMessage == null) {
                            ChatService.instance.notifyTyping(_threadId);
                          } else if (val.trim().isEmpty) {
                            ChatService.instance.clearTyping();
                          }
                        },
                        onSubmitted: (_) => _handleSendOrSaveEdit(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          filled: false,
                          isDense: true,
                          hintText: _editingMessage != null
                              ? 'Update message...'
                              : 'Type a message...',
                          hintStyle: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: (_isSending || !hasText)
                        ? null
                        : _handleSendOrSaveEdit,
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.primaryDark,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(
                              alpha: hasText ? 0.34 : 0.2,
                            ),
                            blurRadius: hasText ? 8 : 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: _isSending
                          ? const Padding(
                              padding: EdgeInsets.all(10),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              _editingMessage != null
                                  ? Icons.check_rounded
                                  : Icons.send_rounded,
                              size: 17,
                              color: Colors.white,
                            ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _CompactComposerIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  const _CompactComposerIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 18,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
