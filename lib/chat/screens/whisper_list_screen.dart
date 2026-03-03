import 'package:flutter/material.dart';
import '../../theme/wow_colors.dart';
import '../../utils/wow_text.dart';
import '../providers/chat_provider.dart';
import '../models/chat_entry.dart';
import 'whisper_chat_screen.dart';

class WhisperListScreen extends StatelessWidget {
  final ChatProvider chatProvider;

  const WhisperListScreen({super.key, required this.chatProvider});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: chatProvider,
      builder: (context, _) {
        final convos = chatProvider.whisperConversations.values.toList()
          ..sort((a, b) {
            final aTime = a.lastMessage?.timestamp ?? DateTime(0);
            final bTime = b.lastMessage?.timestamp ?? DateTime(0);
            return bTime.compareTo(aTime); // newest first
          });

        if (convos.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.chat_bubble_outline,
                    size: 48, color: WowColors.textMuted),
                SizedBox(height: 12),
                Text(
                  'Sin susurros',
                  style: TextStyle(color: WowColors.textMuted, fontSize: 16),
                ),
                SizedBox(height: 4),
                Text(
                  'Los susurros recibidos aparecerán aquí',
                  style: TextStyle(color: WowColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: convos.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (ctx, i) => _ConversationTile(
            conversation: convos[i],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => WhisperChatScreen(
                  playerName: convos[i].playerName,
                  chatProvider: chatProvider,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final WhisperConversation conversation;
  final VoidCallback onTap;

  const _ConversationTile({
    required this.conversation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final last = conversation.lastMessage;
    final hasUnread = conversation.unreadCount > 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: WowColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: hasUnread
                  ? const Color(0xFFFF80FF).withValues(alpha: 0.5)
                  : WowColors.border,
            ),
          ),
          child: Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFFF80FF).withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(Icons.person,
                        color: Color(0xFFFF80FF), size: 22),
                  ),
                  if (hasUnread)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF80FF),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${conversation.unreadCount > 9 ? '9+' : conversation.unreadCount}',
                            style: const TextStyle(
                                color: WowColors.bg,
                                fontSize: 9,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          conversation.playerName,
                          style: TextStyle(
                            color: hasUnread
                                ? const Color(0xFFFF80FF)
                                : Colors.white,
                            fontWeight: hasUnread
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontSize: 15,
                          ),
                        ),
                        const Spacer(),
                        if (last != null)
                          Text(
                            _timeAgo(last.timestamp),
                            style: const TextStyle(
                                color: WowColors.textMuted, fontSize: 11),
                          ),
                      ],
                    ),
                    if (last != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${last.isOutgoing ? 'Tú' : conversation.playerName}: ${WowText.strip(last.message)}',
                        style: TextStyle(
                          color: hasUnread
                              ? const Color(0xFFCC60CC)
                              : WowColors.textMuted,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right,
                  color: WowColors.textMuted, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'ahora';
    if (diff.inHours < 1) return 'hace ${diff.inMinutes}min';
    if (diff.inDays < 1) return 'hace ${diff.inHours}h';
    return 'hace ${diff.inDays}d';
  }
}
