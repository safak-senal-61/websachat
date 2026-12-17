import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/call_credentials.dart';

/// Media transport. The API only issues credentials; audio and video go
/// straight to Agora or RealtimeKit, never through the Rust API.
///
/// The Agora (`agora_rtc_engine`) and RealtimeKit (`realtimekit_core`)
/// implementations need native SDK setup and a device to verify, so they are
/// plugged in here once added. Until then [UnavailableCallEngine] is used.
abstract interface class CallEngine {
  Future<void> join(CallCredentials credentials);
  Future<void> leave();
}

class CallEngineUnavailable implements Exception {
  const CallEngineUnavailable();
}

class UnavailableCallEngine implements CallEngine {
  const UnavailableCallEngine();

  @override
  Future<void> join(CallCredentials credentials) async =>
      throw const CallEngineUnavailable();

  @override
  Future<void> leave() async {}
}

final callEngineProvider = Provider<CallEngine>(
  (ref) => const UnavailableCallEngine(),
);
