import 'package:flutter/material.dart';
import 'package:dart_wotlk_client/worldserver.dart';
import '../../theme/wow_colors.dart';
import '../providers/chat_provider.dart';
import '../widgets/chat_message_tile.dart';
import '../widgets/chat_input_bar.dart';

class GuildChatScreen extends StatelessWidget {
  final ChatProvider chatProvider;

  const GuildChatScreen({super.key, required this.chatProvider});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: WowColors.surface,
            child: const TabBar(
              indicatorColor: WowColors.primary,
              labelColor: WowColors.primary,
              unselectedLabelColor: WowColors.textMuted,
              tabs: [
                Tab(text: 'Chat'),
                Tab(text: 'Miembros'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _GuildChatTab(chatProvider: chatProvider),
                _GuildMembersTab(chatProvider: chatProvider),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuildChatTab extends StatelessWidget {
  final ChatProvider chatProvider;

  const _GuildChatTab({required this.chatProvider});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListenableBuilder(
            listenable: chatProvider,
            builder: (context, _) {
              final messages = chatProvider.guildMessages;
              if (messages.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.shield_outlined,
                          size: 40, color: WowColors.textMuted),
                      SizedBox(height: 8),
                      Text(
                        'Sin mensajes de hermandad',
                        style: TextStyle(color: WowColors.textMuted),
                      ),
                    ],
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
        ChatInputBar.simple(
          type: ChatMsg.guild,
          hint: 'Mensaje de hermandad...',
          onSend: (_, message) => chatProvider.sendGuild(message),
        ),
      ],
    );
  }
}

class _GuildMembersTab extends StatefulWidget {
  final ChatProvider chatProvider;

  const _GuildMembersTab({required this.chatProvider});

  @override
  State<_GuildMembersTab> createState() => _GuildMembersTabState();
}

class _GuildMembersTabState extends State<_GuildMembersTab> {
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await widget.chatProvider.refreshGuildRoster();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.chatProvider,
      builder: (context, _) {
        final members = widget.chatProvider.guildMembers;

        final online = members.where((m) => m.online).toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        final offline = members.where((m) => !m.online).toList()
          ..sort((a, b) => a.name.compareTo(b.name));

        return Column(
          children: [
            // Barra de acción
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: WowColors.border)),
              ),
              child: Row(
                children: [
                  Text(
                    '${members.length} miembro${members.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                        color: WowColors.textMuted, fontSize: 12),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: _refreshing
                        ? const Padding(
                            padding: EdgeInsets.all(4),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: WowColors.primary,
                            ),
                          )
                        : IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.refresh,
                                color: WowColors.primary, size: 20),
                            tooltip: 'Actualizar lista',
                            onPressed: _refresh,
                          ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: members.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.people_outline,
                              size: 40, color: WowColors.textMuted),
                          SizedBox(height: 8),
                          Text(
                            'Sin miembros en la hermandad',
                            style: TextStyle(color: WowColors.textMuted),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: [
                        _SectionHeader(
                            label: 'En línea (${online.length})',
                            color: Colors.greenAccent),
                        ...online.map((m) => _MemberTile(member: m)),
                        if (offline.isNotEmpty) ...[
                          _SectionHeader(
                              label: 'Desconectados (${offline.length})',
                              color: WowColors.textMuted),
                          ...offline.map((m) => _MemberTile(member: m)),
                        ],
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final Color color;

  const _SectionHeader({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  final GuildMemberInfo member;

  const _MemberTile({required this.member});

  @override
  Widget build(BuildContext context) {
    final classColor = WowColors.classColor(member.classId);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: member.online ? Colors.greenAccent : Colors.grey,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              member.name,
              style: TextStyle(
                color: classColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            'Niv ${member.level}',
            style: const TextStyle(color: WowColors.textMuted, fontSize: 12),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: Text(
              member.className,
              style: TextStyle(color: classColor.withValues(alpha: 0.7), fontSize: 11),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
