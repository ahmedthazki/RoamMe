
import 'dart:async';

import 'package:flutter/material.dart';

import '../services/chat_service.dart';
import '../services/api_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _chatService = ChatService();
  final ApiService _apiService = ApiService();

  final TextEditingController _messageController =
  TextEditingController();

  final ScrollController _scrollController =
  ScrollController();

  final List<Map<String, dynamic>> _messages = [];

  StreamSubscription<Map<String, dynamic>>? _messageSubscription;
  StreamSubscription<String>? _errorSubscription;
  StreamSubscription<bool>? _connectionSubscription;

  // Temporary guest ID.
  // Replace with the logged-in customer's actual ID later.
  final String userId = 'guest';

  final String sender = 'customer';

  bool _isConnected = false;
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();

    _listenToChatEvents();
    _loadChatHistory();

    _chatService.connect(userId);
  }

  void _listenToChatEvents() {
    _messageSubscription =
        _chatService.messages.listen((message) {
          if (!mounted) return;

          final messageId = message['_id']?.toString();

          // Prevent duplicate messages.
          if (messageId != null &&
              _messages.any(
                    (item) => item['_id']?.toString() == messageId,
              )) {
            return;
          }

          setState(() {
            _messages.add(message);
          });

          _scrollToBottom();
        });

    _errorSubscription =
        _chatService.errors.listen((error) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error)),
          );
        });

    _connectionSubscription =
        _chatService.connectionStatus.listen((connected) {
          if (!mounted) return;

          setState(() {
            _isConnected = connected;
          });
        });
  }

  Future<void> _loadChatHistory() async {
    try {
      final response =
      await _apiService.get('/api/chats/$userId');

      final data = response.data['data'];

      if (data is List && mounted) {
        setState(() {
          _messages.clear();

          for (final item in data) {
            _messages.add(
              Map<String, dynamic>.from(item),
            );
          }
        });
      }
    } catch (error) {
      debugPrint('Chat History Error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        _scrollToBottom();
      }
    }
  }

  void _sendMessage() {
    final message = _messageController.text.trim();

    if (message.isEmpty || _isSending) return;

    if (!_chatService.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Chat server is not connected. Please wait.',
          ),
        ),
      );
      return;
    }

    _chatService.sendMessage(
      userId: userId,
      sender: sender,
      message: message,
    );

    _messageController.clear();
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

  String _formatTime(dynamic date) {
    if (date == null) return '';

    try {
      final parsedDate =
      DateTime.parse(date.toString()).toLocal();

      final hour = parsedDate.hour % 12 == 0
          ? 12
          : parsedDate.hour % 12;

      final minute =
      parsedDate.minute.toString().padLeft(2, '0');

      final period =
      parsedDate.hour >= 12 ? 'PM' : 'AM';

      return '$hour:$minute $period';
    } catch (_) {
      return '';
    }
  }

  Widget _buildMessageBubble(
      Map<String, dynamic> message,
      ) {
    final isCustomer = message['sender'] == 'customer';

    final text = message['message']?.toString() ?? '';

    final time = _formatTime(
      message['createdAt'] ?? message['created_at'],
    );

    return Align(
      alignment: isCustomer
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(
          vertical: 6,
          horizontal: 12,
        ),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isCustomer
              ? const Color(0xFF315BCE)
              : Colors.grey.shade200,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isCustomer ? 16 : 4),
            bottomRight: Radius.circular(isCustomer ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                text,
                style: TextStyle(
                  color: isCustomer
                      ? Colors.white
                      : Colors.black87,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              time,
              style: TextStyle(
                color: isCustomer
                    ? Colors.white70
                    : Colors.black54,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _errorSubscription?.cancel();
    _connectionSubscription?.cancel();

    _chatService.dispose();

    _messageController.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),

      appBar: AppBar(
        backgroundColor: const Color(0xFF315BCE),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'RoamMe Support',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 8,
                  color: _isConnected
                      ? Colors.greenAccent
                      : Colors.orangeAccent,
                ),
                const SizedBox(width: 5),
                Text(
                  _isConnected ? 'Connected' : 'Connecting...',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),

      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(
              child: CircularProgressIndicator(),
            )
                : _messages.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.support_agent,
                    size: 65,
                    color: Color(0xFF315BCE),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Welcome to RoamMe Support!',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'How can we help you today?',
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(
                vertical: 12,
              ),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return _buildMessageBubble(
                  _messages[index],
                );
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textCapitalization:
                      TextCapitalization.sentences,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Type your message...',
                        filled: true,
                        fillColor: const Color(0xFFF1F2F6),
                        contentPadding:
                        const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF315BCE),
                    child: IconButton(
                      onPressed: _sendMessage,
                      icon: const Icon(
                        Icons.send,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
