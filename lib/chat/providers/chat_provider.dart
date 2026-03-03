import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:dart_wotlk_client/worldserver.dart';
import '../models/chat_entry.dart';

class ChatProvider extends ChangeNotifier {
  final WorldClient worldClient;
  final String myCharacterName;

  final List<ChatEntry> zoneMessages = [];
  final List<ChatEntry> guildMessages = [];
  final Map<String, WhisperConversation> whisperConversations = {};
  List<GuildMemberInfo> guildMembers = [];

  int _guildUnread = 0;
  int get guildUnread => _guildUnread;

  int get totalWhisperUnread =>
      whisperConversations.values.fold(0, (sum, c) => sum + c.unreadCount);

  String? _pendingWhisperFrom;
  String? get pendingWhisperFrom => _pendingWhisperFrom;

  bool _disconnected = false;
  bool get isDisconnected => _disconnected;

  bool _disposed = false;

  StreamSubscription<WowEvent>? _eventSub;

  ChatProvider({
    required this.worldClient,
    required this.myCharacterName,
    List<ChatEntry> initialZoneMessages = const [],
    List<ChatEntry> initialGuildMessages = const [],
    List<GuildMemberInfo> initialGuildMembers = const [],
  }) {
    zoneMessages.addAll(initialZoneMessages);
    guildMessages.addAll(initialGuildMessages);
    guildMembers = List.of(initialGuildMembers);

    // keepSessionAlive() ya fue iniciado en CharacterSelectScreen
    // inmediatamente después de loginToWorld() para evitar desincronización
    // del cifrado ARC4. Aquí sólo nos suscribimos a los eventos que emite.
    _eventSub = worldClient.events.listen(_handleEvent);
  }

  void _handleEvent(WowEvent event) {
    switch (event) {
      case ChatMessageEvent():
        _handleChatMessage(event);
      case GuildEvent():
        guildMessages.add(ChatEntry.system(event.message));
        _guildUnread++;
        notifyListeners();
      case ServerMessageEvent():
        zoneMessages.add(
          ChatEntry.system('[${event.messageType}] ${event.message}'),
        );
        notifyListeners();
      case MotdEvent():
        for (final line in event.lines) {
          zoneMessages.add(ChatEntry.motd(line));
        }
        notifyListeners();
      case GuildRosterUpdatedEvent():
        guildMembers = event.members;
        notifyListeners();
      case ChannelNotifyEvent():
        zoneMessages.add(ChatEntry.system(event.message));
        notifyListeners();
      case ConnectionClosedEvent():
        _onConnectionLost('Conexión cerrada por el servidor');
      case ConnectionErrorEvent():
        _onConnectionLost('Error de conexión');
      default:
        break;
    }
  }

  void _onConnectionLost(String reason) {
    if (_disconnected) return;
    _disconnected = true;
    zoneMessages.add(ChatEntry.system('[$reason]'));
    notifyListeners();
  }

  void _handleChatMessage(ChatMessageEvent event) {
    final entry = ChatEntry.fromEvent(event);
    switch (event.type) {
      case ChatMsg.guild:
      case ChatMsg.officer:
      case ChatMsg.guildAchievement:
        guildMessages.add(entry);
        if (event.senderName != myCharacterName) _guildUnread++;
      case ChatMsg.whisper:
        final sender = event.senderName;
        final conv = whisperConversations.putIfAbsent(
          sender,
          () => WhisperConversation(sender),
        );
        conv.messages.add(WhisperMessage(
          sender: sender,
          message: event.message,
          isOutgoing: false,
        ));
        conv.unreadCount++;
        _pendingWhisperFrom = sender;
      case ChatMsg.whisperInform:
        final receiver = event.receiverName ?? event.senderName;
        final conv = whisperConversations.putIfAbsent(
          receiver,
          () => WhisperConversation(receiver),
        );
        conv.messages.add(WhisperMessage(
          sender: myCharacterName,
          message: event.message,
          isOutgoing: true,
        ));
      default:
        zoneMessages.add(entry);
    }
    notifyListeners();
  }

  void clearPendingWhisper() {
    _pendingWhisperFrom = null;
    // no notifyListeners — shell calls this during its own listener
  }

  void markGuildRead() {
    _guildUnread = 0;
    notifyListeners();
  }

  void markWhisperRead(String playerName) {
    whisperConversations[playerName]?.unreadCount = 0;
    notifyListeners();
  }

  Future<void> sendSay(String message) =>
      worldClient.sendMessage(chatType: ChatMsg.say, message: message);

  Future<void> sendYell(String message) =>
      worldClient.sendMessage(chatType: ChatMsg.yell, message: message);

  Future<void> sendEmote(String message) =>
      worldClient.sendMessage(chatType: ChatMsg.emote, message: message);

  Future<void> sendGuild(String message) =>
      worldClient.sendMessage(chatType: ChatMsg.guild, message: message);

  Future<void> sendWhisper(String recipient, String message) {
    // No añadimos el mensaje localmente: el servidor confirma el envío
    // con un evento whisperInform que lo añade una sola vez.
    whisperConversations.putIfAbsent(
      recipient,
      () => WhisperConversation(recipient),
    );
    return worldClient.sendMessage(
      chatType: ChatMsg.whisper,
      message: message,
      recipient: recipient,
    );
  }

  Future<void> refreshGuildRoster() => worldClient.getGuildRoster();

  /// Llamado cuando keepSessionAlive() falla para mostrar el diálogo de desconexión.
  void handleSessionError() {
    if (_disposed || _disconnected) return;
    _onConnectionLost('Sesión perdida');
  }

  @override
  void dispose() {
    _disposed = true;
    _eventSub?.cancel();
    // Cerrar el transporte para detener keepSessionAlive y liberar el socket.
    // Si ya está cerrado (desconexión del servidor), el error se ignora.
    worldClient.transport.close().catchError((_) {});
    super.dispose();
  }
}
