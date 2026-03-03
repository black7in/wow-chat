import 'package:flutter/material.dart';
import 'package:dart_wotlk_client/worldserver.dart';
import '../../theme/wow_colors.dart';

/// Chat input bar with an optional chat-type selector.
///
/// When [modes] is empty the mode button is hidden and only the text field
/// and send button are shown (used for guild / whisper screens).
class ChatInputBar extends StatefulWidget {
  final List<ChatMode> modes;
  final Future<void> Function(ChatMsg type, String message) onSend;
  final String hint;

  const ChatInputBar({
    super.key,
    required this.onSend,
    this.modes = const [],
    this.hint = 'Escribe un mensaje...',
  });

  // Convenience constructors

  factory ChatInputBar.zone({
    required Future<void> Function(ChatMsg type, String message) onSend,
  }) {
    return ChatInputBar(
      onSend: onSend,
      modes: [
        ChatMode(ChatMsg.say, 'Decir', Colors.white),
        ChatMode(ChatMsg.yell, 'Gritar', const Color(0xFFFF4444)),
        ChatMode(ChatMsg.emote, 'Emote', const Color(0xFFFF7E40)),
      ],
    );
  }

  factory ChatInputBar.simple({
    required Future<void> Function(ChatMsg type, String message) onSend,
    ChatMsg type = ChatMsg.guild,
    String hint = 'Escribe un mensaje...',
  }) {
    return ChatInputBar(
      onSend: onSend,
      modes: [],
      hint: hint,
    );
  }

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class ChatMode {
  final ChatMsg type;
  final String label;
  final Color color;
  const ChatMode(this.type, this.label, this.color);
}

class _ChatInputBarState extends State<ChatInputBar> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  int _modeIndex = 0;
  bool _sending = false;

  ChatMode? get _currentMode =>
      widget.modes.isEmpty ? null : widget.modes[_modeIndex];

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
      final type = _currentMode?.type ?? ChatMsg.say;
      await widget.onSend(type, text);
      _controller.clear();
      _focusNode.requestFocus();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _nextMode() {
    setState(() => _modeIndex = (_modeIndex + 1) % widget.modes.length);
  }

  @override
  Widget build(BuildContext context) {
    final mode = _currentMode;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      decoration: const BoxDecoration(
        color: WowColors.surface,
        border: Border(top: BorderSide(color: WowColors.border)),
      ),
      child: Row(
        children: [
          if (mode != null) ...[
            _ModeButton(mode: mode, onTap: _nextMode),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: widget.hint,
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
                  borderSide: const BorderSide(color: WowColors.primary),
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
                backgroundColor: WowColors.primary,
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

class _ModeButton extends StatelessWidget {
  final ChatMode mode;
  final VoidCallback onTap;

  const _ModeButton({required this.mode, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: mode.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: mode.color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              mode.label,
              style: TextStyle(
                color: mode.color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.expand_more, color: mode.color, size: 14),
          ],
        ),
      ),
    );
  }
}
