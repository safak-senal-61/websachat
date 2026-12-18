import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:websachat/core/network/api_client.dart';
import 'package:websachat/features/feed/data/api_feed_repository.dart';
import 'package:websachat/features/social/data/social_repository.dart';
import 'package:websachat/features/social/domain/social_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('local posts, profile and messages persist with Turkish text and account isolation', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = PreviewSocialRepository(prefs, 'one');
    await repo.saveProfile(
      const SocialProfile(name: 'Ömer Şener', handle: 'omer', bio: 'İstanbul'),
    );
    await repo.createPost('Çığ, şüphe, öğle: İı Şş Ğğ Üü Öö Çç');
    await repo.markRead('preview-duru');
    await repo.send('preview-duru', 'Görüşürüz!');
    final restored = PreviewSocialRepository(prefs, 'one');
    expect((await restored.profile()).name, 'Ömer Şener');
    expect(
      (await restored.localPosts()).single.caption,
      'Çığ, şüphe, öğle: İı Şş Ğğ Üü Öö Çç',
    );
    expect(
      (await restored.conversation('preview-duru')).messages.last.text,
      'Görüşürüz!',
    );
    expect((await restored.conversation('preview-duru')).unread, 0);
    expect(await PreviewSocialRepository(prefs, 'two').localPosts(), isEmpty);
  });
  test('API decodes UTF-8 without charset and matches the server feed array contract', () async {
    final client = MockClient((request) async {
      expect(request.headers['authorization'], 'Bearer test');
      return http.Response.bytes(
        utf8.encode(
          jsonEncode([
            {
              'id': 'post',
              'caption': 'Şehrin öğle ışığı',
              'created_at': '2026-12-18T10:00:00Z',
              'author': {
                'id': 'user',
                'display_name': 'Ömer Şener',
                'handle': 'omer',
              },
              'like_count': 3,
              'comment_count': 8,
            },
          ]),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);
    final repo = ApiFeedRepository(
      ApiClient(client: client, tokenProvider: () async => 'test'),
    );
    final post = (await repo.fetchFeed()).single;
    expect(post.caption, 'Şehrin öğle ışığı');
    expect(post.author.displayName, 'Ömer Şener');
    expect(post.commentCount, 8);
    expect(post.mediaAsset, isEmpty);
  });
  test(
    'create and profile use existing server paths and UTF-8 request bytes',
    () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        final json =
            jsonDecode(utf8.decode(request.bodyBytes)) as Map<String, dynamic>;
        if (request.method == 'POST') {
          expect(json, {'caption': 'Güneş doğdu.', 'visibility': 'public'});
        }
        if (request.method == 'PUT') expect(json['display_name'], 'Çağrı');
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final repo = ApiSocialRepository(
        ApiClient(client: client, tokenProvider: () async => 'test'),
      );
      await repo.createPost(' Güneş doğdu. ');
      await repo.saveProfile(
        const SocialProfile(name: 'Çağrı', handle: 'cagri', bio: 'İstanbul'),
      );
      expect(calls, ['POST /v1/posts', 'PUT /v1/profiles/me']);
    },
  );
  test('non-JSON unauthorized responses retain their HTTP status', () async {
    final client = MockClient((_) async => http.Response('Unauthorized', 401));
    addTearDown(client.close);
    final api = ApiClient(client: client, tokenProvider: () async => 'expired');
    await expectLater(
      api.getJson('/v1/profiles/me'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.isUnauthorized,
          'unauthorized',
          true,
        ),
      ),
    );
  });
  test('no token fails before any network request', () async {
    final client = MockClient(
      (_) async => throw StateError('Network should not be reached'),
    );
    addTearDown(client.close);
    final api = ApiClient(client: client, tokenProvider: () async => null);
    await expectLater(
      api.getJson('/v1/profiles/me'),
      throwsA(isA<ApiException>()),
    );
  });
}
