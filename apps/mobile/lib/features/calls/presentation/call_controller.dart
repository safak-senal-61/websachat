import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/call_engine.dart';
import '../data/calls_repository.dart';
import '../domain/call_credentials.dart';

enum CallPhase { idle, connecting, active, ended, quotaExhausted, failed }

class CallState {
  const CallState({
    this.phase = CallPhase.idle,
    this.credentials,
    this.billedMinutes,
    this.mediaReady = false,
  });

  final CallPhase phase;
  final CallCredentials? credentials;
  final int? billedMinutes;

  /// False while only credentials were issued and no media SDK joined.
  final bool mediaReady;
}

final callControllerProvider = NotifierProvider<CallController, CallState>(
  CallController.new,
);

class CallController extends Notifier<CallState> {
  @override
  CallState build() => const CallState();

  Future<void> start() => _open((repo) => repo.start());

  Future<void> join(String channel) => _open((repo) => repo.join(channel));

  Future<void> _open(
    Future<CallCredentials> Function(CallsRepository) request,
  ) async {
    state = const CallState(phase: CallPhase.connecting);
    try {
      final credentials = await request(ref.read(callsRepositoryProvider));
      var mediaReady = true;
      try {
        await ref.read(callEngineProvider).join(credentials);
      } on CallEngineUnavailable {
        mediaReady = false;
      }
      state = CallState(
        phase: CallPhase.active,
        credentials: credentials,
        mediaReady: mediaReady,
      );
    } on ApiException catch (error) {
      state = CallState(
        phase: error.isQuotaExhausted
            ? CallPhase.quotaExhausted
            : CallPhase.failed,
      );
    } on Object {
      state = const CallState(phase: CallPhase.failed);
    }
  }

  Future<void> end() async {
    final credentials = state.credentials;
    if (credentials == null) return;
    await ref.read(callEngineProvider).leave();
    try {
      final minutes = await ref
          .read(callsRepositoryProvider)
          .end(credentials.channel);
      state = CallState(phase: CallPhase.ended, billedMinutes: minutes);
    } on Object {
      state = const CallState(phase: CallPhase.ended);
    }
  }

  void reset() => state = const CallState();
}
