import 'dart:async';
import 'dart:developer' as dev;
import 'package:flutter/material.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/services/websocket/group_chat_service.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:intl/intl.dart';

class ChatTab extends StatefulWidget {
  final Group group;
  final InMemoryChatController controller;

  const ChatTab({super.key, required this.group, required this.controller});

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> {
  final GroupChatService _chatService = GroupChatService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Message> _messages = [];
  String? _typingUser;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  Future<void> _initializeChat() async {
    if (widget.group.id == null) return;

    await _loadHistoricalMessages();

    final token = await Auth.getIdToken();
    if (token == null) {
      dev.log('No auth token cannot connect to chat', name: 'ChatTab');
      return;
    }
    _chatService.connect(widget.group.id!, token);

    _chatService.messageStream.listen((message) {
      if (!mounted) return;
      setState(() {
        _messages.add(message);
      });
      _scrollToBottom();
    });

    _chatService.typingStream.listen((userName) {
      if (!mounted) return;
      setState(() {
        _typingUser = userName;
      });
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 3), () {
        if (!mounted) return;
        setState(() {
          _typingUser = null;
        });
      });
    });
  }

  Future<void> _loadHistoricalMessages() async {
    if (widget.group.id == null) return;

    try {
      final token = await Auth.getIdToken();
      if (token == null) return;

      final response = await Server.instance.get<Map<String, dynamic>>(
        '/api/groups/${widget.group.id}/chat/messages/',
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
        fromJson: (data) => data as Map<String, dynamic>,
      );

      if (response.ok && response.data != null) {
        final List<dynamic> rawMessages = response.data!['messages'] ?? [];

        final messages = rawMessages.map((json) {
          return Message(
            id: json['id'] as int?,
            chatId: json['chat'] as int,
            senderId: json['sender']?.toString() ?? '',
            senderName: json['sender_name']?.toString() ?? 'Unknown',
            content: json['content']?.toString() ?? '',
            createdAt: json['created_at'] != null
                ? DateTime.parse(json['created_at'])
                : DateTime.now(),
          );
        }).toList();

        setState(() {
          _messages.clear();
          _messages.addAll(messages.reversed);
        });

        _scrollToBottom();
      }
    } catch (e) {
      dev.log('Error loading historical messages: $e', name: 'ChatTab');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage() {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    _chatService.sendMessage(content);
    _messageController.clear();
  }

  DateTime? _lastTypingSent;

  void _onTyping() {
    // avoid too many reqs
    final now = DateTime.now();
    if (_lastTypingSent == null ||
        now.difference(_lastTypingSent!) > const Duration(seconds: 2)) {
      _lastTypingSent = now;
      _chatService.sendTypingIndicator();
    }
  }

  String _getInitials(String name) {
    final parts = name.split(' ');
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Color _getColorForUser(String userId) {
    final hash = userId.hashCode;
    final hue = (hash % 360).toDouble();
    return HSLColor.fromAHSL(1.0, hue, 0.6, 0.5).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentUserId = Auth.serverUser?.firebaseUid ?? '';

    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 64,
                        color: colorScheme.onSurfaceVariant.withAlpha(125),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No messages yet',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Start the conversation!',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant.withAlpha(180),
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    final isMe = message.senderId == currentUserId;
                    final showAvatar =
                        index == 0 ||
                        _messages[index - 1].senderId != message.senderId;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: isMe
                            ? MainAxisAlignment.end
                            : MainAxisAlignment.start,
                        children: [
                          if (!isMe) ...[
                            if (showAvatar)
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: _getColorForUser(
                                  message.senderId,
                                ),
                                child: Text(
                                  _getInitials(message.senderName),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            else
                              const SizedBox(width: 32),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Column(
                              crossAxisAlignment: isMe
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                              children: [
                                if (showAvatar && !isMe)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      message.senderName,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMe
                                        ? colorScheme.primaryContainer
                                        : colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        message.content,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: isMe
                                                  ? colorScheme
                                                        .onPrimaryContainer
                                                  : colorScheme.onSurface,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        DateFormat(
                                          'HH:mm',
                                        ).format(message.createdAt.toLocal()),
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color:
                                              (isMe
                                                      ? colorScheme
                                                            .onPrimaryContainer
                                                      : colorScheme.onSurface)
                                                  .withAlpha(150),
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isMe) ...[
                            const SizedBox(width: 8),
                            if (showAvatar)
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: colorScheme.primary,
                                child: Text(
                                  _getInitials(
                                    Auth.serverUser?.displayName ?? 'Me',
                                  ),
                                  style: TextStyle(
                                    color: colorScheme.onPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            else
                              const SizedBox(width: 32),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
        if (_typingUser != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '$_typingUser is typing...',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: colorScheme.outlineVariant.withAlpha(125),
                width: 1,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: colorScheme.surfaceContainerHighest,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => _onTyping(),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _sendMessage,
                  icon: const Icon(Icons.send),
                  style: IconButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _chatService.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    _typingTimer?.cancel();
    super.dispose();
  }
}

class InMemoryChatController {
}
