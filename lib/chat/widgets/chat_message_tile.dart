import 'package:flutter/material.dart';
import '../../utils/wow_text.dart';
import '../models/chat_entry.dart';

class ChatMessageTile extends StatelessWidget {
  final ChatEntry entry;

  const ChatMessageTile({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final spans = WowText.parse(
      entry.displayText,
      baseColor: entry.color,
      fontSize: 13,
      fontStyle: entry.isEmote ? FontStyle.italic : FontStyle.normal,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _formatTime(entry.timestamp),
            style: const TextStyle(
              color: Color(0xFF4A4A4A),
              fontSize: 10,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: RichText(
              text: TextSpan(children: spans),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
