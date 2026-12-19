import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_controller.dart';
import '../../core/config/api_config.dart';

@immutable
class RealtimeMessage {
  const RealtimeMessage({required this.from, required this.payload});

  final String from;
  final Object? payload;
}

final realtimeClientProvider = Provider<RealtimeClient>((ref) {
  final client = RealtimeClient(
    tokenProvider: () =>
        ref.read(sessionControllerProvider.notifier).accessToken(),
  );
  ref.onDispose(client.close);
  return client;
});

/// Connection to `GET /v1/realtime` (messages and presence). Reconnects with
/// capped exponential backoff until [close] is called.
class RealtimeClient {
  RealtimeClient({required this.tokenProvider});

  final Future<String?> Function() tokenProvider;
  final _messages = StreamController<RealtimeMessage>.broadcast();
  final _undelivered = StreamController<String>.broadcast();
  final _pending = <String, Completer<Map<String, bool>>>{};
  WebSocket? _socket;
  bool _closed = false;
  int _attempt = 0;

  Stream<RealtimeMessage> get messages => _messages.stream;

  /// Recipient ids whose last message found no open socket.
  Stream<String> get undelivered => _undelivered.stream;

  bool get isConnected => _socket != null;

  Future<void> connect() async {
    while (!_closed) {
      final token = await tokenProvider();
      if (token == null) return;
      try {
        final socket = await WebSocket.connect(
          ApiConfig.realtime().toString(),
          headers: {'authorization': 'Bearer $token'},
        );
        _socket = socket;
        _attempt = 0;
        await for (final frame in socket) {
          if (frame is String) _handle(frame);
        }
      } on Object {
        // fall through to reconnect
      }
      _socket = null;
      if (_closed) return;
      _attempt++;
      await Future<void>.delayed(
        Duration(seconds: (1 << _attempt.clamp(0, 5)).clamp(1, 30)),
      );
    }
  }

  /// Returns false when the socket is down.
  bool send(String to, Object payload) {
    final socket = _socket;
    if (socket == null) return false;
    socket.add(jsonEncode({'type': 'send', 'to': to, 'payload': payload}));
    return true;
  }

  /// Broadcasts a payload to multiple online users (e.g. room reactions/games).
  bool broadcast(List<String> users, Object payload) {
    final socket = _socket;
    if (socket == null || users.isEmpty) return false;
    socket.add(jsonEncode({
      'type': 'broadcast',
      'users': users,
      'payload': payload,
    }));
    return true;
  }

  Future<Map<String, bool>> presence(List<String> users) {
    final socket = _socket;
    if (socket == null) return Future.value({for (final u in users) u: false});
    final completer = Completer<Map<String, bool>>();
    _pending['presence'] = completer;
    socket.add(jsonEncode({'type': 'presence', 'users': users}));
    return completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => {for (final u in users) u: false},
    );
  }

  void _handle(String frame) {
    final json = jsonDecode(frame);
    if (json is! Map<String, dynamic>) return;
    switch (json['type']) {
      case 'message':
        _messages.add(
          RealtimeMessage(
            from: json['from'] as String,
            payload: json['payload'],
          ),
        );
      case 'undelivered':
        _undelivered.add(json['to'] as String);
      case 'presence':
        final online = (json['online'] as Map<String, dynamic>).map(
          (key, value) => MapEntry(key, value == true),
        );
        _pending.remove('presence')?.complete(online);
    }
  }

  Future<void> close() async {
    _closed = true;
    await _socket?.close();
    await _messages.close();
    await _undelivered.close();
  }
}
