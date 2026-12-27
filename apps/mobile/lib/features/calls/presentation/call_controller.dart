import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/call_engine.dart';
import '../data/calls_repository.dart';
import '../data/media_permissions.dart';
import '../domain/call_credentials.dart';
import '../domain/call_mode.dart';

enum CallPhase { idle, connecting, active, ended }

enum CallFailure { none, permission, quota, invalidRoom, network, unavailable }

class CallState {
  const CallState({
    this.phase = CallPhase.idle,
    this.failure = CallFailure.none,
    this.room,
    this.isHost = false,
    this.billedMinutes,
  });

  final CallPhase phase;
  final CallFailure failure;
  final RoomCode? room;
  final bool isHost;
  final int? billedMinutes;

  /// Broadcast audience members only watch.
  bool get isAudience => room?.mode == CallMode.broadcast && !isHost;
}

final callControllerProvider = NotifierProvider<CallController, CallState>(
  CallController.new,
);

class CallController extends Notifier<CallState> {
  CallEngine? _engine;
  Future<void>? _leaving;

  /// The running engine, for the room screen's video views and controls.
  CallEngine? get engine => _engine;

  @override
  CallState build() => const CallState();

  /// Opens a new room as host.
  Future<void> host(CallMode mode) =>
      _open(mode: mode, isHost: true, request: (repo) => repo.start());

  /// Joins an existing room.
  Future<void> join(RoomCode room) => _open(
    mode: room.mode,
    isHost: false,
    request: (repo) => repo.join(room.channel),
  );

  Future<void> _open({
    required CallMode mode,
    required bool isHost,
    required Future<CallCredentials> Function(CallsRepository) request,
  }) async {
    if (state.phase == CallPhase.connecting ||
        state.phase == CallPhase.active) {
      return;
    }
    state = CallState(phase: CallPhase.connecting, isHost: isHost);
    final audience = mode == CallMode.broadcast && !isHost;
    try {
      // A previous session must be fully released before a new one starts.
      await _leaving;
      // Ask for permissions and fetch credentials at the same time.
      final credentialsFuture = request(ref.read(callsRepositoryProvider))
          .timeout(const Duration(seconds: 20));
      unawaited(credentialsFuture.then<void>((_) {}, onError: (_) {}));
      final granted = await ref
          .read(mediaPermissionsProvider)
          .request(video: mode.hasVideo && !audience)
          .timeout(const Duration(seconds: 60), onTimeout: () => false);
      if (!granted && !audience) {
        state = const CallState(failure: CallFailure.permission);
        unawaited(_discard(credentialsFuture));
        return;
      }
      final credentials = await credentialsFuture;
      debugPrint(
        'call-controller: joining provider=${credentials.provider.name} channel=${credentials.channel} mode=${mode.name} publish=${!audience}',
      );
      final engine = ref
          .read(callEngineFactoryProvider)
          .create(credentials.provider);
      _engine = engine;
      try {
        await engine
            .join(
              credentials,
              mode,
              publish: !audience,
              displayName: 'Websachat',
            )
            .timeout(const Duration(seconds: 30));
      } on Object catch (error, stackTrace) {
        debugPrint('call-controller: engine.join failed: $error\n$stackTrace');
        _engine = null;
        await _safeLeave(engine);
        // Release the server-side session we just opened.
        await _safeEnd(credentials.channel);
        state = const CallState(failure: CallFailure.unavailable);
        return;
      }
      state = CallState(
        phase: CallPhase.active,
        room: RoomCode(mode, credentials.channel),
        isHost: isHost,
      );
    } on ApiException catch (error, stackTrace) {
      debugPrint(
        'call-controller: ApiException status=${error.status} code=${error.code}: ${error.message}\n$stackTrace',
      );
      state = CallState(
        failure: error.isQuotaExhausted
            ? CallFailure.quota
            : error.status == 404 || error.status == 400
            ? CallFailure.invalidRoom
            : CallFailure.network,
      );
    } on Object catch (error, stackTrace) {
      debugPrint('call-controller: _open failed: $error\n$stackTrace');
      state = const CallState(failure: CallFailure.network);
    }
  }

  Future<void> toggleMic() async {
    final engine = _engine;
    if (engine == null || !engine.state.value.canPublish) return;
    await engine.setMic(!engine.state.value.micOn);
  }

  /// Applies a room role change to the media engine.
  Future<void> setPublish(bool publish) async {
    final engine = _engine;
    if (engine == null) return;
    await engine.setPublish(publish);
  }

  Future<void> toggleCamera() async {
    final engine = _engine;
    if (engine == null) return;
    await engine.setCamera(!engine.state.value.cameraOn);
  }

  Future<void> switchCamera() async => _engine?.switchCamera();

  Future<void> toggleSpeakerphone() async {
    final engine = _engine;
    if (engine == null) return;
    await engine.setSpeakerphone(!engine.state.value.speakerphoneOn);
  }

  Future<void> end() async {
    final room = state.room;
    final engine = _engine;
    _engine = null;
    // Leave the room screen right away; cleanup must never block the UI.
    state = const CallState(phase: CallPhase.ended);
    if (engine != null) {
      final leaving = _safeLeave(engine);
      _leaving = leaving;
      await leaving;
    }
    final minutes = room == null ? null : await _safeEnd(room.channel);
    if (state.phase == CallPhase.ended) {
      state = CallState(phase: CallPhase.ended, billedMinutes: minutes);
    }
  }

  Future<void> _discard(Future<CallCredentials> pending) async {
    try {
      final credentials = await pending;
      await _safeEnd(credentials.channel);
    } on Object {
      // Nothing was opened.
    }
  }

  Future<void> _safeLeave(CallEngine engine) async {
    try {
      await engine.leave().timeout(const Duration(seconds: 8));
    } on Object catch (error, stackTrace) {
      debugPrint('call-controller: _safeLeave failed: $error\n$stackTrace');
      // The native engine may already be gone; nothing else to release.
    }
  }

  Future<int?> _safeEnd(String channel) async {
    try {
      return await ref
          .read(callsRepositoryProvider)
          .end(channel)
          .timeout(const Duration(seconds: 10));
    } on Object catch (error, stackTrace) {
      debugPrint(
        'call-controller: _safeEnd($channel) failed: $error\n$stackTrace',
      );
      return null;
    }
  }

  void reset() {
    if (state.phase == CallPhase.connecting ||
        state.phase == CallPhase.active) {
      return;
    }
    state = const CallState();
  }
}
