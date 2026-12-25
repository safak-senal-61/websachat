part of 'pages.dart';

extension _SocialScreens on _DesignPageState {
  Future<void> _openDm(String uid) async {
    final r = await _act('dm_open', {'user_id': uid});
    if (r is Map && r['conversation_id'] != null && mounted) {
      _push('/chat?c=${r['conversation_id']}');
    }
  }

  FigmaItem _postItem(Map<String, dynamic> p, {bool open = true}) {
    final a = _asMap(p['author']);
    final id = _s(p['id']);
    final media = _asList(p['media']);
    final firstMedia = media.isEmpty
        ? const <String, dynamic>{}
        : _asMap(media.first);
    final mediaUrl = media.isEmpty ? null : _mediaUrl(_s(firstMedia['id']));
    final mine = _s(a['id']) == _s(_qm('me')['id']);
    final taps = <String, VoidCallback>{
      '248': () => _act('post_like', {'post_id': id}),
      '32': () => _openComments(id),
      'Paylaş': () => _copy(_postLink(id)),
    };
    if (mine) taps['dots'] = () => _postActions(p);
    return FigmaItem(
      dropMedia: mediaUrl == null,
      imageUrls: mediaUrl == null ? const [] : [mediaUrl],
      imageFit: _s(firstMedia['fit'], 'cover'),
      avatarUrl: _mediaUrl(_s(a['avatar_media_id'])),
      seed: _s(a['name']),
      texts: [
        _s(a['name']),
        '${_handle(a)}  ·  ${_ago(p['created_at'])}',
        _s(p['body']),
        '${p['likes'] ?? 0}',
        '${p['comments'] ?? 0}',
        'Paylaş',
      ],
      taps: taps,
      onTap: open ? () => _push('/post?id=$id') : null,
    );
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
                          decoration: BoxDecoration(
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
                            imageUrl: _mediaUrl(
                              _s(author['avatar_media_id']),
                            ),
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
                              liked ? Icons.favorite_rounded : LucideIcons.heart,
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
                                  style: TextStyle(
                                    color: colors.textSecondary,
                                  ),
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

  void _wireFeed(_H h) {
    h.names['plus'] = () => _push('/post-new');
    h.replace['2:373'] = (_) => _feedBody();
  }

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
              decoration: BoxDecoration(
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
                          decoration: BoxDecoration(
                            color: _feedMode == item.$2
                                ? colors.strong
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(
                              AppRadii.chip,
                            ),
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
                        decoration: BoxDecoration(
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
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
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
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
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

  void _wirePostNew(_H h) {
    final me = _qm('me');
    final myAvatar = _mediaUrl(_s(me['avatar_media_id']));
    final myName = _s(me['name'], 'Sen');
    h.replace['2:1243'] = (n) => ClipOval(
      child: myAvatar != null && myAvatar.isNotEmpty
          ? mediaImage(
              myAvatar,
              width: n.w,
              height: n.h,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => CircleAvatar(
                radius: n.w / 2,
                backgroundColor: _lime,
                child: Text(
                  _first(myName).isEmpty
                      ? '?'
                      : _first(myName)[0].toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF15131D),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            )
          : CircleAvatar(
              radius: n.w / 2,
              backgroundColor: _lime,
              child: Text(
                _first(myName).isEmpty ? '?' : _first(myName)[0].toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF15131D),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );
    h.overrides['Duru Yılmaz'] = myName;
    h.overrides['@duru'] = me.isEmpty ? '' : _handle(me);
    h.inputs['Şehir uyurken ışıklar başka güzel.'] = FigmaInput(
      _compose,
      maxLines: 6,
    );
    final preview = _mediaUrl(_postMediaId);
    if (_postMediaId == null) {
      h.hide.addAll(['2:1253', '2:1254']);
    } else {
      if (preview == null) {
        h.replace['2:1253'] = (n) => SizedBox(
          width: n.w,
          height: n.h,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
        h.textById['2:1255'] = 'Fotoğraf hazırlanıyor';
      } else {
        h.replace['2:1253'] = (n) => ClipRRect(
          borderRadius: BorderRadius.circular(n.radius > 0 ? n.radius : 12),
          child: mediaImage(
            preview,
            width: n.w,
            height: n.h,
            fit: _postFit == 'contain' ? BoxFit.contain : BoxFit.cover,
          ),
        );
        h.textById['2:1255'] = _postFit == 'contain'
            ? '1 fotoğraf · tam sığdır'
            : '1 fotoğraf · kırpıldı';
      }
      void removePhoto() {
        if (_postMediaBusy) return;
        _set(() => _postMediaId = null);
      }

      h.ids['2:1256'] = removePhoto;
      h.labels['Kaldır'] = removePhoto;
    }
    h.labels['Fotoğraf'] = _pickPostPhoto;
    h.labels['Video'] = () => _soon('Video ekleme');
    h.names['Ana eylem'] = () async {
      if (_postMediaBusy) {
        _showNotice('Fotoğraf yükleniyor, lütfen bekle.');
        return;
      }
      final body = _compose.text.trim();
      if (body.isEmpty && _postMediaId == null) {
        _showNotice('Önce bir şeyler yaz veya fotoğraf ekle.');
        return;
      }
      final args = <String, dynamic>{'body': body};
      if (_postMediaId != null) {
        args['media_ids'] = [_postMediaId];
        args['media_fit'] = _postFit;
      }
      final r = await _act('post_create', args);
      if (r != null && mounted) {
        _set(() {
          _postMediaId = null;
          _postFit = 'cover';
        });
        context.go('/feed');
      }
    };
  }

  // ---- s18 post ---------------------------------------------------------------------------

  void _wirePost(_H h) {
    // The page title is already in the app bar; drop the duplicate heading.
    h.hide.add('2:1272');
    final id = _params['id'];
    final post = id == null
        ? const <String, dynamic>{}
        : _qm('post_get', {'post_id': id});
    final comments = [for (final c in _asList(post['comment_list'])) _asMap(c)];
    if (post.isNotEmpty) {
      h.list(
        '2:381',
        FigmaList(
          templates: const [1],
          from: 1,
          items: [_postItem(post, open: false)],
        ),
      );
    }
    h.list(
      '2:381',
      FigmaList(
        templates: const [3],
        from: 3,
        to: 5,
        empty: 'Henüz yorum yok.',
        items: [
          for (final c in comments)
            FigmaItem(
              seed: _s(_asMap(c['author'])['name']),
              avatarUrl: _mediaUrl(_s(_asMap(c['author'])['avatar_media_id'])),
              texts: [
                _s(_asMap(c['author'])['name']),
                _ago(c['created_at']),
                _s(c['body']),
              ],
              onTap: () => _push('/profile?u=${_asMap(c['author'])['id']}'),
            ),
        ],
      ),
    );
    Future<void> send() async {
      final t = _chat.text.trim();
      if (t.isEmpty || id == null) return;
      _chat.clear();
      await _act('comment_add', {'post_id': id, 'body': t});
    }

    h.inputs['Yorum yaz…'] = FigmaInput(_chat, onSubmit: send);
    h.names['Gönder'] = send;
    h.names['send'] = send;
  }

  // ---- s19 messages -------------------------------------------------------------------------

  void _wireMessages(_H h) {
    h.hide.add('2:1321');
    final convs = [for (final c in _ql('dm_list')) _asMap(c)];
    final q = _search.text.trim().toLowerCase();
    var list = convs;
    if (q.isNotEmpty) {
      list = [
        for (final c in list)
          if (_s(_asMap(c['peer'])['name']).toLowerCase().contains(q) ||
              _s(_asMap(c['peer'])['handle']).toLowerCase().contains(q))
            c,
      ];
    }
    if (_msgTab == 'Okunmamış') {
      list = [
        for (final c in list)
          if ((c['unread'] as num? ?? 0) > 0) c,
      ];
    }
    h.inputs['Kişi veya sohbet ara'] = FigmaInput(_search);
    h.list(
      '2:1328',
      FigmaList(
        templates: const [0, 1],
        from: 0,
        to: 3,
        items: _chips(
          const ['Tümü', 'Okunmamış', 'Aramalar'],
          _msgTab,
          (l) => _set(() => _msgTab = l),
        ),
      ),
    );
    h.list(
      '2:385',
      FigmaList(
        templates: const [4, 5],
        from: 4,
        to: 7,
        empty: _msgTab == 'Aramalar'
            ? 'Arama geçmişi henüz kaydedilmiyor.'
            : (_msgTab == 'Okunmamış'
                  ? 'Okunmamış mesajın yok.'
                  : 'Henüz sohbetin yok. Yeni mesaj ile başla.'),
        items: _msgTab == 'Aramalar'
            ? const []
            : [
                for (final c in list)
                  FigmaItem(
                    seed: _s(_asMap(c['peer'])['name']),
                    avatarUrl: _mediaUrl(
                      _s(_asMap(c['peer'])['avatar_media_id']),
                    ),
                    variant: (c['unread'] as num? ?? 0) > 0 ? 0 : 1,
                    texts: [
                      _s(_asMap(c['peer'])['name']),
                      _s(c['last'], 'Sohbeti başlat'),
                      (c['unread'] as num? ?? 0) > 0
                          ? '${c['unread']} yeni'
                          : _ago(c['last_at']),
                    ],
                    onTap: () => _push('/chat?c=${c['conversation_id']}'),
                  ),
              ],
      ),
    );
    h.list(
      '2:385',
      FigmaList(templates: const [4], from: 7, to: 9, items: const []),
    );
    h.labels['Yeni mesaj'] = _peoplePicker;
    h.names['search'] = () => _push('/friends');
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

  // ---- s20 chat ----------------------------------------------------------------------------------

  void _wireChat(_H h) {
    final cid = _params['c'];
    final t = cid == null
        ? const <String, dynamic>{}
        : _qm('dm_thread', {'conversation_id': cid});
    final peer = _asMap(t['peer']);
    final msgs = [for (final m in _asList(t['messages'])) _asMap(m)];
    _lastCount = msgs.length;
    h.list(
      '2:389',
      FigmaList(
        templates: const [0],
        from: 0,
        items: [
          FigmaItem(
            seed: _s(peer['name'], '?'),
            avatarUrl: _mediaUrl(_s(peer['avatar_media_id'])),
            texts: [
              _s(peer['name']),
              peer['online'] == true ? 'Şu an aktif' : _handle(peer),
            ],
            onTap: () => _push('/profile?u=${peer['id']}'),
            taps: {
              'phone': () => _startCall(_s(peer['id']), CallMode.voice),
              'video': () => _startCall(_s(peer['id']), CallMode.video),
            },
          ),
        ],
      ),
    );
    h.list(
      '2:389',
      FigmaList(
        templates: const [2, 3],
        from: 1,
        to: 7,
        empty: 'Henüz mesaj yok. Merhaba de.',
        items: [
          for (final m in msgs)
            FigmaItem(
              seed: _s(peer['name']),
              variant: m['mine'] == true ? 1 : 0,
              texts: [
                m['kind'] == 'audio'
                    ? '🎤 Sesli mesaj (Dinlemek için dokun)'
                    : _s(m['body']),
                _clock(m['created_at']),
              ],
              onTap: m['kind'] == 'audio' && _s(m['media_id']).isNotEmpty
                  ? () => _playVoiceMessage(_s(m['media_id']))
                  : null,
            ),
        ],
      ),
    );
    Future<void> send() async {
      final text = _chat.text.trim();
      if (text.isEmpty || cid == null) return;
      _chat.clear();
      final res = await _act('dm_send', {'conversation_id': cid, 'body': text});
      if (res != null) {
        final peerId = _s(peer['id']);
        if (peerId.isNotEmpty) {
          ref.read(realtimeClientProvider).send(peerId, {
            'kind': 'dm_notify',
            'conversation_id': cid,
          });
        }
      }
    }

    h.replace['2:1406'] = (n) => Container(
      width: n.w,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Emoji',
            icon: const Icon(LucideIcons.smile, size: 22),
            onPressed: _openEmojiPicker,
          ),
          IconButton(
            tooltip: _recordingVoice ? 'Kaydı durdur ve gönder' : 'Sesli mesaj',
            icon: Icon(
              _recordingVoice
                  ? LucideIcons.circleStop
                  : LucideIcons.mic,
              color: _recordingVoice ? Colors.redAccent : null,
              size: 22,
            ),
            onPressed: cid == null
                ? null
                : () => _toggleVoiceRecord(cid, _s(peer['id'])),
          ),
          Expanded(
            child: TextField(
              controller: _chat,
              onSubmitted: (_) => send(),
              decoration: const InputDecoration(
                hintText: 'Mesaj yaz…',
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Gönder',
            icon: const Icon(LucideIcons.send, size: 22),
            onPressed: send,
          ),
        ],
      ),
    );
    h.names['back'] = () {
      ref.invalidate(appQueryProvider(AppQuery('dm_unread_count')));
      ref.invalidate(appQueryProvider(AppQuery('dm_list')));
      context.go('/messages');
    };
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

  // ---- s24 notifications ----------------------------------------------------------------------------

  void _wireNotifications(_H h) {
    final n = _qm('notifications');
    var items = [for (final i in _asList(n['items'])) _asMap(i)];
    const room = {'room'};
    if (_notifTab == 'Etkileşimler') {
      items = [
        for (final i in items)
          if (!room.contains(i['kind'])) i,
      ];
    } else if (_notifTab == 'Odalar') {
      items = [
        for (final i in items)
          if (room.contains(i['kind'])) i,
      ];
    }
    h.list(
      '2:1415',
      FigmaList(
        templates: const [0, 1],
        from: 0,
        to: 3,
        items: _chips(
          const ['Tümü', 'Etkileşimler', 'Odalar'],
          _notifTab,
          (l) => _set(() => _notifTab = l),
        ),
      ),
    );
    void open(Map<String, dynamic> i) {
      final ref0 = _s(i['ref']);
      final actor = _s(i['actor_id']);
      switch (_s(i['kind'])) {
        case 'follow' || 'friend':
          if ((actor.isNotEmpty ? actor : ref0).isNotEmpty) {
            _push('/profile?u=${actor.isNotEmpty ? actor : ref0}');
          }
        case 'like' || 'comment':
          if (ref0.isNotEmpty) _push('/post?id=$ref0');
        case 'gift':
          if (actor.isNotEmpty) _push('/profile?u=$actor');
        default:
          context.go('/rooms');
      }
    }

    h.list(
      '2:405',
      FigmaList(
        templates: const [3, 5],
        from: 3,
        to: 9,
        empty: 'Henüz bildirimin yok.',
        items: [
          for (final i in items)
            FigmaItem(
              seed: _s(i['body']),
              variant: i['read'] == true ? 1 : 0,
              texts: [_s(i['body']), _ago(i['created_at'])],
              onTap: () => open(i),
            ),
        ],
      ),
    );
    h.labels['Bugün|Tümünü okundu işaretle'] = () =>
        _act('notifications_read', const {});
    h.labels['Tümünü okundu işaretle'] = () =>
        _act('notifications_read', const {});
  }

  // ---- s27 friends ------------------------------------------------------------------------------------

  void _wireFriends(_H h) {
    final f = _qm('friends');
    bool match(Map<String, dynamic> p) {
      final q = _query.toLowerCase();
      return q.isEmpty ||
          _s(p['name']).toLowerCase().contains(q) ||
          _s(p['handle']).toLowerCase().contains(q);
    }

    List<Map<String, dynamic>> src(String k) => [
      for (final p in _asList(f[k]))
        if (match(_asMap(p))) _asMap(p),
    ];
    final friends = src('friends');
    final reqs = src('requests');
    final sugg = src('suggestions');
    h.inputs['Ad veya kullanıcı adı ara'] = FigmaInput(_search);
    h.list(
      '2:1543',
      FigmaList(
        templates: const [0, 1],
        from: 0,
        to: 3,
        items: _chips(
          const ['Arkadaşlar', 'İstekler', 'Önerilen'],
          _friendTab,
          (l) => _set(() => _friendTab = l),
          text: (l) =>
              l == 'İstekler' ? 'İstekler ${_asList(f['requests']).length}' : l,
        ),
      ),
    );
    final shown = switch (_friendTab) {
      'İstekler' => reqs,
      'Önerilen' => sugg,
      _ => friends,
    };
    h.list(
      '2:417',
      FigmaList(
        templates: const [3],
        from: 3,
        items: [
          FigmaItem(texts: [_friendTab, '${shown.length} kişi']),
        ],
      ),
    );
    h.list(
      '2:417',
      FigmaList(
        templates: const [4, 7],
        from: 4,
        to: 8,
        empty: switch (_friendTab) {
          'İstekler' => 'Bekleyen isteğin yok.',
          'Önerilen' => 'Şu an öneri yok.',
          _ => 'Henüz arkadaşın yok. Önerilenlerden ekle.',
        },
        items: [
          for (final p in shown)
            if (_friendTab == 'Arkadaşlar')
              FigmaItem(
                seed: _s(p['name']),
                avatarUrl: _mediaUrl(_s(p['avatar_media_id'])),
                variant: 0,
                texts: [
                  _s(p['name']),
                  '${p['online'] == true ? 'Çevrimiçi' : 'Çevrimdışı'}  ·  ${_handle(p)}',
                  'Mesaj',
                ],
                onTap: () => _push('/profile?u=${p['id']}'),
                taps: {'Mesaj': () => _openDm(_s(p['id']))},
              )
            else
              FigmaItem(
                seed: _s(p['name']),
                avatarUrl: _mediaUrl(_s(p['avatar_media_id'])),
                variant: 1,
                texts: [
                  _s(p['name']),
                  _handle(p),
                  _friendTab == 'Önerilen' ? 'Ekle' : 'Kabul et',
                ],
                onTap: () => _push('/profile?u=${p['id']}'),
                taps: {
                  'Kabul et': () => _friendTab == 'Önerilen'
                      ? _act('friend_request', {'user_id': p['id']})
                      : _act('friend_respond', {
                          'user_id': p['id'],
                          'accept': true,
                        }),
                },
              ),
        ],
      ),
    );
    h.labels['Davet bağlantısını paylaş'] = () => _copy(_share);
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
            _postFit == 'contain'
                ? LucideIcons.scan
                : LucideIcons.crop,
          ),
          label: Text(_postFit == 'contain' ? 'Kırp ve doldur' : 'Tam sığdır'),
        ),
      ],
    ),
  );
}
