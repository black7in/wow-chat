import 'package:flutter/material.dart';
import 'package:dart_wotlk_client/worldserver.dart';
import '../../theme/wow_colors.dart';
import '../providers/chat_provider.dart';
import '../widgets/chat_message_tile.dart';
import '../widgets/chat_input_bar.dart';

class ZoneChatScreen extends StatelessWidget {
  final ChatProvider chatProvider;

  const ZoneChatScreen({super.key, required this.chatProvider});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListenableBuilder(
            listenable: chatProvider,
            builder: (context, _) {
              final messages = chatProvider.zoneMessages;
              if (messages.isEmpty) {
                return const Center(
                  child: Text(
                    'Sin mensajes aún',
                    style: TextStyle(color: WowColors.textMuted),
                  ),
                );
              }
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: messages.length,
                itemBuilder: (ctx, i) {
                  final entry = messages[messages.length - 1 - i];
                  return ChatMessageTile(entry: entry);
                },
              );
            },
          ),
        ),
        ChatInputBar.zone(
          onSend: (type, message) async {
            switch (type) {
              case ChatMsg.say:
                await chatProvider.sendSay(message);
              case ChatMsg.yell:
                await chatProvider.sendYell(message);
              case ChatMsg.emote:
                await chatProvider.sendEmote(message);
              default:
                await chatProvider.sendSay(message);
            }
          },
        ),
      ],
    );
  }
}
