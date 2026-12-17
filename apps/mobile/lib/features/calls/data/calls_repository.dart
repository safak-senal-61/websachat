import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/call_credentials.dart';

final callsRepositoryProvider = Provider<CallsRepository>(
  (ref) => CallsRepository(ref.watch(apiClientProvider)),
);

class CallsRepository {
  const CallsRepository(this._api);

  final ApiClient _api;

  Future<CallCredentials> start() async =>
      CallCredentials.fromJson(await _api.postJson('/v1/calls'));

  Future<CallCredentials> join(String channel) async =>
      CallCredentials.fromJson(await _api.postJson('/v1/calls/$channel/token'));

  /// Returns the billed minutes.
  Future<int> end(String channel) async {
    final json = await _api.postJson('/v1/calls/$channel/end');
    return (json['minutes'] as num?)?.toInt() ?? 0;
  }
}
