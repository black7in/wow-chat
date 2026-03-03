import 'package:flutter/material.dart';
import '../../theme/wow_colors.dart';
import '../providers/chat_provider.dart';
import '../models/chat_entry.dart';

class WhisperChatScreen extends StatefulWidget {
  final String playerName;
  final ChatProvider chatProvider;

  const WhisperChatScreen({
    super.key,
    required this.playerName,
    required this.chatProvider,
  });

  @override
  State<WhisperChatScreen> createState() => _WhisperChatScreenState();
}

class _WhisperChatScreenState extends State<WhisperChatScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    widget.chatProvider.markWhisperRead(widget.playerName);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.chatProvider.sendWhisper(widget.playerName, text);
      _controller.clear();
      _focusNode.requestFocus();
    } finally {
      if (mounted) setState(() => _sending = false);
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
        title: Row(
          children: [
            const Icon(Icons.chat_bubble, color: Color(0xFFFF80FF), size: 18),
            const SizedBox(width: 8),
            Text(
              widget.playerName,
              style: const TextStyle(
                color: Color(0xFFFF80FF),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: WowColors.border),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: widget.chatProvider,
              builder: (context, _) {
                final conv = widget.chatProvider
                    .whisperConversations[widget.playerName];
                final messages = conv?.messages ?? [];

                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      'Inicia la conversación con ${widget.playerName}',
                      style: const TextStyle(color: WowColors.textMuted),
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 12),
                  itemCount: messages.length,
                  itemBuilder: (ctx, i) {
                    final msg = messages[messages.length - 1 - i];
                    return _WhisperBubble(message: msg);
                  },
                );
              },
            ),
          ),
          _buildInput(),
        ],
      ),
    );
  }

  Widget _buildInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      decoration: const BoxDecoration(
        color: WowColors.surface,
        border: Border(top: BorderSide(color: WowColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Susurrar a ${widget.playerName}...',
                hintStyle: const TextStyle(color: Color(0xFF4A4A4A)),
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                filled: true,
                fillColor: WowColors.bg,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: WowColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide:
                      const BorderSide(color: Color(0xFFFF80FF)),
                ),
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 40,
            height: 40,
            child: ElevatedButton(
              onPressed: _sending ? null : _send,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF80FF),
                foregroundColor: WowColors.bg,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                elevation: 0,
              ),
              child: _sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WowColors.bg,
                      ),
                    )
                  : const Icon(Icons.send, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _WhisperBubble extends StatelessWidget {
  final WhisperMessage message;

  const _WhisperBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isOut = message.isOutgoing;
    return Padding(
      padding: EdgeInsets.only(
        top: 3,
        bottom: 3,
        left: isOut ? 48 : 0,
        right: isOut ? 0 : 48,
      ),
      child: Column(
        crossAxisAlignment:
            isOut ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isOut
                  ? const Color(0xFF1E1E1E)
                  : const Color(0xFF161616),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(12),
                topRight: const Radius.circular(12),
                bottomLeft: Radius.circular(isOut ? 12 : 2),
                bottomRight: Radius.circular(isOut ? 2 : 12),
              ),
              border: Border.all(
                color: isOut
                    ? const Color(0xFFFF80FF).withValues(alpha: 0.3)
                    : const Color(0xFFCC60CC).withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              message.message,
              style: TextStyle(
                color: isOut
                    ? const Color(0xFFFF80FF)
                    : const Color(0xFFCC60CC),
                fontSize: 14,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2, left: 2, right: 2),
            child: Text(
              _formatTime(message.timestamp),
              style: const TextStyle(
                color: Color(0xFF4A4A4A),
                fontSize: 10,
              ),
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
