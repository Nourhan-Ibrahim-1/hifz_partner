import 'dart:async';

import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';

class ChatScreen extends StatefulWidget {
  final AppUser me;
  final AppUser partner;

  const ChatScreen({super.key, required this.me, required this.partner});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _service = ChatService();
  final TextEditingController _controller = TextEditingController();

  late final String _chatId;
  late final Stream<List<ChatMessage>> _messages;
  late final Stream<bool> _partnerTyping;

  Timer? _typingTimer;
  bool _isTyping = false;
  bool _isMarkingRead = false;

  @override
  void initState() {
    super.initState();
    _chatId = ChatService.chatIdFor(widget.me.uid, widget.partner.uid);
    _messages = _service.watchMessages(_chatId);
    _partnerTyping = _service.watchPartnerTyping(_chatId, widget.partner.uid);
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    // Make sure the partner doesn't keep seeing "typing…" after we leave
    _service.setTyping(_chatId, widget.me.uid, false);
    _controller.dispose();
    super.dispose();
  }

  /// Sends "typing" once, then clears it after 2 seconds of no typing.
  void _onTextChanged(String text) {
    if (!_isTyping && text.isNotEmpty) {
      _isTyping = true;
      _service.setTyping(_chatId, widget.me.uid, true);
    }
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 2), _stopTyping);
  }

  void _stopTyping() {
    if (!_isTyping) return;
    _isTyping = false;
    _service.setTyping(_chatId, widget.me.uid, false);
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();
    _typingTimer?.cancel();
    _stopTyping();

    try {
      await _service.sendMessage(_chatId, widget.me.uid, text);

      // Push notification to the partner, without waiting for it
      unawaited(NotificationService.notifyPartner(type: 'chat', text: text));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Message not sent. Check your connection.')),
        );
      }
    }
  }

  /// Marks unread partner messages as read while this screen is open.
  void _markReadIfNeeded(List<ChatMessage> messages) {
    final hasUnread =
        messages.any((m) => m.senderId != widget.me.uid && !m.read);
    if (!hasUnread || _isMarkingRead) return;

    _isMarkingRead = true;
    _service
        .markAsRead(_chatId, widget.me.uid)
        .whenComplete(() => _isMarkingRead = false);
  }

  String _formatTime(DateTime? date) {
    if (date == null) return '';
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.hour}:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.partner.name),
            StreamBuilder<bool>(
              stream: _partnerTyping,
              builder: (context, snapshot) {
                final typing = snapshot.data ?? false;
                // Fades the "typing…" label in and out
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: typing
                      ? const Text(
                          'typing…',
                          key: ValueKey('typing'),
                          style: TextStyle(fontSize: 13),
                        )
                      : const SizedBox.shrink(key: ValueKey('idle')),
                );
              },
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _messages,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Could not load messages.'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data!;
                _markReadIfNeeded(messages);

                if (messages.isEmpty) {
                  return const Center(
                    child: Text('Say salam to your partner 👋'),
                  );
                }

                // reverse: true keeps the newest message at the bottom
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[messages.length - 1 - index];
                    return _buildBubble(message);
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onChanged: _onTextChanged,
                      onSubmitted: (_) => _send(),
                      textInputAction: TextInputAction.send,
                      decoration: InputDecoration(
                        hintText: 'Message',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(ChatMessage message) {
    final isMine = message.senderId == widget.me.uid;
    final colors = Theme.of(context).colorScheme;
    final textColor = isMine ? colors.onPrimary : colors.onSurface;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        // Bubbles never take more than 75% of the screen width
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isMine ? colors.primary : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(message.text, style: TextStyle(color: textColor)),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatTime(message.createdAt),
                    style: TextStyle(
                      fontSize: 11,
                      color: textColor.withValues(alpha: 0.7),
                    ),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    // ✓ = sent, ✓✓ (light blue) = read by partner
                    Icon(
                      message.read ? Icons.done_all : Icons.done,
                      size: 14,
                      color: message.read
                          ? Colors.lightBlueAccent
                          : textColor.withValues(alpha: 0.7),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}