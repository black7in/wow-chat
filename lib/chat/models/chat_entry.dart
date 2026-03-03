import 'package:flutter/material.dart';
import 'package:dart_wotlk_client/worldserver.dart';

class ChatEntry {
  final ChatMsg? type; // null = MOTD
  final String? senderName;
  final String message;
  final String? channelName;
  final DateTime timestamp;

  ChatEntry({
    this.type,
    this.senderName,
    required this.message,
    this.channelName,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  factory ChatEntry.fromEvent(ChatMessageEvent event) => ChatEntry(
        type: event.type,
        senderName: event.senderName,
        message: event.message,
        channelName: event.channelName,
      );

  factory ChatEntry.system(String message) =>
      ChatEntry(type: ChatMsg.system, message: message);

  factory ChatEntry.motd(String message) => ChatEntry(message: message);

  Color get color {
    switch (type) {
      case ChatMsg.say:
        return Colors.white;
      case ChatMsg.yell:
        return const Color(0xFFFF4444);
      case ChatMsg.emote:
      case ChatMsg.textEmote:
        return const Color(0xFFFF7E40);
      case ChatMsg.guild:
      case ChatMsg.officer:
        return const Color(0xFF40C040);
      case ChatMsg.channel:
        return const Color(0xFFABD0FF);
      case ChatMsg.whisper:
        return const Color(0xFFFF80FF);
      case ChatMsg.whisperInform:
        return const Color(0xFFCC60CC);
      case ChatMsg.monsterSay:
        return const Color(0xFFFFFFAA);
      case ChatMsg.monsterYell:
        return const Color(0xFFFF8888);
      case ChatMsg.achievement:
      case ChatMsg.guildAchievement:
        return const Color(0xFFC8A84B);
      case ChatMsg.system:
        return const Color(0xFFFFFF66);
      default:
        return const Color(0xFFC8A84B); // MOTD (type == null)
    }
  }

  bool get isEmote => type == ChatMsg.emote || type == ChatMsg.textEmote;

  String get displayText {
    switch (type) {
      case ChatMsg.say:
        return '[${senderName ?? '?'}] dice: $message';
      case ChatMsg.yell:
        return '[${senderName ?? '?'}] grita: $message';
      case ChatMsg.emote:
        return '* $senderName $message *';
      case ChatMsg.textEmote:
        return '* $message *';
      case ChatMsg.guild:
        return '[${senderName ?? '?'}]: $message';
      case ChatMsg.officer:
        return '[Oficial][${senderName ?? '?'}]: $message';
      case ChatMsg.channel:
        return '[${channelName ?? 'Canal'}][${senderName ?? '?'}]: $message';
      case ChatMsg.whisper:
        return '[${senderName ?? '?'}] susurra: $message';
      case ChatMsg.whisperInform:
        return 'A [${senderName ?? '?'}]: $message';
      case ChatMsg.monsterSay:
        return '[${senderName ?? 'NPC'}] dice: $message';
      case ChatMsg.monsterYell:
        return '[${senderName ?? 'NPC'}] grita: $message';
      case ChatMsg.achievement:
        return '[Logro] ${senderName ?? ''} ha obtenido $message';
      case ChatMsg.guildAchievement:
        return '[Logro de Hermandad] $message';
      case ChatMsg.system:
        return message;
      default:
        return message; // MOTD
    }
  }
}

class WhisperMessage {
  final String sender;
  final String message;
  final bool isOutgoing;
  final DateTime timestamp;

  WhisperMessage({
    required this.sender,
    required this.message,
    required this.isOutgoing,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class WhisperConversation {
  final String playerName;
  final List<WhisperMessage> messages = [];
  int unreadCount = 0;

  WhisperConversation(this.playerName);

  WhisperMessage? get lastMessage =>
      messages.isEmpty ? null : messages.last;
}
