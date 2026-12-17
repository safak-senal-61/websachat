import 'package:flutter/foundation.dart';

enum CallProvider {
  agora,
  realtimekit;

  static CallProvider parse(String value) => switch (value) {
    'agora' => CallProvider.agora,
    'realtimekit' => CallProvider.realtimekit,
    _ => throw FormatException('Unknown call provider: $value'),
  };
}

/// What the app needs to join a call; produced by `/v1/calls*`.
@immutable
class CallCredentials {
  const CallCredentials({
    required this.channel,
    required this.provider,
    required this.expiresIn,
    this.agoraAppId,
    this.agoraUid,
    this.agoraToken,
    this.rtkMeetingId,
    this.rtkAuthToken,
  });

  factory CallCredentials.fromJson(Map<String, dynamic> json) {
    final provider = CallProvider.parse(json['provider'] as String);
    final agora = json['agora'] as Map<String, dynamic>?;
    final rtk = json['realtimekit'] as Map<String, dynamic>?;
    if (provider == CallProvider.agora && agora == null ||
        provider == CallProvider.realtimekit && rtk == null) {
      throw const FormatException('Missing provider credentials');
    }
    return CallCredentials(
      channel: json['channel'] as String,
      provider: provider,
      expiresIn: (json['expires_in'] as num).toInt(),
      agoraAppId: agora?['app_id'] as String?,
      agoraUid: (agora?['uid'] as num?)?.toInt(),
      agoraToken: agora?['token'] as String?,
      rtkMeetingId: rtk?['meeting_id'] as String?,
      rtkAuthToken: rtk?['auth_token'] as String?,
    );
  }

  final String channel;
  final CallProvider provider;
  final int expiresIn;
  final String? agoraAppId;
  final int? agoraUid;
  final String? agoraToken;
  final String? rtkMeetingId;
  final String? rtkAuthToken;
}
