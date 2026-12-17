import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:websachat/core/network/api_client.dart';
import 'package:websachat/features/calls/data/calls_repository.dart';
import 'package:websachat/features/calls/domain/call_credentials.dart';
import 'package:websachat/features/calls/presentation/call_controller.dart';

ApiClient _api(MockClient mock) =>
    ApiClient(client: mock, tokenProvider: () async => 'tok');

void main() {
  const agora = {
    'channel': 'c1',
    'provider': 'agora',
    'expires_in': 14400,
    'agora': {'app_id': 'a', 'uid': 7, 'token': 't'},
  };
  const rtk = {
    'channel': 'c2',
    'provider': 'realtimekit',
    'expires_in': 14400,
    'realtimekit': {'meeting_id': 'm', 'auth_token': 'x'},
  };

  test('parses agora and realtimekit credentials', () {
    final a = CallCredentials.fromJson(agora);
    expect(a.provider, CallProvider.agora);
    expect(a.agoraUid, 7);
    final r = CallCredentials.fromJson(rtk);
    expect(r.rtkMeetingId, 'm');
    expect(
      () => CallCredentials.fromJson({...agora, 'agora': null}),
      throwsFormatException,
    );
  });

  test('sends bearer token and decodes errors', () async {
    String? auth;
    final api = _api(
      MockClient((request) async {
        auth = request.headers['authorization'];
        return http.Response(
          jsonEncode({'code': 'calls_quota_exhausted'}),
          503,
        );
      }),
    );
    await expectLater(
      api.postJson('/v1/calls'),
      throwsA(
        isA<ApiException>().having((e) => e.isQuotaExhausted, 'quota', true),
      ),
    );
    expect(auth, 'Bearer tok');
  });

  test('controller: start succeeds without media engine, then ends', () async {
    final mock = MockClient((request) async {
      if (request.url.path == '/v1/calls') {
        return http.Response(jsonEncode(rtk), 201);
      }
      return http.Response(jsonEncode({'ended': true, 'minutes': 2}), 200);
    });
    final container = ProviderContainer(
      overrides: [
        callsRepositoryProvider.overrideWithValue(CallsRepository(_api(mock))),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(callControllerProvider.notifier);
    await controller.start();
    var state = container.read(callControllerProvider);
    expect(state.phase, CallPhase.active);
    expect(state.mediaReady, isFalse);
    await controller.end();
    state = container.read(callControllerProvider);
    expect(state.phase, CallPhase.ended);
    expect(state.billedMinutes, 2);
  });

  test('controller maps quota error', () async {
    final mock = MockClient(
      (_) async =>
          http.Response(jsonEncode({'code': 'calls_quota_exhausted'}), 503),
    );
    final container = ProviderContainer(
      overrides: [
        callsRepositoryProvider.overrideWithValue(CallsRepository(_api(mock))),
      ],
    );
    addTearDown(container.dispose);
    await container.read(callControllerProvider.notifier).start();
    expect(
      container.read(callControllerProvider).phase,
      CallPhase.quotaExhausted,
    );
  });
}
