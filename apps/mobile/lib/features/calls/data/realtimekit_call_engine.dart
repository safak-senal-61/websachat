import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:realtimekit_core/realtimekit_core.dart';
import 'package:realtimekit_core_platform_interface/realtimekit_core_platform_interface.dart';

import '../domain/call_credentials.dart';
import '../domain/call_mode.dart';
import 'call_engine.dart';

class RealtimeKitCallEngine implements CallEngine {
  final _state = ValueNotifier(const MediaState());
  RealtimekitClient? _client;
  _RoomListener? _room;
  _PeersListener? _peersListener;
  Completer<void>? _initDone;
  Completer<void>? _joined;
  Completer<void>? _left;
  bool _initStarted = false;
  final _remote = <String, RtkRemoteParticipant>{};

  @override
  ValueListenable<MediaState> get state => _state;

  @override
  Future<void> join(
    CallCredentials credentials,
    CallMode mode, {
    required bool publish,
    required String displayName,
  }) async {
    final token = credentials.rtkAuthToken;
    if (token == null) throw StateError('RealtimeKit credentials missing');
    // The native SDK behind RealtimekitClient is an app-wide singleton. A
    // second instance never delivers onMeetingInitCompleted again (measured on
    // a device: init hangs until the Dart timeout, ~12 s), so every rejoin
    // fails. Always reuse the one client and re-init it instead.
    final client = _SharedRtk.acquire();
    _client = client;
    final joined = Completer<void>();
    _joined = joined;
    final room = _RoomListener(this);
    final peersListener = _PeersListener(this);
    _room = room;
    _peersListener = peersListener;
    client.addMeetingRoomEventListener(room);
    client.addParticipantsEventListener(peersListener);

    final ready = Completer<void>();
    _initDone = ready;
    _initStarted = true;
    _log('init started');
    final info = RtkMeetingInfo(
      authToken: token,
      baseDomain: 'realtime.cloudflare.com',
      displayName: displayName,
      enableAudio: publish,
      enableVideo: publish && mode.hasVideo,
    );
    unawaited(
      RtkClientPlatform.instance
          .init(
            info,
            onSuccess: () {
              _log('platform.init onSuccess');
              if (!ready.isCompleted) ready.complete();
            },
            onError: (err) {
              _log('platform.init onError: ${err?.message}');
              if (!ready.isCompleted) {
                ready.completeError(
                  StateError('platform.init failed: ${err?.message}'),
                );
              }
            },
          )
          .catchError((Object e) {
            _log('platform.init threw: $e');
            if (!ready.isCompleted) ready.completeError(e);
          }),
    );
    await ready.future.timeout(const Duration(seconds: 12));
    _log('init completed, joining room');
    unawaited(
      RtkClientPlatform.instance
          .joinRoom(
            onSuccess: () {
              _log('platform.joinRoom onSuccess');
              if (!joined.isCompleted) joined.complete();
            },
            onError: (err) {
              _log('platform.joinRoom onError: ${err?.message}');
              if (!joined.isCompleted) {
                joined.completeError(
                  StateError('platform.joinRoom failed: ${err?.message}'),
                );
              }
            },
          )
          .catchError((Object e) {
            _log('platform.joinRoom threw: $e');
            if (!joined.isCompleted) joined.completeError(e);
          }),
    );
    await joined.future.timeout(const Duration(seconds: 12));
    _log('joined room');
    _state.value = _state.value.copyWith(
      connected: true,
      micOn: publish,
      cameraOn: publish && mode.hasVideo,
      canPublish: publish,
    );
    _refreshPeers();
  }

  void _refreshPeers() {
    final client = _client;
    if (client == null) return;
    _remote
      ..clear()
      ..addEntries(client.participants.joined.map((p) => MapEntry(p.id, p)));
    _state.value = _state.value.copyWith(
      peers: [
        for (final p in _remote.values)
          RemotePeer(
            id: p.id,
            name: p.name,
            hasAudio: p.audioEnabled,
            hasVideo: p.videoEnabled,
          ),
      ],
    );
  }

  @override
  Future<void> setMic(bool on) async {
    final self = _client?.localUser;
    if (self == null) return;
    on ? self.enableAudio() : self.disableAudio();
    _state.value = _state.value.copyWith(micOn: on);
  }

  @override
  Future<void> setCamera(bool on) async {
    final self = _client?.localUser;
    if (self == null) return;
    on ? self.enableVideo() : self.disableVideo();
    _state.value = _state.value.copyWith(cameraOn: on);
  }

  @override
  Future<void> switchCamera() async => _client?.localUser.switchCamera();

  @override
  Future<void> setSpeakerphone(bool on) async {
    _state.value = _state.value.copyWith(speakerphoneOn: on);
  }

  @override
  Future<void> setPublish(bool publish) async {
    final self = _client?.localUser;
    if (self == null) return;
    publish ? self.enableAudio() : self.disableAudio();
    _state.value = _state.value.copyWith(
      canPublish: publish,
      micOn: publish,
    );
  }

  @override
  Future<void> leave() async {
    final client = _client;
    _client = null;
    _initDone = null;
    _joined = null;
    _remote.clear();
    _state.value = const MediaState();
    if (client == null) return;
    // The native SDK is a shared singleton: a new session may only start
    // after the previous one reported that it has fully left.
    final left = Completer<void>();
    _left = left;
    _log('leave started');
    try {
      client.leaveRoom(
        onSuccess: () {
          _log('leaveRoom onSuccess');
          if (!left.isCompleted) left.complete();
        },
        onError: (err) {
          _log('leaveRoom onError: ${err?.message ?? err}');
          if (!left.isCompleted) left.complete();
        },
      );
      await left.future.timeout(const Duration(seconds: 6));
      _log('leaveRoom future completed');
    } on Object catch (e) {
      _log('leaveRoom wait failed: $e');
      // Continue with cleanup even if leaving timed out.
    }
    _left = null;
    try {
      final room = _room;
      final peersListener = _peersListener;
      if (room != null) client.removeMeetingRoomEventListener(room);
      if (peersListener != null) {
        client.removeParticipantsEventListener(peersListener);
      }
      // On Android, RtkSinkWrapper disposes native listeners when an exiting
      // event (like onMeetingRoomLeaveCompleted) arrives, while Dart's
      // _is*NativeListenerAttached flags stay true. Await each Future-returning
      // cleanNative* method so all EventChannel subscriptions are cancelled and
      // flags are reset before the next init().
      if (_initStarted) {
        _initStarted = false;
        _log('cleaning native listeners');
        await client.cleanNativeMeetingRoomEventListener();
        await client.cleanNativeParticipantsEventListener();
        await client.cleanNativeSelfParticipantEventListener();
        await client.cleanNativeChatListener();
        await client.cleanNativeDataUpdateListener();
        await client.cleanNativeWaitingRoomListener();
        await client.cleanNativePollListener();
        await client.cleanNativeRecordingListener();
        await client.cleanNativeStageEventListener();
        await client.cleanNativeLivestreamListener();
        await client.cleanNativePluginsEventListener();
        _log('cleaned native listeners');
      }
    } on Object catch (e) {
      _log('listener cleanup error: $e');
      // Listeners are already gone.
    }
    _room = null;
    _peersListener = null;
  }

  @override
  Widget localView() => const VideoView(isSelfParticipant: true);

  @override
  Widget remoteView(RemotePeer peer) {
    final participant = _remote[peer.id];
    if (participant == null) return const SizedBox.shrink();
    return VideoView(meetingParticipant: participant);
  }
}

/// Keeps one RealtimekitClient for the app lifetime. The native SDK it wraps
/// is a singleton; recreating the Dart wrapper breaks rejoin.
class _SharedRtk {
  static RealtimekitClient? _client;

  static RealtimekitClient acquire() => _client ??= RealtimekitClient();
}

/// Logcat marker for phase transitions; compiled out of release builds.
void _log(String message) {
  if (!kDebugMode && !kProfileMode) return;
  debugPrint('rtk-engine: $message');
}

class _RoomListener extends RtkMeetingRoomEventListener {
  _RoomListener(this._engine);

  final RealtimeKitCallEngine _engine;

  @override
  void onMeetingInitStarted() {
    _log('onMeetingInitStarted');
  }

  @override
  void onMeetingInitCompleted() {
    _log('onMeetingInitCompleted');
    final c = _engine._initDone;
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  void onMeetingInitFailed(MeetingError error) {
    _log('onMeetingInitFailed: ${error.message}');
    final c = _engine._initDone;
    if (c != null && !c.isCompleted) {
      c.completeError(StateError('init failed: ${error.message}'));
    }
  }

  @override
  void onMeetingRoomJoinCompleted() {
    final c = _engine._joined;
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  void onMeetingRoomJoinFailed(MeetingError error) {
    _log('onMeetingRoomJoinFailed: ${error.message}');
    final c = _engine._joined;
    if (c != null && !c.isCompleted) {
      c.completeError(StateError('join failed: ${error.message}'));
    }
  }

  @override
  void onMeetingRoomLeaveCompleted() {
    _log('onMeetingRoomLeaveCompleted');
    final c = _engine._left;
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  void onMeetingEnded() {
    _log('onMeetingEnded');
    unawaited(_engine.leave());
  }
}

class _PeersListener extends RtkParticipantsEventListener {
  _PeersListener(this._engine);

  final RealtimeKitCallEngine _engine;

  @override
  void onParticipantJoin(RtkRemoteParticipant participant) =>
      _engine._refreshPeers();

  @override
  void onParticipantLeave(RtkRemoteParticipant participant) =>
      _engine._refreshPeers();

  @override
  void onAudioUpdate(RtkRemoteParticipant participant, bool isEnabled) =>
      _engine._refreshPeers();

  @override
  void onVideoUpdate(RtkRemoteParticipant participant, bool isEnabled) =>
      _engine._refreshPeers();
}
