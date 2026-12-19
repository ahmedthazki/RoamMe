
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import 'admin_conversation_screen.dart';

class AdminChatScreen extends StatefulWidget {
  const AdminChatScreen({super.key});

  @override
  State<AdminChatScreen> createState() => _AdminChatScreenState();
}

class _AdminChatScreenState extends State<AdminChatScreen> {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'http://10.0.2.2:3000',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  List<dynamic> conversations = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  // Load customer conversations from backend
  Future<void> _loadConversations() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response =
      await _dio.get('/api/chats/conversations');

      if (response.data['success'] == true) {
        if (!mounted) return;

        setState(() {
          conversations = response.data['data'] ?? [];
          isLoading = false;
        });
      } else {
        throw Exception('Unable to load conversations');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage =
        'Unable to load customer conversations.';
      });

      debugPrint('Conversation Error: $e');
    }
  }

  // Open individual customer conversation
  Future<void> _openConversation(String userId) async {
    if (userId == 'Unknown') return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminConversationScreen(
          userId: userId,
        ),
      ),
    );

    if (mounted) {
      _loadConversations();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF1C2850),
        ),
        title: const Text(
          'Customer Support',
          style: TextStyle(
            color: Color(0xFF1C2850),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadConversations,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Customer Conversations',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1C2850),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${conversations.length} conversations',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _buildConversationList(),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationList() {
    // Loading state
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF315BCE),
        ),
      );
    }

    // Error state
    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 45,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            Text(errorMessage!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loadConversations,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    // Empty state
    if (conversations.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 60,
              color: Colors.grey,
            ),
            SizedBox(height: 15),
            Text(
              'No Customer Conversations',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1C2850),
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Customer messages will appear here.',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    // Conversation list
    return RefreshIndicator(
      onRefresh: _loadConversations,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        itemCount: conversations.length,
        separatorBuilder: (_, __) =>
        const SizedBox(height: 10),

        itemBuilder: (context, index) {
          final conversation = conversations[index];

          // FIX: Get customer ID from MongoDB aggregation.
          final userId = (
              conversation['_id'] ??
                  conversation['userId'] ??
                  'Unknown'
          ).toString();

          final latestMessage =
              conversation['latestMessage']?.toString() ?? '';

          final unreadCount =
              int.tryParse(
                conversation['unreadCount']?.toString() ?? '0',
              ) ?? 0;

          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: const Color(0xFFE8ECF4),
              ),
            ),

            child: ListTile(
              contentPadding: const EdgeInsets.all(14),

              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE8EEFF),
                child: Icon(
                  Icons.person_outline,
                  color: Color(0xFF315BCE),
                ),
              ),

              title: Text(
                userId == 'Unknown'
                    ? 'Customer Unknown'
                    : 'Customer $userId',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1C2850),
                ),
              ),

              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  latestMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              trailing: unreadCount > 0
                  ? CircleAvatar(
                radius: 13,
                backgroundColor:
                const Color(0xFF315BCE),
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

              onTap: () {
                _openConversation(userId);
              },
            ),
          );
        },
      ),
    );
  }
}
