import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/services/server/server.dart';

class GroupChatService {
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  final _messageController = StreamController<Message>.broadcast();
  final _typingController = StreamController<String>.broadcast();
  bool _isConnected = false;
  int? _currentChatId;
  String? _lastToken;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 3;

  Stream<Message> get messageStream => _messageController.stream;
  Stream<String> get typingStream => _typingController.stream;
  bool get isConnected => _isConnected;

  Uri _buildWsUri(int chatId, String token) {
    final httpBase = BaseUrl.server.url;
    final wsBase = httpBase
        .replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://');
    return Uri.parse('$wsBase/ws/chat/$chatId/?token=$token');
  }

  void connect(int chatId, String token) {
    if (_isConnected && _currentChatId == chatId) {
      dev.log('Already connected to chat $chatId', name: 'GroupChatService');
      return;
    }

    disconnect();
    _currentChatId = chatId;
    _lastToken = token;
    _reconnectAttempts = 0;
    _doConnect(chatId, token);
  }

  void _doConnect(int chatId, String token) {
    final wsUrl = _buildWsUri(chatId, token);

    dev.log('Connecting to WS: $wsUrl', name: 'GroupChatService');

    try {
      _channel = WebSocketChannel.connect(wsUrl);
      _isConnected = true;

      _subscription = _channel!.stream.listen(
        (data) {
          dev.log('Raw data received: $data', name: 'GroupChatService');
          try {
            final Map<String, dynamic> jsonData;
            if (data is String) {
              jsonData = jsonDecode(data);
            } else if (data is Map) {
              jsonData = Map<String, dynamic>.from(data);
            } else {
              dev.log('Received unsupported data type: ${data.runtimeType}', name: 'GroupChatService');
              return;
            }

            final type = jsonData['type'];
            dev.log('Processing packet type: $type', name: 'GroupChatService');

            if (type == 'message') {
              final m = jsonData['message'];
              if (m == null) {
                dev.log('Message packet body was null', name: 'GroupChatService', level: 500);
                return;
              }

              final newMessage = Message(
                id: m['id'] as int?,
                chatId: chatId,
                senderId: m['sender']?.toString() ?? '',
                senderName: m['sender_name']?.toString() ?? 'Unknown',
                content: m['content']?.toString() ?? '',
                createdAt: m['created_at'] != null
                    ? DateTime.parse(m['created_at'].toString())
                    : DateTime.now(),
              );
              
              dev.log('New message from: ${newMessage.senderName}', name: 'GroupChatService');
              _messageController.add(newMessage);
              
            } else if (type == 'typing') {
              final userData = jsonData['user'];
              final name = userData != null
                  ? userData['display_name']
                  : jsonData['sender_name'];

              if (name != null) {
                dev.log('User typing: $name', name: 'GroupChatService');
                _typingController.add(name.toString());
              }
            }
          } catch (e, stack) {
            dev.log('Error parsing WebSocket data: $e', name: 'GroupChatService', error: e, stackTrace: stack);
          }
        },
        onError: (error) {
          dev.log('WS Stream Error: $error', name: 'GroupChatService', error: error);
          _isConnected = false;
          _tryReconnect(chatId);
        },
        onDone: () {
          dev.log('WS Connection closed by server', name: 'GroupChatService');
          _isConnected = false;
          _tryReconnect(chatId);
        },
      );
    } catch (e) {
      dev.log('Initial connection failed: $e', name: 'GroupChatService', error: e);
      _isConnected = false;
    }
  }

  void _tryReconnect(int chatId) {
    final token = _lastToken;
    if (token == null) return;
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      dev.log('Max reconnect attempts reached for chat $chatId', name: 'GroupChatService');
      return;
    }
    _reconnectAttempts++;
    final delay = Duration(seconds: _reconnectAttempts * 2);
    dev.log('Reconnecting to chat $chatId in ${delay.inSeconds}s (attempt $_reconnectAttempts)', name: 'GroupChatService');
    Future.delayed(delay, () {
      if (_currentChatId == chatId && !_isConnected) {
        _doConnect(chatId, token);
      }
    });
  }

  void sendMessage(String content) {
    if (!_isConnected || _channel == null) {
      dev.log('Cannot send message: Not connected', name: 'GroupChatService', level: 900);
      return;
    }
    
    final payload = jsonEncode({'type': 'message', 'content': content});
    dev.log('Sending message: $payload', name: 'GroupChatService');
    _channel!.sink.add(payload);
  }

  void sendTypingIndicator() {
    if (!_isConnected || _channel == null) return;
    
    dev.log('Sending typing indicator', name: 'GroupChatService');
    _channel!.sink.add(jsonEncode({'type': 'typing'}));
  }

  void disconnect() {
    if (_channel != null) {
      dev.log('Disconnecting from chat $_currentChatId', name: 'GroupChatService');
      _subscription?.cancel();
      _subscription = null;
      _channel?.sink.close();
      _channel = null;
    }
    _lastToken = null;
    _reconnectAttempts = _maxReconnectAttempts;
    _isConnected = false;
  }

  void dispose() {
    dev.log('Disposing GroupChatService', name: 'GroupChatService');
    disconnect();
  }
}