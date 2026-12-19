import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../services/api_service.dart';

class AdminChatScreen extends StatefulWidget {
  const AdminChatScreen({super.key});

  @override
  State<AdminChatScreen> createState() => _AdminChatScreenState();
}

class _AdminChatScreenState extends State<AdminChatScreen> {
  final ApiService _apiService = ApiService();

  List<dynamic> conversations = [];

  bool isLoading = true;
  String? errorMessage;

  static const Color primaryColor = Color(0xFF315BCE);
  static const Color darkColor = Color(0xFF1C2850);

  @override
  void initState() {
    super.initState();
    loadConversations();
  }

  // LOAD CUSTOMER CONVERSATIONS
  Future<void> loadConversations() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await _apiService.get(
        '/api/chats/admin/conversations',
      );

      final responseData = response.data;

      List<dynamic> loadedConversations = [];

      if (responseData is List) {
        loadedConversations = responseData;
      } else if (responseData is Map) {
        final data = responseData['data'];

        if (data is List) {
          loadedConversations = data;
        } else if (data is Map &&
            data['conversations'] is List) {
          loadedConversations = data['conversations'];
        } else if (responseData['conversations'] is List) {
          loadedConversations = responseData['conversations'];
        }
      }

      if (!mounted) return;

      setState(() {
        conversations = loadedConversations;
        isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage =
        e.response?.data is Map
            ? e.response?.data['message']?.toString()
            : 'Unable to load conversations.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // OPEN CUSTOMER CHAT
  void openChat(Map<String, dynamic> conversation) {
    final userId =
        conversation['userId']?.toString() ??
            conversation['_id']?.toString() ??
            '';

    if (userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer ID is not available.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminConversationScreen(
          userId: userId,
          customerName:
          conversation['userName']?.toString() ??
              conversation['name']?.toString() ??
              'Customer',
        ),
      ),
    ).then((_) => loadConversations());
  }

  // CONVERSATION CARD
  Widget buildConversationCard(
      Map<String, dynamic> conversation,
      ) {
    final customerName =
        conversation['userName']?.toString() ??
            conversation['name']?.toString() ??
            'Customer';

    final lastMessage =
        conversation['lastMessage']?.toString() ??
            'Open conversation';

    final unreadCount =
        (conversation['unreadCount'] as num?)?.toInt() ?? 0;

    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: primaryColor.withValues(alpha: 0.12),
          child: const Icon(
            Icons.person,
            color: primaryColor,
          ),
        ),
        title: Text(
          customerName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: darkColor,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            lastMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        trailing: unreadCount > 0
            ? CircleAvatar(
          radius: 12,
          backgroundColor: primaryColor,
          child: Text(
            unreadCount.toString(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
            ),
          ),
        )
            : const Icon(
          Icons.chevron_right,
          color: Colors.grey,
        ),
        onTap: () => openChat(conversation),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      appBar: AppBar(
        title: const Text(
          'Customer Support',
          style: TextStyle(
            color: darkColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: darkColor,
        ),
        actions: [
          IconButton(
            onPressed: isLoading ? null : loadConversations,
            icon: const Icon(
              Icons.refresh,
              color: primaryColor,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadConversations,
        color: primaryColor,
        child: isLoading
            ? const Center(
          child: CircularProgressIndicator(
            color: primaryColor,
          ),
        )
            : errorMessage != null
            ? ListView(
          children: [
            const SizedBox(height: 150),
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 55,
            ),
            const SizedBox(height: 15),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: loadConversations,
                child: const Text('Try Again'),
              ),
            ),
          ],
        )
            : conversations.isEmpty
            ? ListView(
          children: const [
            SizedBox(height: 150),
            Icon(
              Icons.chat_bubble_outline,
              size: 60,
              color: Colors.grey,
            ),
            SizedBox(height: 15),
            Center(
              child: Text(
                'No customer conversations yet.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        )
            : ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Customer Conversations (${conversations.length})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkColor,
              ),
            ),
            const SizedBox(height: 18),
            ...conversations.map((item) {
              if (item is Map) {
                return buildConversationCard(
                  Map<String, dynamic>.from(item),
                );
              }

              return const SizedBox.shrink();
            }),
          ],
        ),
      ),
    );
  }
}

// ADMIN CONVERSATION SCREEN
class AdminConversationScreen extends StatefulWidget {
  final String userId;
  final String customerName;

  const AdminConversationScreen({
    super.key,
    required this.userId,
    required this.customerName,
  });

  @override
  State<AdminConversationScreen> createState() =>
      _AdminConversationScreenState();
}

class _AdminConversationScreenState
    extends State<AdminConversationScreen> {
  final ApiService _apiService = ApiService();

  final TextEditingController _messageController =
  TextEditingController();

  List<dynamic> messages = [];

  bool isLoading = true;
  bool isSending = false;

  static const Color primaryColor = Color(0xFF315BCE);
  static const Color darkColor = Color(0xFF1C2850);

  @override
  void initState() {
    super.initState();
    loadMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  // LOAD MESSAGES
  Future<void> loadMessages() async {
    try {
      final response = await _apiService.get(
        '/api/chats/admin/${widget.userId}',
      );

      final responseData = response.data;

      List<dynamic> loadedMessages = [];

      if (responseData is List) {
        loadedMessages = responseData;
      } else if (responseData is Map) {
        final data = responseData['data'];

        if (data is List) {
          loadedMessages = data;
        } else if (data is Map &&
            data['messages'] is List) {
          loadedMessages = data['messages'];
        } else if (responseData['messages'] is List) {
          loadedMessages = responseData['messages'];
        }
      }

      if (!mounted) return;

      setState(() {
        messages = loadedMessages;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load messages: $e'),
        ),
      );
    }
  }

  // SEND MESSAGE
  Future<void> sendMessage() async {
    final message = _messageController.text.trim();

    if (message.isEmpty || isSending) return;

    setState(() {
      isSending = true;
    });

    try {
      await _apiService.post(
        '/api/chats/admin/${widget.userId}',
        {
          'message': message,
        },
      );

      _messageController.clear();

      await loadMessages();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Message sending failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSending = false;
        });
      }
    }
  }

  // MESSAGE BUBBLE
  Widget buildMessageBubble(Map<String, dynamic> message) {
    final sender =
        message['sender']?.toString().toLowerCase() ?? '';

    final isAdmin = sender == 'admin';

    final messageText =
        message['message']?.toString() ?? '';

    return Align(
      alignment: isAdmin
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: isAdmin ? primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          messageText,
          style: TextStyle(
            color: isAdmin ? Colors.white : darkColor,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: darkColor,
        ),
        title: Text(
          widget.customerName,
          style: const TextStyle(
            color: darkColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            )
                : messages.isEmpty
                ? const Center(
              child: Text(
                'No messages available.',
                style: TextStyle(color: Colors.grey),
              ),
            )
                : ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message =
                messages[messages.length - 1 - index];

                if (message is Map) {
                  return buildMessageBubble(
                    Map<String, dynamic>.from(message),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 15),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      filled: true,
                      fillColor: const Color(0xFFF5F7FC),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: primaryColor,
                  child: IconButton(
                    onPressed: isSending ? null : sendMessage,
                    icon: isSending
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : const Icon(
                      Icons.send,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}