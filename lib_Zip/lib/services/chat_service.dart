
import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class ChatService {
  static const String serverUrl = 'http://10.92.113.82:3000';

  IO.Socket? _socket;

  final StreamController<Map<String, dynamic>>
  _messageController =
  StreamController<Map<String, dynamic>>.broadcast();

  final StreamController<String> _errorController =
  StreamController<String>.broadcast();

  final StreamController<bool> _connectionController =
  StreamController<bool>.broadcast();

  Stream<Map<String, dynamic>> get messages =>
      _messageController.stream;

  Stream<String> get errors =>
      _errorController.stream;

  Stream<bool> get connectionStatus =>
      _connectionController.stream;

  bool get isConnected => _socket?.connected ?? false;

  void connect(String userId) {
    if (_socket != null) {
      disconnect();
    }

    _socket = IO.io(
      serverUrl,
      IO.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(10)
          .setReconnectionDelay(2000)
          .build(),
    );

    _socket!.onConnect((_) {
      print('Connected to RoamMe Chat Server');

      if (!_connectionController.isClosed) {
        _connectionController.add(true);
      }

      _socket!.emit('join_chat', userId);
    });

    _socket!.on('receive_message', (data) {
      if (data is Map) {
        if (!_messageController.isClosed) {
          _messageController.add(
            Map<String, dynamic>.from(data),
          );
        }
      }
    });

    _socket!.on('message_error', (data) {
      final error = data is Map
          ? data['message']?.toString() ?? 'Message error'
          : 'Message error';

      if (!_errorController.isClosed) {
        _errorController.add(error);
      }
    });

    _socket!.onConnectError((error) {
      if (!_connectionController.isClosed) {
        _connectionController.add(false);
      }

      if (!_errorController.isClosed) {
        _errorController.add('Connection error: $error');
      }

      print('Socket connection error: $error');
    });

    _socket!.onDisconnect((_) {
      if (!_connectionController.isClosed) {
        _connectionController.add(false);
      }

      print('Disconnected from Chat Server');
    });

    _socket!.on('reconnect_attempt', (_) {
      if (!_connectionController.isClosed) {
        _connectionController.add(false);
      }
    });

    _socket!.connect();
  }

  void joinChat(String userId) {
    if (isConnected) {
      _socket!.emit('join_chat', userId);
    }
  }

  void sendMessage({
    required String userId,
    required String sender,
    required String message,
  }) {
    if (!isConnected) {
      if (!_errorController.isClosed) {
        _errorController.add(
          'Chat server is not connected',
        );
      }
      return;
    }

    _socket!.emit('send_message', {
      'userId': userId,
      'sender': sender,
      'message': message,
    });
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;

    if (!_connectionController.isClosed) {
      _connectionController.add(false);
    }
  }

  void dispose() {
    disconnect();

    _messageController.close();
    _errorController.close();
    _connectionController.close();
  }
}
