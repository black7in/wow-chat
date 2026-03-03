import 'package:flutter/material.dart';
import 'package:dart_wotlk_client/worldserver.dart';
import '../theme/wow_colors.dart';
import '../chat/models/chat_entry.dart';
import '../chat/providers/chat_provider.dart';
import '../chat/screens/chat_shell.dart';
import '../utils/wow_assets.dart';

class CharacterSelectScreen extends StatefulWidget {
  final List<CharacterData> characters;
  final WorldClient worldClient;
  final String realmName;

  const CharacterSelectScreen({
    super.key,
    required this.characters,
    required this.worldClient,
    required this.realmName,
  });

  @override
  State<CharacterSelectScreen> createState() => _CharacterSelectScreenState();
}

class _CharacterSelectScreenState extends State<CharacterSelectScreen> {
  int? _enteringGuid;

  Future<void> _enterWorld(CharacterData char) async {
    if (_enteringGuid != null) return;
    setState(() => _enteringGuid = char.guid);

    // Subscribe to early events (MOTD, guild roster) emitted during loginToWorld
    final earlyZone = <ChatEntry>[];
    final earlyGuild = <ChatEntry>[];
    List<GuildMemberInfo> earlyMembers = [];

    final earlySub = widget.worldClient.events.listen((event) {
      if (event is MotdEvent) {
        for (final line in event.lines) {
          earlyZone.add(ChatEntry.motd(line));
        }
      } else if (event is GuildEvent) {
        earlyGuild.add(ChatEntry.system(event.message));
      } else if (event is GuildRosterUpdatedEvent) {
        earlyMembers = event.members;
      }
    });

    try {
      final result = await widget.worldClient.loginToWorld(
        characterGuid: char.guid,
      );

      // CRÍTICO: iniciar keepSessionAlive sincrónicamente antes de cualquier
      // await, para que no haya gap entre el fin de loginToWorld y el nuevo
      // listener del socket (evita desincronización ARC4).
      // Guardamos el future para poder propagar errores al ChatProvider.
      final keepAliveFuture = widget.worldClient.keepSessionAlive();

      earlySub.cancel(); // sin await — no necesitamos esperar
      if (!mounted) return;

      if (result.success) {
        final chatProvider = ChatProvider(
          worldClient: widget.worldClient,
          myCharacterName: char.name,
          initialZoneMessages: earlyZone,
          initialGuildMessages: earlyGuild,
          initialGuildMembers: earlyMembers,
        );

        // Si keepSessionAlive falla (error silencioso), notificar al provider
        // para que muestre el diálogo de "Conexión perdida".
        keepAliveFuture.catchError((_) => chatProvider.handleSessionError());

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ChatShell(
              chatProvider: chatProvider,
              characterName: char.name,
              realmName: widget.realmName,
              classId: char.classId,
              race: char.race,
              gender: char.gender,
            ),
          ),
        );
      } else {
        _showError('No se pudo entrar al mundo: ${result.message}');
      }
    } catch (e) {
      earlySub.cancel();
      if (mounted) _showError('Error al entrar al mundo: $e');
    } finally {
      if (mounted) setState(() => _enteringGuid = null);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: WowColors.errorBorder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WowColors.bg,
      appBar: AppBar(
        backgroundColor: WowColors.surface,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SELECCIONAR PERSONAJE',
              style: TextStyle(
                color: WowColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            Text(
              widget.realmName,
              style: const TextStyle(color: WowColors.textMuted, fontSize: 11),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: WowColors.primary),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: WowColors.border),
        ),
      ),
      body: widget.characters.isEmpty
          ? _buildEmpty()
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: widget.characters.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (_, i) =>
                  _buildCharCard(widget.characters[i]),
            ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.person_off_outlined, size: 48, color: WowColors.textMuted),
          SizedBox(height: 12),
          Text(
            'No hay personajes en este reino',
            style: TextStyle(color: WowColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildCharCard(CharacterData char) {
    final classColor = WowColors.classColor(char.classId);
    final isEntering = _enteringGuid == char.guid;
    final isDisabled = _enteringGuid != null && !isEntering;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: isDisabled ? 0.5 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          color: WowColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isEntering ? WowColors.primary : WowColors.border,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: isDisabled ? null : () => _enterWorld(char),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _buildAvatar(char, classColor),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          char.name,
                          style: TextStyle(
                            color: classColor,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${char.raceName}  •  ${char.className}',
                          style: const TextStyle(
                            color: WowColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isEntering)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WowColors.primary,
                      ),
                    )
                  else
                    const Icon(Icons.chevron_right,
                        color: WowColors.textMuted, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(CharacterData char, Color classColor) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CharacterAvatar(
          classId: char.classId,
          race: char.race,
          gender: char.gender,
          size: 52,
          fallbackName: char.name,
        ),
        // Badge de nivel en la esquina inferior derecha
        Positioned(
          bottom: -4,
          right: -4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: classColor.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: WowColors.bg, width: 1.5),
            ),
            child: Text(
              '${char.level}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                height: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
