import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'admin_conversation_screen.dart';

class AdminChatScreen extends StatefulWidget {
  const AdminChatScreen({super.key});

  @override
  State<AdminChatScreen> createState() => _AdminChatScreenState();
}

class _AdminChatScreenState extends State<AdminChatScreen> {
  static const String baseUrl = 'http://10.0.2.2:3000';

  final FlutterSecureStorage _storage =
  const FlutterSecureStorage();

  late final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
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
      // Retrieve Admin JWT Token
      final token = await _storage.read(
        key: 'admin_token',
      );

      if (token == null || token.isEmpty) {
        throw Exception(
          'Admin session expired. Please login again.',
        );
      }

      // Fetch conversations using authenticated endpoint
      final response = await _dio.get(
        '/api/chats/admin/conversations',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      final responseData = response.data;

      if (responseData is! Map ||
          responseData['success'] != true) {
        throw Exception(
          responseData is Map
              ? responseData['message']?.toString() ??
              'Unable to load conversations.'
              : 'Invalid server response.',
        );
      }

      final data = responseData['data'];

      if (data is! List) {
        throw Exception(
          'Invalid conversation data received.',
        );
      }

      if (!mounted) return;

      setState(() {
        conversations = data;
        isLoading = false;
        errorMessage = null;
      });
    } on DioException catch (e) {
      if (!mounted) return;

      String message = 'Unable to connect to the server.';

      if (e.response?.statusCode == 401) {
        message = 'Admin session expired. Please login again.';
      } else if (e.response?.statusCode == 403) {
        message = 'You are not authorized to access conversations.';
      } else if (e.response?.statusCode == 500) {
        message = 'Server error. Please try again.';
      }

      setState(() {
        isLoading = false;
        errorMessage = message;
      });

      debugPrint('Conversation API Error: ${e.message}');
      debugPrint('Server Response: ${e.response?.data}');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString().replaceFirst(
          'Exception: ',
          '',
        );
      });

      debugPrint('Conversation Error: $e');
    }
  }

  // Open individual customer conversation
  Future<void> _openConversation(String userId) async {
    if (userId.isEmpty || userId == 'Unknown') return;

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
            onPressed: isLoading ? null : _loadConversations,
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

    // Loading State
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF315BCE),
        ),
      );
    }

    // Error State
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

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 25,
              ),
              child: Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: _loadConversations,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    // Empty State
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

    // Conversation List
    return RefreshIndicator(
      onRefresh: _loadConversations,

      child: ListView.separated(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),

        itemCount: conversations.length,

        separatorBuilder: (_, _) =>
        const SizedBox(height: 10),

        itemBuilder: (context, index) {
          final conversation = conversations[index];

          // MongoDB aggregation returns userId as _id
          final userId = (
              conversation['_id'] ??
                  conversation['userId'] ??
                  'Unknown'
          ).toString();

          // Backend field is lastMessage
          final latestMessage =
              conversation['lastMessage']?.toString() ?? '';

          // Unread message count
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
                  latestMessage.isEmpty
                      ? 'No messages'
                      : latestMessage,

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