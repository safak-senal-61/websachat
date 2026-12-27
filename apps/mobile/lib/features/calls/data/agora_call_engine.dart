import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../domain/call_credentials.dart';
import '../domain/call_mode.dart';
import 'call_engine.dart';

class AgoraCallEngine implements CallEngine {
  final _state = ValueNotifier(const MediaState());
  RtcEngine? _engine;
  RtcEngineEventHandler? _handler;
  String? _channel;
  CallMode? _mode;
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

    // One long-lived engine for the whole app: a fresh initialize + release on
    // every join is slow and was leaving the SDK unusable on the second join.
    final engine = await _SharedAgora.acquire(appId);
    _engine = engine;
    _channel = credentials.channel;
    _mode = mode;
    _state.value = MediaState(canPublish: publish, speakerphoneOn: true);
    final joined = Completer<void>();

    final handler = RtcEngineEventHandler(
      onJoinChannelSuccess: (connection, elapsed) {
        if (!joined.isCompleted) joined.complete();
        _state.value = _state.value.copyWith(
          connected: true,
          micOn: publish,
          cameraOn: publish && mode.hasVideo,
          canPublish: publish,
        );
      },
      onRejoinChannelSuccess: (connection, elapsed) {
        if (!joined.isCompleted) joined.complete();
        _state.value = _state.value.copyWith(connected: true);
      },
      onConnectionStateChanged: (connection, state, reason) {
        if (state == ConnectionStateType.connectionStateConnected) {
          _state.value = _state.value.copyWith(connected: true);
        } else if (state == ConnectionStateType.connectionStateFailed ||
            state == ConnectionStateType.connectionStateDisconnected) {
          _state.value = _state.value.copyWith(connected: false);
        }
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
      onRemoteAudioStateChanged:
          (connection, remoteUid, state, reason, elapsed) {
            final peer = _peers[remoteUid];
            if (peer == null) return;
            final muted =
                state == RemoteAudioState.remoteAudioStateStopped ||
                state == RemoteAudioState.remoteAudioStateFrozen;
            _peers[remoteUid] = RemotePeer(
              id: peer.id,
              name: peer.name,
              hasAudio: !muted,
              hasVideo: peer.hasVideo,
              isSpeaking: muted ? false : peer.isSpeaking,
              isMuted: muted,
            );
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
              isSpeaking: peer.isSpeaking,
              isMuted: peer.isMuted,
            );
            _publishPeers();
          },
      onAudioVolumeIndication:
          (connection, speakers, speakerNumber, totalVolume) {
            var localSpeaking = false;
            var changed = false;
            final active = <int>{};
            for (final s in speakers) {
              final uid = s.uid ?? 0;
              final speaking = (s.volume ?? 0) > 12 || (s.vad ?? 0) == 1;
              if (uid == 0) {
                localSpeaking = speaking && _state.value.micOn;
              } else if (speaking) {
                active.add(uid);
              }
            }
            for (final entry in _peers.entries) {
              final peer = entry.value;
              final speaking = active.contains(entry.key) && !peer.isMuted;
              if (peer.isSpeaking != speaking) {
                _peers[entry.key] = RemotePeer(
                  id: peer.id,
                  name: peer.name,
                  hasAudio: peer.hasAudio,
                  hasVideo: peer.hasVideo,
                  isSpeaking: speaking,
                  isMuted: peer.isMuted,
                );
                changed = true;
              }
            }
            if (localSpeaking != _state.value.localSpeaking || changed) {
              _state.value = _state.value.copyWith(
                localSpeaking: localSpeaking,
                peers: changed ? _peers.values.toList() : null,
              );
            }
          },
      onError: (code, message) {
        if (!joined.isCompleted && code != ErrorCodeType.errOk) {
          // Non-fatal warnings may fire during join; let timeout guard fatal errors.
        }
        _state.value = _state.value.copyWith(error: 'agora:$code');
      },
    );
    _handler = handler;
    engine.registerEventHandler(handler);

    // A previous leave that timed out can still hold the engine in a channel;
    // joining again would return -17 until that channel is released.
    if (_SharedAgora.joined) {
      try {
        await engine.leaveChannel();
      } on Object {
        // The engine already left or is shutting down.
      }
      _SharedAgora.joined = false;
    }

    await engine.enableAudioVolumeIndication(
      interval: 250,
      smooth: 3,
      reportVad: true,
    );
    try {
      await engine.setDefaultAudioRouteToSpeakerphone(true);
    } on Object {
      // Non-fatal: speaker route can also be applied after joining.
    }
    if (mode.hasVideo) {
      await engine.enableVideo();
      if (publish) await engine.startPreview();
    } else {
      await engine.disableVideo();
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
    _SharedAgora.joined = true;
    await joined.future.timeout(const Duration(seconds: 8));
    try {
      await engine.setEnableSpeakerphone(true);
    } on Object {
      // Non-fatal if device audio route is already active.
    }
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
  Future<void> setPublish(bool publish) async {
    final engine = _engine;
    if (engine == null) return;
    await engine.updateChannelMediaOptions(
      ChannelMediaOptions(
        clientRoleType: publish
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        publishMicrophoneTrack: publish,
        publishCameraTrack: publish && _state.value.cameraOn,
        autoSubscribeAudio: true,
        autoSubscribeVideo: _mode?.hasVideo ?? false,
      ),
    );
    await engine.muteLocalAudioStream(!publish);
    _state.value = _state.value.copyWith(
      canPublish: publish,
      micOn: publish,
      cameraOn: publish ? _state.value.cameraOn : false,
    );
  }

  @override
  Future<void> setSpeakerphone(bool on) async {
    await _engine?.setEnableSpeakerphone(on);
    _state.value = _state.value.copyWith(speakerphoneOn: on);
  }

  @override
  Future<void> leave() async {
    final engine = _engine;
    final handler = _handler;
    _engine = null;
    _handler = null;
    _channel = null;
    _mode = null;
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
      // Releasing the channel below still clears the session state.
    } finally {
      if (handler != null) engine.unregisterEventHandler(handler);
      _SharedAgora.joined = false;
    }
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

/// Keeps one initialized Agora engine for the app lifetime.
class _SharedAgora {
  static RtcEngine? _engine;
  static String? _appId;
  static Future<RtcEngine>? _pending;
  static bool joined = false;

  static Future<RtcEngine> acquire(String appId) {
    final engine = _engine;
    if (engine != null && _appId == appId) return Future.value(engine);
    final pending = _pending;
    if (pending != null) return pending;
    final future = _create(appId);
    _pending = future;
    return future.whenComplete(() {
      _pending = null;
    });
  }

  static Future<RtcEngine> _create(String appId) async {
    final old = _engine;
    _engine = null;
    _appId = null;
    joined = false;
    if (old != null) {
      try {
        await old.leaveChannel();
      } on Object {
        // The old session is already gone.
      }
      try {
        await old.release();
      } on Object {
        // Nothing else to free.
      }
    }
    final engine = createAgoraRtcEngine();
    await engine.initialize(
      RtcEngineContext(
        appId: appId,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      ),
    );
    await engine.enableAudio();
    _engine = engine;
    _appId = appId;
    return engine;
  }
}
