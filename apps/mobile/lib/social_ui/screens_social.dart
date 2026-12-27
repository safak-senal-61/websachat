part of 'pages.dart';

extension _SocialScreens on _DesignPageState {
  Future<void> _openDm(String uid) async {
    final r = await _act('dm_open', {'user_id': uid});
    if (r is Map && r['conversation_id'] != null && mounted) {
      _push('/chat?c=${r['conversation_id']}');
    }
  }

  Future<void> _openComments(String postId) async {
    if (postId.isEmpty) return;
    try {
      final post = await _api.object('post_get', {'post_id': postId});
      if (!mounted || post.isEmpty) return;
      await _commentsSheet(post);
    } on Object catch (e) {
      _showNotice(e);
    }
  }

  Future<void> _commentsSheet(Map<String, dynamic> initial) async {
    final controller = TextEditingController();
    var post = initial;
    String? error;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.colors.surface,
        showDragHandle: false,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheet) {
            final colors = ctx.colors;
            Future<void> add() async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              try {
                final updated = await _api.object('comment_add', {
                  'post_id': _s(post['id']),
                  'body': text,
                });
                controller.clear();
                ref.invalidate(appQueryProvider);
                setSheet(() {
                  post = updated;
                  error = null;
                });
              } on Object catch (e) {
                setSheet(() => error = appErrorText(e));
              }
            }

            Future<void> like() async {
              try {
                final updated = await _api.object('post_like', {
                  'post_id': _s(post['id']),
                });
                ref.invalidate(appQueryProvider);
                setSheet(() {
                  post = {
                    ...post,
                    'likes': updated['likes'],
                    'liked': updated['liked'],
                  };
                  error = null;
                });
              } on Object catch (e) {
                setSheet(() => error = appErrorText(e));
              }
            }

            final comments = [
              for (final c in _asList(post['comment_list'])) _asMap(c),
            ];
            final author = _asMap(post['author']);
            final liked = post['liked'] == true;
            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  12 + MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: SizedBox(
                  height: MediaQuery.of(ctx).size.height * .72,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: SocialDecoration(
                            color: colors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Yorumlar',
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          ProfileAvatar(
                            name: _s(author['name'], '?'),
                            imageUrl: _mediaUrl(_s(author['avatar_media_id'])),
                            size: 32,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${_s(author['name'], 'Gönderi')} · '
                              '${_s(post['body']).isEmpty ? 'Fotoğraf' : _s(post['body'])}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 14,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TextButton.icon(
                            onPressed: like,
                            icon: Icon(
                              liked
                                  ? Icons.favorite_rounded
                                  : LucideIcons.heart,
                              size: 18,
                              color: liked ? colors.accent : null,
                            ),
                            label: Text('${post['likes'] ?? 0} beğeni'),
                          ),
                          Text('${post['comments'] ?? comments.length} yorum'),
                        ],
                      ),
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            error!,
                            style: TextStyle(
                              color: Theme.of(ctx).colorScheme.error,
                            ),
                          ),
                        ),
                      Expanded(
                        child: comments.isEmpty
                            ? Center(
                                child: Text(
                                  'Henüz yorum yok. İlk yorumu sen yaz.',
                                  style: TextStyle(color: colors.textSecondary),
                                ),
                              )
                            : ListView.separated(
                                itemCount: comments.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, index) {
                                  final c = comments[index];
                                  final ca = _asMap(c['author']);
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      ProfileAvatar(
                                        name: _s(ca['name'], '?'),
                                        imageUrl: _mediaUrl(
                                          _s(ca['avatar_media_id']),
                                        ),
                                        size: 30,
                                      ),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${_s(ca['name'], 'Kullanıcı')}  ·  ${_ago(c['created_at'])}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(_s(c['body'])),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: controller,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => add(),
                        decoration: const InputDecoration(
                          hintText: 'Yorum yaz…',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _postActions(Map<String, dynamic> post) async {
    final id = _s(post['id']);
    if (id.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.pencil),
              title: const Text('Gönderiyi düzenle'),
              onTap: () {
                Navigator.pop(ctx);
                _editPost(post);
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.trash2),
              title: const Text('Gönderiyi sil'),
              onTap: () {
                Navigator.pop(ctx);
                _deletePost(post);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editPost(Map<String, dynamic> post) async {
    final id = _s(post['id']);
    if (id.isEmpty) return;
    final controller = TextEditingController(text: _s(post['body']));
    String? error;
    try {
      final saved = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.colors.surface,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheet) => SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                16 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Gönderiyi düzenle',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    minLines: 3,
                    maxLines: 8,
                    maxLength: 2200,
                    decoration: const InputDecoration(
                      hintText: 'Gönderi metni',
                    ),
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                    ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () async {
                      try {
                        await _api.call('post_update', {
                          'post_id': id,
                          'body': controller.text.trim(),
                        });
                        ref.invalidate(appQueryProvider);
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } on Object catch (e) {
                        setSheet(() => error = appErrorText(e));
                      }
                    },
                    child: const Text('Kaydet'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (saved == true) _showNotice('Gönderi güncellendi.');
    } finally {
      controller.dispose();
    }
  }

  Future<void> _deletePost(Map<String, dynamic> post) async {
    final id = _s(post['id']);
    if (id.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gönderiyi sil'),
        content: const Text('Bu gönderi profilinden kaldırılacak. Emin misin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final result = await _act('post_delete', {'post_id': id});
    if (result != null) {
      _showNotice('Gönderi silindi.');
      if (mounted && _asset == 's18') _back();
    }
  }

  // ---- s16 feed ------------------------------------------------------------------

  Widget _feedBody() {
    final colors = context.colors;
    final posts = [
      for (final p in _ql('feed', {'mode': _feedMode})) _asMap(p),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xxs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: SocialDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadii.control),
                border: Border.all(color: colors.divider),
              ),
              child: Row(
                children: [
                  for (final item in const [
                    ('Takip ettiklerin', 'following'),
                    ('Senin için', 'foryou'),
                  ])
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _set(() => _feedMode = item.$2),
                        child: AnimatedContainer(
                          duration: context.reduceMotion
                              ? Duration.zero
                              : AppMotion.short,
                          curve: MotionSpec.emphasized,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: SocialDecoration(
                            color: _feedMode == item.$2
                                ? colors.strong
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(AppRadii.chip),
                          ),
                          child: Text(
                            item.$1,
                            textAlign: TextAlign.center,
                            style: context.text.labelMedium?.copyWith(
                              color: _feedMode == item.$2
                                  ? colors.onStrong
                                  : colors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (posts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.xxl,
              ),
              child: Column(
                children: [
                  Icon(
                    LucideIcons.newspaper,
                    size: 32,
                    color: colors.textDisabled,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _feedMode == 'following'
                        ? 'Takip ettiklerinden henüz gönderi yok.'
                        : 'Henüz gönderi yok. İlkini sen paylaş.',
                    textAlign: TextAlign.center,
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < posts.length; i++)
              StaggeredReveal(index: i, child: _feedPost(posts[i])),
        ],
      ),
    );
  }

  Widget _feedPost(Map<String, dynamic> post) {
    final colors = context.colors;
    final author = _asMap(post['author']);
    final media = _asList(post['media']);
    final first = media.isEmpty
        ? const <String, dynamic>{}
        : _asMap(media.first);
    final mediaUrl = media.isEmpty ? null : _mediaUrl(_s(first['id']));
    final body = _s(post['body']).trim();
    final id = _s(post['id']);
    final liked = post['liked'] == true;
    final header = _feedHeader(
      author,
      post['created_at'],
      overMedia: mediaUrl != null,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mediaUrl != null)
            DoubleTapLike(
              liked: liked,
              onLike: () => _act('post_like', {'post_id': id}),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.media),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      mediaImage(
                        mediaUrl,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => ColoredBox(
                          color: colors.surfaceElevated,
                          child: Center(
                            child: Icon(
                              LucideIcons.imageOff,
                              color: colors.textDisabled,
                            ),
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: SocialDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.center,
                            colors: [
                              Colors.black.withValues(alpha: .55),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      Positioned(left: 10, right: 10, top: 10, child: header),
                    ],
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 2, 2, 0),
              child: header,
            ),
          if (body.isNotEmpty)
            DoubleTapLike(
              liked: liked,
              onLike: () => _act('post_like', {'post_id': id}),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  2,
                  mediaUrl == null ? AppSpacing.xs : AppSpacing.sm,
                  2,
                  4,
                ),
                child: Text(
                  body,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium?.copyWith(
                    height: 1.4,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xxs),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => _act('post_like', {'post_id': id}),
                style: TextButton.styleFrom(
                  foregroundColor: colors.textSecondary,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                ),
                icon: AnimatedSwitcher(
                  duration: context.reduceMotion
                      ? Duration.zero
                      : AppMotion.standard,
                  switchInCurve: MotionSpec.spring,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Icon(
                    liked ? Icons.favorite_rounded : LucideIcons.heart,
                    key: ValueKey(liked),
                    size: 19,
                    color: liked ? colors.accent : colors.textSecondary,
                  ),
                ),
                label: Text(
                  '${post['likes'] ?? 0}',
                  style: context.text.labelLarge?.copyWith(
                    color: liked ? colors.accent : colors.textSecondary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openComments(id),
                style: TextButton.styleFrom(
                  foregroundColor: colors.textSecondary,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                ),
                icon: const Icon(LucideIcons.messageCircle, size: 18),
                label: Text(
                  '${post['comments'] ?? 0}',
                  style: context.text.labelLarge?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              if (author['id'] != null && author['id'] == _qm('me')['id'])
                AnimatedIconButton(
                  icon: LucideIcons.ellipsis,
                  semanticLabel: 'Gönderi seçenekleri',
                  onPressed: () => _postActions(post),
                ),
              IconButton(
                tooltip: 'Paylaş',
                onPressed: () => _copy(_postLink(id)),
                icon: Icon(
                  LucideIcons.share,
                  size: 18,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Divider(height: 1, color: colors.divider),
        ],
      ),
    );
  }

  Widget _feedHeader(
    Map<String, dynamic> author,
    Object? createdAt, {
    required bool overMedia,
  }) {
    final uid = _s(author['id']);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: uid.isEmpty ? null : () => _push('/profile?u=$uid'),
      child: _feedHeaderRow(author, createdAt, overMedia: overMedia),
    );
  }

  Widget _feedHeaderRow(
    Map<String, dynamic> author,
    Object? createdAt, {
    required bool overMedia,
  }) {
    final colors = context.colors;
    final name = _s(author['name'], 'Kullanıcı');
    final avatarUrl = _mediaUrl(_s(author['avatar_media_id']));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProfileAvatar(
          name: name,
          imageUrl: avatarUrl,
          size: 30,
          ringColor: overMedia ? Colors.white : null,
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelLarge?.copyWith(
                  color: overMedia ? Colors.white : colors.textPrimary,
                  fontWeight: FontWeight.w700,
                  shadows: overMedia
                      ? const [Shadow(color: Colors.black54, blurRadius: 4)]
                      : null,
                ),
              ),
              Text(
                '${_handle(author)}  ·  ${_ago(createdAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelSmall?.copyWith(
                  color: overMedia
                      ? Colors.white.withValues(alpha: .82)
                      : colors.textSecondary,
                  shadows: overMedia
                      ? const [Shadow(color: Colors.black45, blurRadius: 3)]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---- s17 new post -----------------------------------------------------------------

  Future<void> _pickPostPhoto() async {
    if (_postMediaBusy || _postMediaId != null) {
      return;
    }
    XFile? picked;
    try {
      picked = await _photoPicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );
    } on Object catch (e) {
      _showNotice(e);
      return;
    }
    if (picked == null || !mounted) return;
    try {
      final rawBytes = await picked.readAsBytes();
      if (rawBytes.isEmpty) {
        throw const ApiException(422, 'empty_photo', 'Seçilen fotoğraf boş.');
      }
      if (!mounted) return;
      final cropped = await PhotoCropScreen.open(context, rawBytes);
      if (cropped == null || !mounted) return;
      _set(() => _postMediaBusy = true);
      final mediaId = await ref
          .read(mediaUploaderProvider)
          .uploadPhoto(bytes: cropped, mimeType: 'image/png');
      if (!mounted) return;
      _set(() => _postMediaId = mediaId);
    } on Object catch (e) {
      _showNotice(e);
    } finally {
      if (mounted) _set(() => _postMediaBusy = false);
    }
  }

  Future<void> _peoplePicker() async {
    final friends = await _api
        .object('friends')
        .catchError((_) => <String, dynamic>{});
    final people = await _api.list('people', {}).catchError((_) => <dynamic>[]);
    final seen = <String>{};
    final all = [
      for (final p in [..._asList(friends['friends']), ...people])
        if (seen.add(_s(_asMap(p)['id']))) _asMap(p),
    ];
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.surface,
      builder: (ctx) => SafeArea(
        child: all.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Henüz kimse yok.'),
              )
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final p in all)
                    ListTile(
                      title: Text(_s(p['name'])),
                      subtitle: Text(_handle(p)),
                      onTap: () {
                        Navigator.pop(ctx);
                        _openDm(_s(p['id']));
                      },
                    ),
                ],
              ),
      ),
    );
  }

  Future<void> _openEmojiPicker() async {
    const emojis = [
      '😀',
      '😂',
      '😍',
      '🔥',
      '❤️',
      '👏',
      '🎉',
      '🙌',
      '😭',
      '😎',
      '🥳',
      '👍',
    ];
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              for (final e in emojis)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    _chat.text = '${_chat.text}$e';
                    Navigator.pop(ctx);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(e, style: const TextStyle(fontSize: 28)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleVoiceRecord(String cid, String peerId) async {
    final recorder = _voiceRecorder ??= AudioRecorder();
    if (!_recordingVoice) {
      final hasPerm = await recorder.hasPermission();
      if (!hasPerm) {
        _showNotice('Sesli mesaj için mikrofon izni gerekli.');
        return;
      }
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      if (mounted) _set(() => _recordingVoice = true);
      return;
    }

    final filePath = await recorder.stop();
    if (mounted) _set(() => _recordingVoice = false);
    if (filePath == null || filePath.isEmpty) return;
    try {
      final bytes = await File(filePath).readAsBytes();
      if (bytes.isEmpty) return;
      final mediaId = await ref
          .read(mediaUploaderProvider)
          .uploadPhoto(bytes: bytes, mimeType: 'audio/mp4');
      final res = await _act('dm_send', {
        'conversation_id': cid,
        'kind': 'audio',
        'media_id': mediaId,
        'body': '🎤 Sesli mesaj',
      });
      if (res != null && peerId.isNotEmpty) {
        ref.read(realtimeClientProvider).send(peerId, {
          'kind': 'dm_notify',
          'conversation_id': cid,
        });
      }
    } on Object catch (e) {
      _showNotice(e);
    }
  }

  Future<void> _playVoiceMessage(String mediaId) async {
    try {
      final url = await ref.read(mediaUrlProvider(mediaId).future);
      final player = _voicePlayer ??= AudioPlayer();
      await player.stop();
      await player.play(UrlSource(url));
    } on Object catch (e) {
      _showNotice(e);
    }
  }

  Future<void> _startCall(String peerId, CallMode mode) async {
    if (_busy || peerId.isEmpty) return;
    _set(() => _busy = true);
    try {
      final ctrl = ref.read(callControllerProvider.notifier);
      if (ref.read(callControllerProvider).room != null) {
        await ctrl.end();
        ctrl.reset();
      }
      await ctrl.host(mode);
      final st = ref.read(callControllerProvider);
      final text = failureText(st.failure);
      if (text != null || st.room == null) {
        _showNotice(text ?? 'Arama başlatılamadı.');
        ctrl.reset();
        return;
      }
      final res = await ref.read(callInvitesProvider).ring(peerId, st.room!);
      if (res != RingResult.sent) {
        _showNotice('Kişi şu an çevrimdışı olabilir, arama çalmadı.');
      }
      if (mounted) _push('/room');
    } finally {
      if (mounted) _set(() => _busy = false);
    }
  }

  Widget _postMediaFooter() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TextButton.icon(
          onPressed: () => _set(
            () => _postFit = _postFit == 'contain' ? 'cover' : 'contain',
          ),
          icon: Icon(
            _postFit == 'contain' ? LucideIcons.scan : LucideIcons.crop,
          ),
          label: Text(_postFit == 'contain' ? 'Kırp ve doldur' : 'Tam sığdır'),
        ),
      ],
    ),
  );
}
