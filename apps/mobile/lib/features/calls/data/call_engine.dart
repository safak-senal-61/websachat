import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/call_credentials.dart';
import '../domain/call_mode.dart';
import 'agora_call_engine.dart';
import 'realtimekit_call_engine.dart';

@immutable
class RemotePeer {
  const RemotePeer({
    required this.id,
    required this.name,
    this.hasVideo = false,
    this.hasAudio = true,
  });

  /// Provider specific id (Agora uid or RealtimeKit participant id).
  final String id;
  final String name;
  final bool hasVideo;
  final bool hasAudio;
}

@immutable
class MediaState {
  const MediaState({
    this.connected = false,
    this.micOn = false,
    this.cameraOn = false,
    this.canPublish = true,
    this.peers = const [],
    this.error,
  });

  final bool connected;
  final bool micOn;
  final bool cameraOn;

  /// False for broadcast audience members.
  final bool canPublish;
  final List<RemotePeer> peers;
  final String? error;

  MediaState copyWith({
    bool? connected,
    bool? micOn,
    bool? cameraOn,
    bool? canPublish,
    List<RemotePeer>? peers,
    String? error,
  }) => MediaState(
    connected: connected ?? this.connected,
    micOn: micOn ?? this.micOn,
    cameraOn: cameraOn ?? this.cameraOn,
    canPublish: canPublish ?? this.canPublish,
    peers: peers ?? this.peers,
    error: error ?? this.error,
  );
}

/// Media transport. The API only issues credentials; audio and video go
/// straight to Agora or RealtimeKit, never through the Rust API.
abstract class CallEngine {
  /// Live media state; widgets listen to it.
  ValueListenable<MediaState> get state;

  /// [publish] is false for broadcast audience (receive only).
  Future<void> join(
    CallCredentials credentials,
    CallMode mode, {
    required bool publish,
    required String displayName,
  });

  Future<void> setMic(bool on);
  Future<void> setCamera(bool on);
  Future<void> switchCamera();

  /// Promotes/demotes the local participant between speaking and listening.
  Future<void> setPublish(bool publish);
  Future<void> leave();

  Widget localView();
  Widget remoteView(RemotePeer peer);
}

/// Picks the engine that matches the provider the server chose.
class CallEngineFactory {
  const CallEngineFactory();

  CallEngine create(CallProvider provider) => switch (provider) {
    CallProvider.agora => AgoraCallEngine(),
    CallProvider.realtimekit => RealtimeKitCallEngine(),
  };
}

final callEngineFactoryProvider = Provider<CallEngineFactory>(
  (ref) => const CallEngineFactory(),
);
