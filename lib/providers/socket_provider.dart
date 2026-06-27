import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../core/constants.dart';

enum SocketStatus { disconnected, connecting, connected }

class SocketService {
  io.Socket? _socket;
  final _statusController = StreamController<SocketStatus>.broadcast();
  Stream<SocketStatus> get statusStream => _statusController.stream;

  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get messageStream => _messageController.stream;

  final _eventController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get eventStream => _eventController.stream;

  io.Socket? get socket => _socket;

  void connect() {
    if (_socket != null && _socket!.connected) return;

    _statusController.add(SocketStatus.connecting);

    _socket = io.io(
      kServerUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .setTimeout(10000)
          .build(),
    );

    _socket!.onConnect((_) {
      _statusController.add(SocketStatus.connected);
    });

    _socket!.onDisconnect((_) {
      _statusController.add(SocketStatus.disconnected);
    });

    _socket!.on('message', (data) {
      _messageController.add(Map<String, dynamic>.from(data));
    });

    // Forward all events
    for (final event in [
      'match_found',
      'partner_typing',
      'partner_left',
      'partner_disconnected',
      'partner_reconnected',
      'session_ended',
      'wait_message',
      'queue_timeout',
      'banned',
      'rating_saved',
      'report_result',
      'block_confirmed',
      'online_count', // Fix 3: live online user counter
    ]) {
      _socket!.on(event, (data) {
        _eventController.add({
          'event': event,
          'data': data is Map ? Map<String, dynamic>.from(data) : {},
        });
      });
    }

    _socket!.connect();
  }

  void emit(String event, Map<String, dynamic> data) {
    _socket?.emit(event, data);
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _statusController.add(SocketStatus.disconnected);
  }

  void dispose() {
    disconnect();
    _statusController.close();
    _messageController.close();
    _eventController.close();
  }
}

final socketServiceProvider = Provider<SocketService>((ref) {
  final service = SocketService();
  ref.onDispose(service.dispose);
  return service;
});
