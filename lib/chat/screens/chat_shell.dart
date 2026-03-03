import 'package:flutter/material.dart';
import '../../theme/wow_colors.dart';
import '../../utils/wow_assets.dart';
import '../providers/chat_provider.dart';
import 'zone_chat_screen.dart';
import 'guild_chat_screen.dart';
import 'whisper_list_screen.dart';
import 'who_screen.dart';

class ChatShell extends StatefulWidget {
  final ChatProvider chatProvider;
  final String characterName;
  final String realmName;
  final int classId;
  final int race;
  final int gender;

  const ChatShell({
    super.key,
    required this.chatProvider,
    required this.characterName,
    required this.realmName,
    required this.classId,
    required this.race,
    required this.gender,
  });

  @override
  State<ChatShell> createState() => _ChatShellState();
}

class _ChatShellState extends State<ChatShell> {
  int _selectedIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      ZoneChatScreen(chatProvider: widget.chatProvider),
      GuildChatScreen(chatProvider: widget.chatProvider),
      WhisperListScreen(chatProvider: widget.chatProvider),
    ];
    widget.chatProvider.addListener(_onChatUpdate);
  }

  @override
  void dispose() {
    widget.chatProvider.removeListener(_onChatUpdate);
    super.dispose();
  }

  void _onChatUpdate() {
    // Detectar desconexión y volver a la pantalla de personajes
    if (widget.chatProvider.isDisconnected && mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          backgroundColor: WowColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          title: const Text('Conexión perdida',
              style: TextStyle(color: WowColors.primary)),
          content: const Text(
            'Se perdió la conexión con el servidor. '
            'Vuelve a seleccionar tu personaje para reconectar.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // cierra el diálogo
                Navigator.of(context).pop(); // vuelve a CharacterSelectScreen
              },
              child: const Text('Aceptar',
                  style: TextStyle(color: WowColors.primary)),
            ),
          ],
        ),
      );
      return;
    }

    widget.chatProvider.clearPendingWhisper();
    // Refresh badge counts
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WowColors.bg,
      appBar: AppBar(
        backgroundColor: WowColors.surface,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            CharacterAvatar(
              classId: widget.classId,
              race: widget.race,
              gender: widget.gender,
              size: 36,
              fallbackName: widget.characterName,
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.characterName,
                  style: const TextStyle(
                    color: WowColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.realmName,
                  style: const TextStyle(
                      color: WowColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.people, color: WowColors.primary),
            tooltip: '/who',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => WhoScreen(
                  worldClient: widget.chatProvider.worldClient,
                  chatProvider: widget.chatProvider,
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: WowColors.border),
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: WowColors.border)),
        ),
        child: BottomNavigationBar(
          backgroundColor: WowColors.surface,
          selectedItemColor: WowColors.primary,
          unselectedItemColor: WowColors.textMuted,
          currentIndex: _selectedIndex,
          onTap: (i) {
            setState(() => _selectedIndex = i);
            if (i == 1) widget.chatProvider.markGuildRead();
          },
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.public),
              label: 'Global',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: widget.chatProvider.guildUnread > 0,
                label: Text('${widget.chatProvider.guildUnread}'),
                child: const Icon(Icons.shield),
              ),
              label: 'Hermandad',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: widget.chatProvider.totalWhisperUnread > 0,
                label: Text('${widget.chatProvider.totalWhisperUnread}'),
                child: const Icon(Icons.chat_bubble_outline),
              ),
              label: 'Susurros',
            ),
          ],
        ),
      ),
    );
  }
}
