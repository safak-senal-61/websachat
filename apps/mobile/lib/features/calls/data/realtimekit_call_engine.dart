import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:realtimekit_core/realtimekit_core.dart';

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
    _log('init started');
    client.init(
      RtkMeetingInfo(
        authToken: token,
        baseDomain: 'realtime.cloudflare.com',
        displayName: displayName,
        enableAudio: publish,
        enableVideo: publish && mode.hasVideo,
      ),
    );
    await ready.future.timeout(const Duration(seconds: 12));
    _log('init completed, joining room');
    client.joinRoom();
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
    try {
      client.leaveRoom(
        onSuccess: () {
          if (!left.isCompleted) left.complete();
        },
        onError: (_) {
          if (!left.isCompleted) left.complete();
        },
      );
      await left.future.timeout(const Duration(seconds: 6));
    } on Object {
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
      // cleanAllNativeListeners() is deliberately NOT called: it tears down
      // the native event plumbing of the shared singleton, and a later init
      // then never reports completion (the measured rejoin failure). Removing
      // only this session's listeners above keeps rejoin working.
    } on Object {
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
  void onMeetingInitCompleted() {
    final c = _engine._initDone;
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  void onMeetingInitFailed(MeetingError error) =>
      _engine._initDone?.completeError(StateError('init failed'));

  @override
  void onMeetingRoomJoinCompleted() {
    final c = _engine._joined;
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  void onMeetingRoomJoinFailed(MeetingError error) =>
      _engine._joined?.completeError(StateError('join failed'));

  @override
  void onMeetingRoomLeaveCompleted() {
    final c = _engine._left;
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  void onMeetingEnded() => unawaited(_engine.leave());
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
