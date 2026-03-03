import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dart_wotlk_client/worldserver.dart';
import '../../theme/wow_colors.dart';
import '../../utils/wow_assets.dart';
import '../providers/chat_provider.dart';
import 'whisper_chat_screen.dart';

class WhoScreen extends StatefulWidget {
  final WorldClient worldClient;
  final ChatProvider chatProvider;

  const WhoScreen({
    super.key,
    required this.worldClient,
    required this.chatProvider,
  });

  @override
  State<WhoScreen> createState() => _WhoScreenState();
}

class _WhoScreenState extends State<WhoScreen> {
  final _nameCtrl = TextEditingController();
  final _guildCtrl = TextEditingController();
  final _minCtrl = TextEditingController();
  final _maxCtrl = TextEditingController();

  bool _loading = false;
  bool _hasSearched = false;
  List<WhoPlayerInfo> _results = [];
  int _totalCount = 0;
  StreamSubscription<WowEvent>? _eventSub;

  @override
  void initState() {
    super.initState();
    // Captura el totalCount real del WhoResponseEvent
    _eventSub = widget.worldClient.events.listen((event) {
      if (event is WhoResponseEvent && mounted) {
        setState(() => _totalCount = event.totalCount);
      }
    });
    _search(); // carga inicial: todos los jugadores
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    _nameCtrl.dispose();
    _guildCtrl.dispose();
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_loading) return;
    setState(() => _loading = true);

    try {
      final name = _nameCtrl.text.trim();
      final guild = _guildCtrl.text.trim();
      final minLevel = int.tryParse(_minCtrl.text.trim());
      final maxLevel = int.tryParse(_maxCtrl.text.trim());

      final results = await widget.worldClient.who(
        name: name.isNotEmpty ? name : null,
        guild: guild.isNotEmpty ? guild : null,
        minLevel: (minLevel != null && maxLevel != null) ? minLevel : null,
        maxLevel: (minLevel != null && maxLevel != null) ? maxLevel : null,
      );

      if (mounted) {
        setState(() {
          _results = results;
          // _totalCount ya fue actualizado por el WhoResponseEvent vía _eventSub
          if (_totalCount < results.length) _totalCount = results.length;
          _hasSearched = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al buscar: $e'),
            backgroundColor: WowColors.errorBorder,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WowColors.bg,
      appBar: AppBar(
        backgroundColor: WowColors.surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: WowColors.primary),
        title: const Text(
          '/WHO',
          style: TextStyle(
            color: WowColors.primary,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: WowColors.border),
        ),
      ),
      body: Column(
        children: [
          _buildFilters(),
          _buildResultHeader(),
          Expanded(child: _buildResults()),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      color: WowColors.surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _FilterField(
                  controller: _nameCtrl,
                  hint: 'Nombre',
                  icon: Icons.person_outline,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FilterField(
                  controller: _guildCtrl,
                  hint: 'Hermandad',
                  icon: Icons.shield_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _FilterField(
                  controller: _minCtrl,
                  hint: 'Nivel mín',
                  icon: Icons.arrow_upward,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FilterField(
                  controller: _maxCtrl,
                  hint: 'Nivel máx',
                  icon: Icons.arrow_downward,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _search,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WowColors.primary,
                    foregroundColor: WowColors.bg,
                    disabledBackgroundColor: const Color(0xFF252525),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: _loading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: WowColors.bg,
                          ),
                        )
                      : const Icon(Icons.search, size: 16),
                  label: const Text(
                    'Buscar',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultHeader() {
    if (!_hasSearched) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: const BoxDecoration(
        color: WowColors.bg,
        border: Border(bottom: BorderSide(color: WowColors.border)),
      ),
      child: Row(
        children: [
          Text(
            _results.isEmpty
                ? 'Sin resultados'
                : 'Mostrando ${_results.length}'
                    '${_totalCount > _results.length ? ' de $_totalCount' : ''}'
                    ' jugador${_results.length == 1 ? '' : 'es'}',
            style: const TextStyle(
              color: WowColors.textMuted,
              fontSize: 12,
            ),
          ),
          const Spacer(),
          if (_totalCount > _results.length)
            Text(
              'Máx. 49 resultados por búsqueda',
              style: const TextStyle(
                color: WowColors.textMuted,
                fontSize: 11,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_loading && !_hasSearched) {
      return const Center(
        child: CircularProgressIndicator(color: WowColors.primary),
      );
    }

    if (!_hasSearched) return const SizedBox.shrink();

    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.people_outline,
                size: 48, color: WowColors.textMuted),
            const SizedBox(height: 12),
            const Text(
              'Ningún jugador encontrado',
              style: TextStyle(color: WowColors.textMuted, fontSize: 15),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () {
                _nameCtrl.clear();
                _guildCtrl.clear();
                _minCtrl.clear();
                _maxCtrl.clear();
                _search();
              },
              child: const Text(
                'Ver todos los jugadores',
                style: TextStyle(color: WowColors.primary),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: _results.length,
      separatorBuilder: (context, index) => const SizedBox(height: 6),
      itemBuilder: (ctx, i) => _PlayerTile(
        player: _results[i],
        onWhisper: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => WhisperChatScreen(
              playerName: _results[i].name,
              chatProvider: widget.chatProvider,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Widgets internos ─────────────────────────────────────────────────────────

class _FilterField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;

  const _FilterField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF4A4A4A), fontSize: 13),
        prefixIcon: Icon(icon, color: WowColors.primary, size: 16),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        filled: true,
        fillColor: WowColors.bg,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: WowColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: WowColors.primary),
        ),
      ),
    );
  }
}

class _PlayerTile extends StatelessWidget {
  final WhoPlayerInfo player;
  final VoidCallback onWhisper;

  const _PlayerTile({required this.player, required this.onWhisper});

  @override
  Widget build(BuildContext context) {
    final classColor = WowColors.classColor(player.classId);

    return Container(
      decoration: BoxDecoration(
        color: WowColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WowColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onWhisper,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                // Avatar con badge de nivel
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CharacterAvatar(
                      classId: player.classId,
                      race: player.race,
                      gender: player.gender,
                      size: 44,
                      fallbackName: player.name,
                    ),
                    Positioned(
                      bottom: -4,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: classColor.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                              color: WowColors.bg, width: 1.5),
                        ),
                        child: Text(
                          '${player.level}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            height: 1,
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
                            player.name,
                            style: TextStyle(
                              color: classColor,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (player.guildName.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '<${player.guildName}>',
                                style: const TextStyle(
                                  color: Color(0xFF40C040),
                                  fontSize: 12,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_raceName(player.race)}  •  ${_className(player.classId)}',
                        style: const TextStyle(
                          color: WowColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Botón susurrar
                IconButton(
                  onPressed: onWhisper,
                  icon: const Icon(Icons.chat_bubble_outline,
                      color: Color(0xFFFF80FF), size: 20),
                  tooltip: 'Susurrar',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _raceName(int race) {
    const races = {
      1: 'Humano', 2: 'Orco', 3: 'Enano', 4: 'Elfo de la Noche',
      5: 'No-Muerto', 6: 'Tauren', 7: 'Gnomo', 8: 'Troll',
      10: 'Elfo de Sangre', 11: 'Draenei',
    };
    return races[race] ?? 'Desconocido';
  }

  String _className(int classId) {
    const classes = {
      1: 'Guerrero', 2: 'Paladín', 3: 'Cazador', 4: 'Pícaro',
      5: 'Sacerdote', 6: 'Caballero de la Muerte', 7: 'Chamán',
      8: 'Mago', 9: 'Brujo', 11: 'Druida',
    };
    return classes[classId] ?? 'Desconocido';
  }
}
