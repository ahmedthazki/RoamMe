import 'dart:async';

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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

  final TextEditingController _messageController =
  TextEditingController();

  final ScrollController _scrollController =
  ScrollController();

  List<Map<String, dynamic>> messages = [];

  bool isLoading = true;
  bool isSending = false;

  String? errorMessage;

  Timer? _refreshTimer;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();

    _loadMessages();

    // Refresh messages periodically
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
          (_) {
        if (!isLoading && !_isRefreshing) {
          _loadMessages(silent: true);
        }
      },
    );
  }

  // Get Admin JWT Token
  Future<String> _getToken() async {
    final token = await _storage.read(
      key: 'admin_token',
    );

    if (token == null || token.isEmpty) {
      throw Exception(
        'Admin session expired. Please login again.',
      );
    }

    return token;
  }

  // Common Authorization Headers
  Future<Options> _authOptions() async {
    final token = await _getToken();

    return Options(
      headers: {
        'Authorization': 'Bearer $token',
      },
    );
  }

  // Load Previous Messages
  Future<void> _loadMessages({
    bool silent = false,
  }) async {

    if (!mounted || _isRefreshing) return;

    _isRefreshing = true;

    if (!silent) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final options = await _authOptions();

      // Correct backend endpoint
      final response = await _dio.get(
        '/api/chats/admin/${widget.userId}',
        options: options,
      );

      final responseData = response.data;

      if (responseData is! Map ||
          responseData['success'] != true) {
        throw Exception(
          responseData is Map
              ? responseData['message']?.toString() ??
              'Unable to load messages.'
              : 'Invalid server response.',
        );
      }

      final data = responseData['data'];

      if (data is! List) {
        throw Exception(
          'Invalid message data received.',
        );
      }

      final loadedMessages = data
          .whereType<Map>()
          .map(
            (item) => Map<String, dynamic>.from(item),
      )
          .toList();

      if (!mounted) return;

      final oldCount = messages.length;

      setState(() {
        messages = loadedMessages;
        isLoading = false;
        errorMessage = null;
      });

      // Mark customer messages as read
      await _markMessagesAsRead();

      if (loadedMessages.length != oldCount || !silent) {
        _scrollToBottom();
      }

    } on DioException catch (e) {

      if (!mounted) return;

      String message = 'Unable to load messages.';

      if (e.response?.statusCode == 401) {
        message = 'Admin session expired. Please login again.';
      } else if (e.response?.statusCode == 403) {
        message = 'You are not authorized to view these messages.';
      } else if (e.response?.statusCode == 404) {
        message = 'Conversation endpoint not found.';
      } else if (e.response?.statusCode == 500) {
        message = 'Server error. Please try again.';
      }

      if (!silent) {
        setState(() {
          isLoading = false;
          errorMessage = message;
        });
      }

      debugPrint('Message API Error: ${e.message}');
      debugPrint('Server Response: ${e.response?.data}');

    } catch (e) {

      if (!mounted) return;

      if (!silent) {
        setState(() {
          isLoading = false;
          errorMessage = e.toString().replaceFirst(
            'Exception: ',
            '',
          );
        });
      }

      debugPrint('Message Loading Error: $e');

    } finally {
      _isRefreshing = false;
    }
  }

  // Mark Customer Messages as Read
  Future<void> _markMessagesAsRead() async {
    try {
      final options = await _authOptions();

      await _dio.patch(
        '/api/chats/admin/${widget.userId}/read',
        options: options,
      );

    } catch (e) {
      debugPrint('Mark Read Error: $e');
    }
  }

  // Send Admin Reply
  Future<void> _sendMessage() async {

    final message = _messageController.text.trim();

    if (message.isEmpty || isSending) return;

    setState(() {
      isSending = true;
    });

    try {
      final options = await _authOptions();

      // Correct backend POST endpoint
      final response = await _dio.post(
        '/api/chats/admin/${widget.userId}',
        data: {
          'message': message,
        },
        options: options,
      );

      final responseData = response.data;

      if (responseData is! Map ||
          responseData['success'] != true) {
        throw Exception(
          responseData is Map
              ? responseData['message']?.toString() ??
              'Message sending failed.'
              : 'Invalid server response.',
        );
      }

      _messageController.clear();

      await _loadMessages(silent: true);

      if (mounted) {
        _scrollToBottom();
      }

    } on DioException catch (e) {

      if (!mounted) return;

      String message = 'Message sending failed.';

      if (e.response?.statusCode == 401) {
        message = 'Admin session expired. Please login again.';
      } else if (e.response?.statusCode == 403) {
        message = 'You are not authorized to send messages.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );

      debugPrint('Send Message API Error: ${e.response?.data}');

    } catch (e) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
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

  // Scroll to Latest Message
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
    _refreshTimer?.cancel();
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
                : errorMessage != null
                ? Center(
              child: Column(
                mainAxisAlignment:
                MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    errorMessage!,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      _loadMessages();
                    },
                    child: const Text('Try Again'),
                  ),
                ],
              ),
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
                      enabled: !isSending,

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