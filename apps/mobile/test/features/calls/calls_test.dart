import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:websachat/core/network/api_client.dart';
import 'package:websachat/features/calls/data/call_engine.dart';
import 'package:websachat/features/calls/data/calls_repository.dart';
import 'package:websachat/features/calls/data/media_permissions.dart';
import 'package:websachat/features/calls/domain/call_credentials.dart';
import 'package:websachat/features/calls/domain/call_mode.dart';
import 'package:websachat/features/calls/presentation/call_controller.dart';

const _uuid = '3820e274-3413-4419-9534-c97c41255dd7';

const _agora = {
  'channel': _uuid,
  'provider': 'agora',
  'expires_in': 14400,
  'agora': {'app_id': 'a', 'uid': 7, 'token': 't'},
};
const _rtk = {
  'channel': _uuid,
  'provider': 'realtimekit',
  'expires_in': 14400,
  'realtimekit': {'meeting_id': 'm', 'auth_token': 'x'},
};

class FakeEngine extends CallEngine {
  FakeEngine({this.failJoin = false});

  final bool failJoin;
  final log = <String>[];
  final _state = ValueNotifier(const MediaState());

  @override
  ValueListenable<MediaState> get state => _state;

  @override
  Future<void> join(
    CallCredentials credentials,
    CallMode mode, {
    required bool publish,
    required String displayName,
  }) async {
    log.add('join:${credentials.provider.name}:${mode.name}:$publish');
    if (failJoin) throw StateError('boom');
    _state.value = MediaState(
      connected: true,
      micOn: publish,
      cameraOn: publish && mode.hasVideo,
      canPublish: publish,
    );
  }

  @override
  Future<void> setMic(bool on) async {
    log.add('mic:$on');
    _state.value = _state.value.copyWith(micOn: on);
  }

  @override
  Future<void> setCamera(bool on) async => log.add('cam:$on');

  @override
  Future<void> switchCamera() async => log.add('switch');

  @override
  Future<void> setPublish(bool publish) async {
    log.add('publish:$publish');
    _state.value = _state.value.copyWith(
      canPublish: publish,
      micOn: publish,
    );
  }

  @override
  Future<void> leave() async => log.add('leave');

  @override
  Widget localView() => const SizedBox.shrink();

  @override
  Widget remoteView(RemotePeer peer) => const SizedBox.shrink();
}

class _Factory extends CallEngineFactory {
  _Factory(this.engine);

  final FakeEngine engine;

  @override
  CallEngine create(CallProvider provider) => engine;
}

class _Permissions implements MediaPermissions {
  _Permissions(this.granted);

  final bool granted;

  @override
  Future<bool> request({required bool video}) async => granted;
}

ProviderContainer _container(
  MockClient mock,
  FakeEngine engine, {
  bool granted = true,
}) {
  final container = ProviderContainer(
    overrides: [
      callsRepositoryProvider.overrideWithValue(
        CallsRepository(
          ApiClient(client: mock, tokenProvider: () async => 'tok'),
        ),
      ),
      callEngineFactoryProvider.overrideWithValue(_Factory(engine)),
      mediaPermissionsProvider.overrideWithValue(_Permissions(granted)),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

MockClient _server(Map<String, dynamic> credentials, List<String> seen) {
  return MockClient((request) async {
    seen.add('${request.method} ${request.url.path}');
    if (request.url.path.endsWith('/end')) {
      return http.Response(jsonEncode({'ended': true, 'minutes': 2}), 200);
    }
    return http.Response(jsonEncode(credentials), 200);
  });
}

void main() {
  test('parses credentials for both providers', () {
    final a = CallCredentials.fromJson(_agora);
    expect(a.provider, CallProvider.agora);
    expect(a.agoraUid, 7);
    expect(CallCredentials.fromJson(_rtk).rtkMeetingId, 'm');
    expect(
      () => CallCredentials.fromJson({..._agora, 'agora': null}),
      throwsFormatException,
    );
  });

  test('room codes round trip and reject junk', () {
    final code = RoomCode(CallMode.broadcast, _uuid);
    expect(code.value, 'broadcast.$_uuid');
    expect(RoomCode.tryParse(' ${code.value} '), code);
    expect(RoomCode.tryParse('x.$_uuid'), isNull);
    expect(RoomCode.tryParse('voice.not-a-uuid'), isNull);
  });

  test('api client sends the bearer token and decodes quota errors', () async {
    String? auth;
    final api = ApiClient(
      client: MockClient((request) async {
        auth = request.headers['authorization'];
        return http.Response(
          jsonEncode({'code': 'calls_quota_exhausted'}),
          503,
        );
      }),
      tokenProvider: () async => 'tok',
    );
    await expectLater(
      api.postJson('/v1/calls'),
      throwsA(
        isA<ApiException>().having((e) => e.isQuotaExhausted, 'quota', true),
      ),
    );
    expect(auth, 'Bearer tok');
  });

  test('host opens a room, toggles controls and ends it', () async {
    final seen = <String>[];
    final engine = FakeEngine();
    final container = _container(_server(_rtk, seen), engine);
    final controller = container.read(callControllerProvider.notifier);

    await controller.host(CallMode.video);
    var state = container.read(callControllerProvider);
    expect(state.phase, CallPhase.active);
    expect(state.isHost, isTrue);
    expect(state.room, RoomCode(CallMode.video, _uuid));
    expect(engine.log, ['join:realtimekit:video:true']);

    await controller.toggleMic();
    expect(engine.log.last, 'mic:false');

    await controller.end();
    state = container.read(callControllerProvider);
    expect(state.phase, CallPhase.ended);
    expect(state.billedMinutes, 2);
    expect(seen, ['POST /v1/calls', 'POST /v1/calls/$_uuid/end']);
  });

  test('broadcast audience joins receive-only', () async {
    final engine = FakeEngine();
    final container = _container(_server(_agora, []), engine);
    await container
        .read(callControllerProvider.notifier)
        .join(RoomCode(CallMode.broadcast, _uuid));
    final state = container.read(callControllerProvider);
    expect(state.isAudience, isTrue);
    expect(engine.log, ['join:agora:broadcast:false']);
  });

  test('denied permission stops before any request', () async {
    final seen = <String>[];
    final container = _container(
      _server(_rtk, seen),
      FakeEngine(),
      granted: false,
    );
    await container.read(callControllerProvider.notifier).host(CallMode.voice);
    expect(
      container.read(callControllerProvider).failure,
      CallFailure.permission,
    );
    expect(seen, isEmpty);
  });

  test('engine failure releases the server session', () async {
    final seen = <String>[];
    final container = _container(
      _server(_rtk, seen),
      FakeEngine(failJoin: true),
    );
    await container.read(callControllerProvider.notifier).host(CallMode.voice);
    expect(
      container.read(callControllerProvider).failure,
      CallFailure.unavailable,
    );
    expect(seen.last, 'POST /v1/calls/$_uuid/end');
  });

  test('maps quota and unknown room errors', () async {
    var container = _container(
      MockClient(
        (_) async =>
            http.Response(jsonEncode({'code': 'calls_quota_exhausted'}), 503),
      ),
      FakeEngine(),
    );
    await container.read(callControllerProvider.notifier).host(CallMode.voice);
    expect(container.read(callControllerProvider).failure, CallFailure.quota);

    container = _container(
      MockClient(
        (_) async => http.Response(jsonEncode({'code': 'not_found'}), 404),
      ),
      FakeEngine(),
    );
    await container
        .read(callControllerProvider.notifier)
        .join(RoomCode(CallMode.voice, _uuid));
    expect(
      container.read(callControllerProvider).failure,
      CallFailure.invalidRoom,
    );
  });
}
