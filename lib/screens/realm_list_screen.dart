import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:dart_wotlk_client/authserver.dart';
import 'package:dart_wotlk_client/worldserver.dart';
import '../theme/wow_colors.dart';
import 'character_select_screen.dart';

class RealmListScreen extends StatefulWidget {
  final List<RealmInfo> realms;
  final Uint8List sessionKey;
  final String username;

  const RealmListScreen({
    super.key,
    required this.realms,
    required this.sessionKey,
    required this.username,
  });

  @override
  State<RealmListScreen> createState() => _RealmListScreenState();
}

class _RealmListScreenState extends State<RealmListScreen> {
  int? _connectingRealmId;

  Future<void> _selectRealm(RealmInfo realm) async {
    if (_connectingRealmId != null) return;

    setState(() => _connectingRealmId = realm.id);

    try {
      final (host, port) = _parseAddress(realm.address);
      final transport = TcpTransport(host: host, port: port);
      final worldClient = WorldClient(transport: transport);

      final result = await worldClient.authenticateAndGetCharacters(
        accountName: widget.username,
        sessionKey: widget.sessionKey,
        realmId: realm.id,
      );

      if (!mounted) return;

      if (result.success) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CharacterSelectScreen(
              characters: result.characters ?? [],
              worldClient: worldClient,
              realmName: realm.name,
            ),
          ),
        );
      } else {
        _showError('No se pudo conectar: ${result.message}');
      }
    } catch (e) {
      if (mounted) _showError('Error de conexión: $e');
    } finally {
      if (mounted) setState(() => _connectingRealmId = null);
    }
  }

  (String, int) _parseAddress(String address) {
    final lastColon = address.lastIndexOf(':');
    if (lastColon == -1) return (address, 8085);
    final host = address.substring(0, lastColon);
    final port = int.tryParse(address.substring(lastColon + 1)) ?? 8085;
    return (host, port);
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
        title: const Text(
          'SELECCIONAR REINO',
          style: TextStyle(
            color: WowColors.primary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        iconTheme: const IconThemeData(color: WowColors.primary),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: WowColors.border),
        ),
      ),
      body: widget.realms.isEmpty
          ? _buildEmpty()
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: widget.realms.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _buildRealmCard(widget.realms[i]),
            ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.dns_outlined, size: 48, color: WowColors.textMuted),
          SizedBox(height: 12),
          Text(
            'No hay reinos disponibles',
            style: TextStyle(color: WowColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildRealmCard(RealmInfo realm) {
    final isConnecting = _connectingRealmId == realm.id;
    final isDisabled = _connectingRealmId != null && !isConnecting;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: isDisabled ? 0.5 : 1.0,
      child: GestureDetector(
        onTap: isDisabled || !realm.isOnline ? null : () => _selectRealm(realm),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: WowColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isConnecting ? WowColors.primary : WowColors.border,
            ),
          ),
          child: Row(
            children: [
              _buildStatusDot(realm),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          realm.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (realm.isRecommended) ...[
                          const SizedBox(width: 8),
                          _buildBadge('RECOMENDADO', WowColors.primary),
                        ],
                        if (realm.isNew) ...[
                          const SizedBox(width: 8),
                          _buildBadge('NUEVO', Colors.greenAccent),
                        ],
                        if (realm.isFull) ...[
                          const SizedBox(width: 8),
                          _buildBadge('LLENO', Colors.redAccent),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          realm.typeString,
                          style: const TextStyle(
                            color: WowColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                        _buildPopulationLabel(realm),
                        if (realm.characterCount > 0) ...[
                          const SizedBox(width: 12),
                          Text(
                            '${realm.characterCount} personaje${realm.characterCount == 1 ? '' : 's'}',
                            style: const TextStyle(
                              color: WowColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (isConnecting)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: WowColors.primary,
                  ),
                )
              else if (realm.isOnline)
                const Icon(Icons.chevron_right,
                    color: WowColors.textMuted, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusDot(RealmInfo realm) {
    final color = realm.isOnline
        ? (realm.isFull ? Colors.redAccent : Colors.greenAccent)
        : Colors.grey;
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: realm.isOnline
            ? [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 6)]
            : null,
      ),
    );
  }

  Widget _buildPopulationLabel(RealmInfo realm) {
    if (!realm.isOnline) {
      return const Text('Offline',
          style: TextStyle(color: Colors.grey, fontSize: 12));
    }
    if (realm.isFull) {
      return const Text('Llena',
          style: TextStyle(color: Colors.redAccent, fontSize: 12));
    }
    if (realm.population > 1.0) {
      return const Text('Alta',
          style: TextStyle(color: Colors.orangeAccent, fontSize: 12));
    }
    if (realm.population > 0.5) {
      return const Text('Media',
          style: TextStyle(color: Colors.yellowAccent, fontSize: 12));
    }
    return const Text('Baja',
        style: TextStyle(color: Colors.greenAccent, fontSize: 12));
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
