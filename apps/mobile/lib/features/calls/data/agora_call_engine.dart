import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../domain/call_credentials.dart';
import '../domain/call_mode.dart';
import 'call_engine.dart';

class AgoraCallEngine implements CallEngine {
  final _state = ValueNotifier(const MediaState());
  RtcEngine? _engine;
  String? _channel;
  final _peers = <int, RemotePeer>{};

  @override
  ValueListenable<MediaState> get state => _state;

  @override
  Future<void> join(
    CallCredentials credentials,
    CallMode mode, {
    required bool publish,
    required String displayName,
  }) async {
    final appId = credentials.agoraAppId;
    final token = credentials.agoraToken;
    final uid = credentials.agoraUid;
    if (appId == null || token == null || uid == null) {
      throw StateError('Agora credentials missing');
    }
    final engine = createAgoraRtcEngine();
    _engine = engine;
    _channel = credentials.channel;
    await engine.initialize(
      RtcEngineContext(
        appId: appId,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      ),
    );
    engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          _state.value = _state.value.copyWith(connected: true);
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          _peers[remoteUid] = RemotePeer(
            id: '$remoteUid',
            name: 'Katılımcı $remoteUid',
          );
          _publishPeers();
        },
        onUserOffline: (connection, remoteUid, reason) {
          _peers.remove(remoteUid);
          _publishPeers();
        },
        onRemoteVideoStateChanged:
            (connection, remoteUid, state, reason, elapsed) {
              final peer = _peers[remoteUid];
              if (peer == null) return;
              _peers[remoteUid] = RemotePeer(
                id: peer.id,
                name: peer.name,
                hasAudio: peer.hasAudio,
                hasVideo: state == RemoteVideoState.remoteVideoStateDecoding,
              );
              _publishPeers();
            },
        onError: (code, message) {
          _state.value = _state.value.copyWith(error: 'agora:$code');
        },
      ),
    );
    await engine.enableAudio();
    if (mode.hasVideo) {
      await engine.enableVideo();
      if (publish) await engine.startPreview();
    }
    await engine.joinChannel(
      token: token,
      channelId: credentials.channel,
      uid: uid,
      options: ChannelMediaOptions(
        clientRoleType: publish
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        publishMicrophoneTrack: publish,
        publishCameraTrack: publish && mode.hasVideo,
        autoSubscribeAudio: true,
        autoSubscribeVideo: mode.hasVideo,
      ),
    );
    _state.value = _state.value.copyWith(
      micOn: publish,
      cameraOn: publish && mode.hasVideo,
      canPublish: publish,
    );
  }

  void _publishPeers() {
    _state.value = _state.value.copyWith(peers: _peers.values.toList());
  }

  @override
  Future<void> setMic(bool on) async {
    await _engine?.muteLocalAudioStream(!on);
    _state.value = _state.value.copyWith(micOn: on);
  }

  @override
  Future<void> setCamera(bool on) async {
    await _engine?.muteLocalVideoStream(!on);
    _state.value = _state.value.copyWith(cameraOn: on);
  }

  @override
  Future<void> switchCamera() async => _engine?.switchCamera();

  @override
  Future<void> leave() async {
    final engine = _engine;
    _engine = null;
    _peers.clear();
    _state.value = const MediaState();
    if (engine == null) return;
    try {
      await engine.stopPreview();
    } on Object {
      // Preview may not have been started.
    }
    try {
      await engine.leaveChannel();
    } on Object {
      // Release below still frees the engine.
    }
    await engine.release();
  }

  @override
  Widget localView() {
    final engine = _engine;
    if (engine == null) return const SizedBox.shrink();
    return AgoraVideoView(
      controller: VideoViewController(
        rtcEngine: engine,
        canvas: const VideoCanvas(uid: 0),
      ),
    );
  }

  @override
  Widget remoteView(RemotePeer peer) {
    final engine = _engine;
    final channel = _channel;
    if (engine == null || channel == null) return const SizedBox.shrink();
    return AgoraVideoView(
      controller: VideoViewController.remote(
        rtcEngine: engine,
        canvas: VideoCanvas(uid: int.parse(peer.id)),
        connection: RtcConnection(channelId: channel),
      ),
    );
  }
}
