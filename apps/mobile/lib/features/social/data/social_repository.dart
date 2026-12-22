import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/app/app_api.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/theme_controller.dart';
import '../../feed/domain/post.dart';
import '../domain/social_models.dart';

final socialBackendEnabledProvider = Provider<bool>(
  (ref) => const bool.fromEnvironment('SOCIAL_BACKEND_ENABLED'),
);
final messagingBackendEnabledProvider = Provider<bool>(
  (ref) =>
      ref.watch(socialBackendEnabledProvider) &&
      const bool.fromEnvironment('MESSAGING_BACKEND_ENABLED'),
);

abstract interface class SocialRepository {
  Future<SocialProfile> profile();
  Future<void> saveProfile(SocialProfile profile);
  Future<void> createPost(String caption);
  Future<List<Post>> localPosts();
}

abstract interface class MessagesRepository {
  Future<List<Conversation>> conversations();
  Future<Conversation> conversation(String id);
  Future<void> markRead(String id);
  Future<void> send(String id, String text);
}

final previewSocialRepositoryProvider = Provider<PreviewSocialRepository>((
  ref,
) {
  final userId = ref.watch(sessionControllerProvider.select((s) => s?.userId));
  return PreviewSocialRepository(
    ref.watch(sharedPreferencesProvider),
    userId ?? 'guest',
  );
});
final socialRepositoryProvider = Provider<SocialRepository>(
  (ref) => ref.watch(socialBackendEnabledProvider)
      ? ApiSocialRepository(ref.watch(apiClientProvider))
      : ref.watch(previewSocialRepositoryProvider),
);
final messagesRepositoryProvider = Provider<MessagesRepository>(
  (ref) => ref.watch(messagingBackendEnabledProvider)
      ? ApiMessagesRepository(ref.watch(apiClientProvider))
      : ref.watch(previewSocialRepositoryProvider),
);
final profileProvider = FutureProvider<SocialProfile>((ref) {
  ref.watch(sessionControllerProvider.select((s) => s?.userId));
  return ref.watch(socialRepositoryProvider).profile();
});
final conversationsProvider = FutureProvider<List<Conversation>>((ref) {
  ref.watch(sessionControllerProvider.select((s) => s?.userId));
  return ref.watch(messagesRepositoryProvider).conversations();
});
final conversationProvider = FutureProvider.autoDispose
    .family<Conversation, String>(
      (ref, id) => ref.watch(messagesRepositoryProvider).conversation(id),
    );
final unreadMessagesProvider = Provider<int>((ref) {
  final session = ref.watch(sessionControllerProvider);
  if (session == null) return 0;
  final query = AppQuery('dm_unread_count');
  final remote = ref.watch(appQueryProvider(query));
  // While the first answer is on its way keep the last known count instead of
  // deriving a number from half-loaded conversations (that made a stale badge
  // flash after reopening the app).
  final value = remote.value ?? cachedQueryResult(query);
  if (value is Map && value['unread'] is num) {
    return (value['unread'] as num).toInt();
  }
  return 0;
});

/// Local preview data is isolated per account. No network calls, fake delivery
/// confirmations or simulated replies. Writes survive app restarts.
class PreviewSocialRepository implements SocialRepository, MessagesRepository {
  PreviewSocialRepository(this.preferences, this.account);
  final SharedPreferences preferences;
  final String account;
  String get _prefix => 'social.preview.$account';

  @override
  Future<SocialProfile> profile() async {
    final raw = preferences.getString('$_prefix.profile');
    return raw == null
        ? const SocialProfile(
            name: 'Sen',
            handle: 'sen',
            bio: 'Kendi frekansında.',
          )
        : SocialProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> saveProfile(SocialProfile profile) async {
    await preferences.setString(
      '$_prefix.profile',
      jsonEncode(profile.toJson()),
    );
  }

  List<Map<String, dynamic>> _posts() =>
      (jsonDecode(preferences.getString('$_prefix.posts') ?? '[]') as List)
          .cast<Map<String, dynamic>>();
  @override
  Future<void> createPost(String caption) async {
    final text = caption.trim();
    if (text.isEmpty) throw ArgumentError('Gönderi boş olamaz.');
    await preferences.setString(
      '$_prefix.posts',
      jsonEncode([
        {
          'id': 'local-${DateTime.now().microsecondsSinceEpoch}',
          'caption': text,
        },
        ..._posts(),
      ]),
    );
  }

  @override
  Future<List<Post>> localPosts() async {
    final me = await profile();
    return _posts()
        .map(
          (json) => Post(
            id: json['id'] as String,
            author: PostAuthor(
              id: account,
              displayName: me.name,
              handle: '@${me.handle}',
            ),
            caption: json['caption'] as String,
            mediaAsset: '',
            mediaAlt: '',
            timeLabel: 'Yerel',
            likeCount: 0,
            comments: const [],
          ),
        )
        .toList();
  }

  @override
  Future<List<Conversation>> conversations() async {
    final raw = preferences.getString('$_prefix.messages');
    if (raw != null) {
      return (jsonDecode(raw) as List)
          .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return const [
      Conversation(
        id: 'preview-duru',
        name: 'Duru Yılmaz',
        unread: 1,
        messages: [
          ChatMessage(
            id: 'sample-1',
            text: 'Merhaba! Bu, mesajlaşmayı deneyebileceğin örnek bir sohbet.',
            isMine: false,
          ),
        ],
      ),
    ];
  }

  @override
  Future<Conversation> conversation(String id) async =>
      (await conversations()).firstWhere((c) => c.id == id);
  Future<void> _save(List<Conversation> chats) async => preferences.setString(
    '$_prefix.messages',
    jsonEncode(chats.map((c) => c.toJson()).toList()),
  );
  @override
  Future<void> markRead(String id) async => _save([
    for (final chat in await conversations())
      chat.id == id ? chat.copyWith(unread: 0) : chat,
  ]);
  @override
  Future<void> send(String id, String text) async {
    if (text.trim().isEmpty) return;
    await _save([
      for (final chat in await conversations())
        chat.id == id
            ? chat.copyWith(
                unread: 0,
                messages: [
                  ...chat.messages,
                  ChatMessage(
                    id: 'local-${DateTime.now().microsecondsSinceEpoch}',
                    text: text.trim(),
                    isMine: true,
                  ),
                ],
              )
            : chat,
    ]);
  }
}

/// Matches services/core/src/dto.rs. Enabled explicitly at build time.
class ApiSocialRepository implements SocialRepository {
  ApiSocialRepository(this.api);
  final ApiClient api;
  @override
  Future<SocialProfile> profile() async =>
      SocialProfile.fromJson(await api.getJson('/v1/profiles/me'));
  @override
  Future<void> saveProfile(SocialProfile profile) async {
    await api.putJson('/v1/profiles/me', profile.toJson());
  }

  @override
  Future<void> createPost(String caption) async {
    await api.postJson('/v1/posts', {
      'caption': caption.trim(),
      'visibility': 'public',
    });
  }

  @override
  Future<List<Post>> localPosts() async => const [];
}

/// Proposed messaging contract, documented in docs/mobile-social-integration.md.
/// Server routes do not exist yet; this adapter is separately opt-in.
class ApiMessagesRepository implements MessagesRepository {
  ApiMessagesRepository(this.api);
  final ApiClient api;
  String _path(String id) => '/v1/conversations/${Uri.encodeComponent(id)}';
  @override
  Future<List<Conversation>> conversations() async =>
      (await api.getList('/v1/conversations'))
          .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
          .toList();
  @override
  Future<Conversation> conversation(String id) async =>
      Conversation.fromJson(await api.getJson(_path(id)));
  @override
  Future<void> markRead(String id) async {
    await api.postJson('${_path(id)}/read');
  }

  @override
  Future<void> send(String id, String text) async {
    await api.postJson('${_path(id)}/messages', {'text': text.trim()});
  }
}
