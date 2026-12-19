import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as IO;

class ChatService {
  // Backend URL for Android Emulator
  static const String serverUrl = 'http://127.0.0.1:3000';

  IO.Socket? _socket;

  // Message Stream
  final StreamController<Map<String, dynamic>>
  _messageController =
  StreamController<Map<String, dynamic>>.broadcast();

  // Error Stream
  final StreamController<String> _errorController =
  StreamController<String>.broadcast();

  // Connection Status Stream
  final StreamController<bool> _connectionController =
  StreamController<bool>.broadcast();

  Stream<Map<String, dynamic>> get messages =>
      _messageController.stream;

  Stream<String> get errors =>
      _errorController.stream;

  Stream<bool> get connectionStatus =>
      _connectionController.stream;

  // Check Socket Connection
  bool get isConnected => _socket?.connected ?? false;

  // CONNECT TO CHAT SERVER
  void connect(String userId) {
    if (_socket != null) {
      disconnect();
    }

    _socket = IO.io(
      serverUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(10)
          .setReconnectionDelay(2000)
          .build(),
    );

    // Connection Successful
    _socket!.onConnect((_) {
      print('Connected to RoamMe Chat Server');

      if (!_connectionController.isClosed) {
        _connectionController.add(true);
      }

      // Join Customer Chat Room
      _socket!.emit('join_chat', userId);
    });

    // Receive Messages
    _socket!.on('receive_message', (data) {
      if (data is Map) {
        if (!_messageController.isClosed) {
          _messageController.add(
            Map<String, dynamic>.from(data),
          );
        }
      }
    });

    // Message Error
    _socket!.on('message_error', (data) {
      final error = data is Map
          ? data['message']?.toString() ?? 'Message error'
          : 'Message error';

      if (!_errorController.isClosed) {
        _errorController.add(error);
      }
    });

    // Connection Error
    _socket!.onConnectError((error) {
      print('Socket Connection Error: $error');

      if (!_connectionController.isClosed) {
        _connectionController.add(false);
      }

      if (!_errorController.isClosed) {
        _errorController.add(
          'Connection error: $error',
        );
      }
    });

    // Disconnected
    _socket!.onDisconnect((_) {
      print('Disconnected from RoamMe Chat Server');

      if (!_connectionController.isClosed) {
        _connectionController.add(false);
      }
    });

    // Reconnection Attempt
    _socket!.on('reconnect_attempt', (_) {
      print('Reconnecting to Chat Server...');

      if (!_connectionController.isClosed) {
        _connectionController.add(false);
      }
    });

    // Reconnection Successful
    _socket!.on('reconnect', (_) {
      print('Reconnected to RoamMe Chat Server');

      if (!_connectionController.isClosed) {
        _connectionController.add(true);
      }

      _socket!.emit('join_chat', userId);
    });

    // Start Connection
    _socket!.connect();
  }

  // JOIN CHAT ROOM
  void joinChat(String userId) {
    if (isConnected) {
      _socket!.emit('join_chat', userId);
    }
  }

  // SEND MESSAGE
  void sendMessage({
    required String userId,
    required String sender,
    required String message,
  }) {
    if (!isConnected) {
      if (!_errorController.isClosed) {
        _errorController.add(
          'Chat server is not connected.',
        );
      }

      return;
    }

    _socket!.emit('send_message', {
      'userId': userId,
      'sender': sender,
      'message': message,
    });

    print('Message sent successfully');
  }

  // DISCONNECT
  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();

    _socket = null;

    if (!_connectionController.isClosed) {
      _connectionController.add(false);
    }
  }

  // DISPOSE
  void dispose() {
    disconnect();

    _messageController.close();
    _errorController.close();
    _connectionController.close();
  }
}