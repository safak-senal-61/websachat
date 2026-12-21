import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app/app_api.dart';
import '../../../core/network/api_client.dart';
import '../../realtime/realtime_client.dart';
import '../domain/call_mode.dart';

@immutable
class CallInvite {
  const CallInvite({required this.from, required this.room});

  final String from;
  final RoomCode room;

  static CallInvite? tryParse(RealtimeMessage message) {
    final payload = message.payload;
    if (payload is! Map<String, dynamic> || payload['type'] != 'call_invite') {
      return null;
    }
    final room = RoomCode.tryParse('${payload['room']}');
    return room == null ? null : CallInvite(from: message.from, room: room);
  }
}

enum RingResult { sent, offline, noConnection }

final callInvitesProvider = Provider<CallInvites>(
  (ref) => CallInvites(
    ref.watch(apiClientProvider),
    ref.watch(realtimeClientProvider),
    ref.watch(appApiProvider),
  ),
);

class CallInvites {
  const CallInvites(this._api, this._realtime, this._appApi);

  final ApiClient _api;
  final RealtimeClient _realtime;
  final AppApi _appApi;

  /// Resolves a handle to a user id.
  Future<String?> lookup(String handle) async {
    final clean = handle.trim().replaceFirst('@', '').toLowerCase();
    if (clean.isEmpty) return null;
    try {
      final profile = await _api.getJson('/v1/profiles/$clean');
      return profile['id'] as String?;
    } on ApiException catch (error) {
      if (error.status == 404) return null;
      rethrow;
    }
  }

  /// Sends the invite and waits briefly for an `undelivered` answer.
  Future<RingResult> ring(String userId, RoomCode room) async {
    if (!_realtime.isConnected) return RingResult.noConnection;
    final undelivered = _realtime.undelivered
        .firstWhere((id) => id == userId)
        .then((_) => true)
        .timeout(const Duration(seconds: 2), onTimeout: () => false);
    unawaited(
      _appApi
          .call('call_notify', {'to_user': userId, 'room': room.value})
          .then<void>((_) {}, onError: (Object _) {}),
    );
    _realtime.send(userId, {'type': 'call_invite', 'room': room.value});
    return await undelivered ? RingResult.offline : RingResult.sent;
  }
}
