import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/auth/session_controller.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/appearance_sheet.dart';
import '../../feed/presentation/feed_controller.dart';
import '../data/social_repository.dart';
import '../domain/social_models.dart';
import '../../../core/widgets/profile_avatar.dart';

void _close(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/feed');
  }
}

String _error(Object error) => error is ApiException && error.isUnauthorized
    ? 'Devam etmek için giriş yapmalısın.'
    : 'İşlem tamamlanamadı. Lütfen yeniden dene.';
void _toast(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

class PreviewNotice extends StatelessWidget {
  const PreviewNotice({
    super.key,
    this.message = 'Önizleme · Değişiklikler yalnızca bu cihazda saklanır.',
  });
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    child: Text(message, style: context.text.bodySmall),
  );
}

class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({super.key});
  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final _text = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _text.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref.read(socialRepositoryProvider).createPost(_text.text);
      if (!mounted) return;
      ref.invalidate(feedControllerProvider);
      _close(context);
    } catch (error) {
      if (mounted) _toast(context, _error(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(socialBackendEnabledProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yeni gönderi'),
        leading: IconButton(
          tooltip: 'Kapat',
          onPressed: _busy ? null : () => _close(context),
          icon: const Icon(LucideIcons.x),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Bir düşünceyle başlar.', style: context.text.headlineMedium),
            const SizedBox(height: 12),
            if (!live)
              const PreviewNotice(
                message: 'Önizleme · Gönderin cihazında saklanır, diğer kullanıcılara yayımlanmaz.',
              ),
            TextField(
              key: const Key('post-caption'),
              controller: _text,
              maxLength: 2200,
              minLines: 6,
              maxLines: 12,
              enabled: !_busy,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Bugün ne paylaşmak istersin?',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('submit-post'),
              onPressed: _busy || _text.text.trim().isEmpty ? null : _submit,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.arrowUp),
              label: Text(live ? 'Paylaş' : 'Cihaza kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}

class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chats = ref.watch(conversationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mesajlar'),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: () => ref.invalidate(conversationsProvider),
            icon: const Icon(LucideIcons.refreshCw),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!ref.watch(messagingBackendEnabledProvider))
            const PreviewNotice(
              message: 'Örnek sohbet · Mesajlar bu cihazda saklanır, karşı tarafa gönderilmez.',
            ),
          Expanded(
            child: chats.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _Failure(
                error: error,
                retry: () => ref.invalidate(conversationsProvider),
              ),
              data: (items) => items.isEmpty
                  ? const Center(child: Text('Henüz bir sohbetin yok.'))
                  : RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(conversationsProvider);
                        await ref.read(conversationsProvider.future);
                      },
                      child: ListView.separated(
                        key: const PageStorageKey('messages-list'),
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(indent: 76),
                        itemBuilder: (context, index) {
                          final chat = items[index];
                          return ListTile(
                            key: Key('conversation-${chat.id}'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            leading: ProfileAvatar(name: chat.name),
                            title: Text(chat.name),
                            subtitle: Text(
                              chat.messages.isEmpty
                                  ? 'Sohbeti aç'
                                  : chat.messages.last.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: chat.unread > 0
                                ? Badge(
                                    label: Text(
                                      chat.unread > 99
                                          ? '99+'
                                          : '${chat.unread}',
                                    ),
                                  )
                                : null,
                            onTap: () => context.push(
                              '/messages/${Uri.encodeComponent(chat.id)}',
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final _text = TextEditingController();
  bool _sending = false;
  @override
  void initState() {
    super.initState();
    Future.microtask(_markRead);
  }

  Future<void> _markRead() async {
    if (!mounted) return;
    try {
      await ref.read(messagesRepositoryProvider).markRead(widget.id);
      if (mounted) ref.invalidate(conversationsProvider);
    } catch (_) {
      /* Keep the unread count on failure; retry on next open. */
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || _text.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref.read(messagesRepositoryProvider).send(widget.id, _text.text);
      if (!mounted) return;
      _text.clear();
      ref.invalidate(conversationProvider(widget.id));
      ref.invalidate(conversationsProvider);
    } catch (error) {
      if (mounted) _toast(context, _error(error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(conversationProvider(widget.id));
    final live = ref.watch(messagingBackendEnabledProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(chat.value?.name ?? 'Sohbet'),
        leading: BackButton(onPressed: () => _close(context)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (!live)
              const PreviewNotice(
                message:
                    'Yerel örnek sohbet · Mesajların karşı tarafa gönderilmez.',
              ),
            Expanded(
              child: chat.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _Failure(
                  error: error,
                  retry: () => ref.invalidate(conversationProvider(widget.id)),
                ),
                data: (value) => ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: value.messages.length,
                  itemBuilder: (context, index) {
                    final message =
                        value.messages[value.messages.length - 1 - index];
                    return Align(
                      alignment: message.isMine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .78,
                        ),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: message.isMine
                              ? context.colors.accentSoft
                              : context.colors.card,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(message.text),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('message-text'),
                      controller: _text,
                      enabled: !_sending && chat.hasValue,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 4000,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Bir mesaj yaz…',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('send-message'),
                    tooltip: live ? 'Gönder' : 'Cihaza kaydet',
                    onPressed:
                        _sending || !chat.hasValue || _text.text.trim().isEmpty
                        ? null
                        : _send,
                    icon: const Icon(LucideIcons.arrowUp),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final userId = ref.watch(
      sessionControllerProvider.select((s) => s?.userId),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Görünüm',
            onPressed: () => showAppearanceSheet(context),
            icon: const Icon(LucideIcons.contrast),
          ),
        ],
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _Failure(
          error: error,
          retry: () => ref.invalidate(profileProvider),
        ),
        data: (value) => _ProfileForm(key: ValueKey(userId), profile: value),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({super.key, required this.profile});
  final SocialProfile profile;
  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  late final _name = TextEditingController(text: widget.profile.name);
  late final _handle = TextEditingController(text: widget.profile.handle);
  late final _bio = TextEditingController(text: widget.profile.bio);
  final _form = GlobalKey<FormState>();
  bool _saving = false;
  @override
  void dispose() {
    _name.dispose();
    _handle.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(socialRepositoryProvider)
          .saveProfile(
            SocialProfile(
              name: _name.text.trim(),
              handle: _handle.text.trim(),
              bio: _bio.text.trim(),
            ),
          );
      if (!mounted) return;
      ref.invalidate(feedControllerProvider);
      _toast(context, 'Profilin kaydedildi.');
    } catch (error) {
      if (mounted) _toast(context, _error(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: ListView(
      key: const PageStorageKey('profile-form'),
      padding: const EdgeInsets.all(20),
      children: [
        Center(child: ProfileAvatar(name: widget.profile.name, size: 76)),
        const SizedBox(height: 20),
        if (!ref.watch(socialBackendEnabledProvider)) const PreviewNotice(),
        TextFormField(
          controller: _name,
          maxLength: 60,
          enabled: !_saving,
          decoration: const InputDecoration(labelText: 'Görünen ad'),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Adını yazmalısın.'
              : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _handle,
          maxLength: 24,
          enabled: !_saving,
          decoration: const InputDecoration(
            labelText: 'Kullanıcı adı',
            prefixText: '@',
          ),
          validator: (value) =>
              RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(value?.trim() ?? '')
              ? null
              : '3–24 küçük harf, rakam veya alt çizgi kullan.',
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _bio,
          maxLength: 160,
          maxLines: 3,
          enabled: !_saving,
          decoration: const InputDecoration(labelText: 'Hakkında'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Kaydediliyor…' : 'Profili kaydet'),
        ),
        if (ref.watch(sessionControllerProvider) == null)
          TextButton(
            onPressed: () => context.push('/login'),
            child: const Text('Hesabına giriş yap'),
          ),
      ],
    ),
  );
}

class _Failure extends StatelessWidget {
  const _Failure({required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_error(error), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: retry, child: const Text('Yeniden dene')),
          if (error is ApiException && (error as ApiException).isUnauthorized)
            TextButton(
              onPressed: () => context.push('/login'),
              child: const Text('Giriş yap'),
            ),
        ],
      ),
    ),
  );
}
