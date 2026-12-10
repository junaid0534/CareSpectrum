import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../models/chat_models.dart';
import 'voice_note_player.dart';

/// Shared single / double / blue tick indicator for both chat bubbles and inbox previews.
class ChatTickIcon extends StatelessWidget {
  final String status; // 'sent', 'delivered', 'read'
  final bool onBlueBubble;

  const ChatTickIcon({
    super.key,
    required this.status,
    this.onBlueBubble = false,
  });

  @override
  Widget build(BuildContext context) {
    final isRead = status == 'read';
    final isDelivered = status == 'delivered' || isRead;

    if (onBlueBubble) {
      if (isRead) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.done_all_rounded,
            size: 12.5,
            color: AppColors.primary,
          ),
        );
      }
      return Icon(
        isDelivered ? Icons.done_all_rounded : Icons.check_rounded,
        size: 13.5,
        color: Colors.white.withValues(alpha: 0.78),
      );
    }

    return Icon(
      isDelivered ? Icons.done_all_rounded : Icons.check_rounded,
      size: 15,
      color: isRead ? AppColors.primary : AppColors.textMuted,
    );
  }
}

/// Messenger-style grouped message bubble supporting text, photos, voice notes & read receipts.
class MessengerBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final VoidCallback? onLongPress;
  final VoidCallback? onDelete;

  const MessengerBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    this.onLongPress,
    this.onDelete,
  });

  void _openFullImage(BuildContext context, String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (viewerCtx) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            elevation: 0,
            actions: [
              if (isMe && onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  tooltip: 'Delete photo',
                  onPressed: () {
                    Navigator.pop(viewerCtx);
                    onDelete!();
                  },
                ),
            ],
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.7,
              maxScale: 4.0,
              child: Image.network(url, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxBubbleWidth = MediaQuery.of(context).size.width * 0.72;
    final topRadius = isFirstInGroup ? 17.0 : 5.0;
    final bottomRadius = isLastInGroup ? 17.0 : 5.0;

    final BorderRadius radius = isMe
        ? BorderRadius.only(
            topLeft: const Radius.circular(17),
            bottomLeft: const Radius.circular(17),
            topRight: Radius.circular(topRadius),
            bottomRight: Radius.circular(isLastInGroup ? 4 : bottomRadius),
          )
        : BorderRadius.only(
            topRight: const Radius.circular(17),
            bottomRight: const Radius.circular(17),
            topLeft: Radius.circular(topRadius),
            bottomLeft: Radius.circular(isLastInGroup ? 4 : bottomRadius),
          );

    final isPhotoBubble = message.isImage && !message.isDeleted;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(
          top: isFirstInGroup ? 6 : 2,
          bottom: isLastInGroup ? 3 : 1,
        ),
        child: GestureDetector(
          onLongPress: onLongPress,
          onSecondaryTap: onLongPress,
          child: Container(
            constraints: BoxConstraints(maxWidth: maxBubbleWidth),
            padding: isPhotoBubble
                ? const EdgeInsets.all(4)
                : const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
            decoration: BoxDecoration(
              gradient: (isMe && !message.isDeleted)
                  ? const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: message.isDeleted
                  ? AppColors.surface
                  : (isMe ? null : AppColors.surface),
              borderRadius: radius,
              border: (!isMe || message.isDeleted)
                  ? Border.all(
                      color: AppColors.border.withValues(alpha: 0.85),
                    )
                  : null,
              boxShadow: [
                BoxShadow(
                  color: (isMe && !message.isDeleted)
                      ? AppColors.primary.withValues(alpha: 0.14)
                      : Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IntrinsicWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.isDeleted)
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.block_rounded,
                          size: 13,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'This message was deleted',
                            style: TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    )
                  else if (message.isImage)
                    _buildImageContent(context)
                  else if (message.isAudio)
                    VoiceNotePlayer(
                      url: message.mediaUrl!,
                      durationMs: message.mediaDurationMs,
                      isMe: isMe,
                    )
                  else
                    Text(
                      message.content,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.32,
                        color: isMe ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  Padding(
                    padding: isPhotoBubble
                        ? const EdgeInsets.fromLTRB(6, 4, 6, 2)
                        : const EdgeInsets.only(top: 3),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            ChatPresence.formatClockTime(message.createdAt),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                              color: (isMe && !message.isDeleted)
                                  ? Colors.white.withValues(alpha: 0.8)
                                  : AppColors.textMuted,
                            ),
                          ),
                          if (message.isEdited &&
                              !message.isDeleted &&
                              message.mediaType == 'text') ...[
                            Text(
                              ' • edited',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w500,
                                color: isMe
                                    ? Colors.white.withValues(alpha: 0.82)
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                          if (isMe && !message.isDeleted) ...[
                            const SizedBox(width: 5),
                            ChatTickIcon(
                              status: message.status,
                              onBlueBubble: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageContent(BuildContext context) {
    final url = message.mediaUrl!;
    return GestureDetector(
      onTap: () => _openFullImage(context, url),
      onLongPress: onLongPress,
      onSecondaryTap: onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(
            maxHeight: 240,
            minWidth: 160,
          ),
          color: AppColors.background,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            loadingBuilder: (ctx, child, progress) {
              if (progress == null) return child;
              return const SizedBox(
                width: 190,
                height: 160,
                child: Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            },
            errorBuilder: (ctx, _, __) => const SizedBox(
              width: 190,
              height: 120,
              child: Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  size: 28,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated 3-dot Messenger typing bubble shown when the peer is actively typing.
class TypingIndicatorBubble extends StatefulWidget {
  const TypingIndicatorBubble({super.key});

  @override
  State<TypingIndicatorBubble> createState() => _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 6, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
          ),
          border: Border.all(color: AppColors.border),
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final phase = (_controller.value + (i * 0.22)) % 1.0;
                final bounce = phase < 0.5 ? phase * 2 : (1.0 - phase) * 2;
                return Container(
                  margin: EdgeInsets.only(right: i == 2 ? 0 : 4),
                  width: 7,
                  height: 7,
                  transform: Matrix4.translationValues(0, -3.5 * bounce, 0),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.45 + 0.5 * bounce),
                    shape: BoxShape.circle,
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}
