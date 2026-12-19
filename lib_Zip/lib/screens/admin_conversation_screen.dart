
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class AdminConversationScreen extends StatefulWidget {
  final String userId;

  const AdminConversationScreen({
    super.key,
    required this.userId,
  });

  @override
  State<AdminConversationScreen> createState() =>
      _AdminConversationScreenState();
}

class _AdminConversationScreenState
    extends State<AdminConversationScreen> {

  static const String baseUrl = 'http://10.0.2.2:3000';

  final Dio _dio = Dio();

  final TextEditingController _messageController =
  TextEditingController();

  final ScrollController _scrollController =
  ScrollController();

  IO.Socket? _socket;

  List<Map<String, dynamic>> messages = [];

  bool isLoading = true;
  bool isSending = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _connectSocket();
  }

  // Connect Admin to Socket.IO
  void _connectSocket() {
    _socket = IO.io(
      baseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    _socket!.onConnect((_) {
      debugPrint('Admin Socket Connected');

      // Join customer conversation room
      _socket!.emit('join_chat', widget.userId);
    });

    _socket!.onConnectError((data) {
      debugPrint('Admin Socket Connection Error: $data');
    });

    _socket!.on('receive_message', (data) {
      if (!mounted || data is! Map) return;

      final incoming = Map<String, dynamic>.from(data);

      if (incoming['userId']?.toString() != widget.userId) {
        return;
      }

      final id = incoming['_id']?.toString();

      setState(() {
        final alreadyExists = messages.any(
              (message) =>
          id != null &&
              message['_id']?.toString() == id,
        );

        if (!alreadyExists) {
          messages.add(incoming);
        }
      });

      _scrollToBottom();
    });

    _socket!.connect();
  }

  // Load previous conversation messages
  Future<void> _loadMessages() async {
    try {
      final response = await _dio.get(
        '$baseUrl/api/chats/${widget.userId}',
      );

      final data = response.data['data'];

      if (data is List) {
        final loadedMessages = data
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        if (!mounted) return;

        setState(() {
          messages = loadedMessages;
          isLoading = false;
        });

        _scrollToBottom();
      } else {
        if (mounted) {
          setState(() => isLoading = false);
        }
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load messages: $e'),
        ),
      );
    }
  }

  // Send Admin message through Socket.IO
  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();

    if (message.isEmpty || isSending) return;

    if (_socket == null || !_socket!.connected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chat connection is not available.'),
        ),
      );
      return;
    }

    setState(() {
      isSending = true;
    });

    try {
      _socket!.emit('send_message', {
        'userId': widget.userId,
        'sender': 'admin',
        'message': message,
      });

      _messageController.clear();

      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Message sending failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isSending = false;
        });
      }
    }
  }

  // Scroll to latest message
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

  @override
  void dispose() {
    _socket?.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Customer: ${widget.userId}'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),

      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? const Center(
              child: CircularProgressIndicator(),
            )
                : messages.isEmpty
                ? const Center(
              child: Text('No messages yet'),
            )
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: messages.length,

              itemBuilder: (context, index) {
                final item = messages[index];

                final isAdmin =
                    item['sender'] == 'admin';

                return Align(
                  alignment: isAdmin
                      ? Alignment.centerRight
                      : Alignment.centerLeft,

                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth:
                      MediaQuery.of(context)
                          .size
                          .width *
                          0.75,
                    ),

                    margin: const EdgeInsets.only(
                      bottom: 12,
                    ),

                    padding: const EdgeInsets.all(12),

                    decoration: BoxDecoration(
                      color: isAdmin
                          ? Colors.blue
                          : Colors.grey.shade200,
                      borderRadius:
                      BorderRadius.circular(14),
                    ),

                    child: Text(
                      item['message']?.toString() ?? '',
                      style: TextStyle(
                        color: isAdmin
                            ? Colors.white
                            : Colors.black87,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),

              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,

                      onSubmitted: (_) {
                        _sendMessage();
                      },

                      decoration: InputDecoration(
                        hintText: 'Type your reply...',
                        border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(25),
                        ),
                        contentPadding:
                        const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  IconButton(
                    onPressed:
                    isSending ? null : _sendMessage,
                    icon: const Icon(Icons.send),
                    color: Colors.blue,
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
