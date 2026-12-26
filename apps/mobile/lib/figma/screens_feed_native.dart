part of 'pages.dart';

/// Editorial redesign of the feed, post, messages and calls group (s16–s23).
///
/// The screens reuse the controllers, queries and actions of
/// [_DesignPageState]; only the layout changes.
extension _FeedEditorial on _DesignPageState {
  bool get _isFeedEditorial =>
      const {
        's16',
        's17',
        's18',
        's19',
        's20',
        's21',
        's22',
        's23',
      }.contains(_asset);

  Widget _feedEditorial(BuildContext context) {
    switch (_asset) {
      case 's16':
        return _feedView(context);
      case 's17':
        return _postNewView(context);
      case 's18':
        return _postView(context);
      case 's19':
        return _messagesView(context);
      case 's20':
        return _chatView(context);
      case 's21':
        return _incomingCallView(context);
      case 's22':
        return _voiceCallView(context);
      default:
        return _videoCallView(context);
    }
  }

  // ---- s16 feed -----------------------------------------------------------

  Widget _feedView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    final gutter = context.pageGutter;
    final body = _feedBody();
    final loading = _loadingNow;
    final content = Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(gutter, AppSpacing.xxs, gutter - 8, 0),
              child: SizedBox(
                height: AppSizes.minTapTarget,
                child: Row(
                  children: [
                    Text(
                      'Akış',
                      style: context.text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    AnimatedIconButton(
                      icon: LucideIcons.plus,
                      semanticLabel: 'Yeni gönderi',
                      onPressed: () => _push('/post-new'),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: MotionSpec.of(context, MotionSpec.short),
              switchInCurve: MotionSpec.emphasized,
              switchOutCurve: MotionSpec.exit,
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('feed-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: body,
              ),
            ),
          ],
        ),
      ),
    );
    return _withSkeleton(content, loading);
  }

  // ---- s17 new post -------------------------------------------------------

  Widget _postNewView(BuildContext context) {
    final notice = _error ?? _notice;
    final colors = context.colors;
    final me = _qm('me');
    final myAvatar = _mediaUrl(_s(me['avatar_media_id']));
    final myName = _s(me['name'], 'Sen');
    final preview = _mediaUrl(_postMediaId);

    Future<void> publish() async {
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
        this.context.go('/feed');
      }
    }

    void removePhoto() {
      if (_postMediaBusy) return;
      _set(() => _postMediaId = null);
    }

    return _AuthPage(
      top: _AuthBack(onPressed: _back),
      notice: notice,
      body: [
        const RevealOnMount(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AuthEyebrow('YENİ GÖNDERİ'),
              SizedBox(height: AppSpacing.xs),
              _AuthHeadline('Gönderi oluştur'),
              SizedBox(height: AppSpacing.sm),
              _AuthLead('Bir anını paylaş veya sohbet başlat.'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            ProfileAvatar(
              name: myName,
              imageUrl: myAvatar,
              size: AppSizes.avatarMedium,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    myName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    me.isEmpty ? '' : _handle(me),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const _MetaTag(label: 'Herkese açık'),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        CustomTextField(
          controller: _compose,
          label: 'Gönderi metni',
          hint: 'Şehir uyurken ışıklar başka güzel.',
          icon: LucideIcons.pencil,
          maxLines: 6,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_postMediaId != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.media),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: preview == null
                  ? ColoredBox(
                      color: colors.surfaceElevated,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : mediaImage(
                      preview,
                      fit: _postFit == 'contain'
                          ? BoxFit.contain
                          : BoxFit.cover,
                      gaplessPlayback: true,
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  preview == null
                      ? 'Fotoğraf hazırlanıyor'
                      : (_postFit == 'contain'
                            ? '1 fotoğraf · tam sığdır'
                            : '1 fotoğraf · kırpıldı'),
                  style: context.text.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              TextButton(
                onPressed: _postMediaBusy ? null : removePhoto,
                child: const Text('Kaldır'),
              ),
            ],
          ),
        ] else ...[
          const _AuthEyebrow('GÖNDERİNE EKLE'),
          const SizedBox(height: AppSpacing.xs),
          Divider(color: colors.divider),
          _EditorialRow(
            title: 'Fotoğraf',
            subtitle: 'Galerinden bir fotoğraf seç',
            onTap: _postMediaBusy ? null : _pickPostPhoto,
          ),
          Divider(color: colors.divider),
          _EditorialRow(
            title: 'Video',
            subtitle: 'Video ekleme yakında',
            onTap: () => _soon('Video ekleme'),
          ),
          Divider(color: colors.divider),
        ],
      ],
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_postMediaId != null) _postMediaFooter(),
          PremiumButton(
            label: 'Paylaş',
            icon: LucideIcons.send,
            loading: _postMediaBusy,
            onPressed: publish,
          ),
        ],
      ),
    );
  }

  // ---- s18 post and comments ----------------------------------------------

  Widget _postView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
    final id = _params['id'];
    final post = id == null
        ? const <String, dynamic>{}
        : _qm('post_get', {'post_id': id});
    final comments = [
      for (final c in _asList(post['comment_list'])) _asMap(c),
    ];

    Future<void> send() async {
      final t = _chat.text.trim();
      if (t.isEmpty || id == null) return;
      _chat.clear();
      await _act('comment_add', {'post_id': id, 'body': t});
    }

    final content = Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter - 12,
                AppSpacing.xxs,
                gutter - 12,
                0,
              ),
              child: SizedBox(
                height: AppSizes.minTapTarget,
                child: Row(
                  children: [
                    AnimatedIconButton(
                      icon: LucideIcons.arrowLeft,
                      semanticLabel: 'Geri',
                      onPressed: _back,
                    ),
                    Expanded(
                      child: Text(
                        'Gönderi',
                        style: context.text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.minTapTarget),
                  ],
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: MotionSpec.of(context, MotionSpec.short),
              switchInCurve: MotionSpec.emphasized,
              switchOutCurve: MotionSpec.exit,
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('post-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (post.isEmpty)
                      EmptyState(
                        icon: LucideIcons.newspaper,
                        title: 'Gönderi bulunamadı.',
                        message: 'Gönderi kaldırılmış olabilir.',
                        actionLabel: 'Akışa dön',
                        onAction: () => context.go('/feed'),
                      )
                    else ...[
                      _feedPost(post),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          gutter,
                          AppSpacing.sm,
                          gutter,
                          AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Text('Yorumlar', style: context.text.titleMedium),
                            const Spacer(),
                            Text(
                              'En yeni',
                              style: context.text.labelSmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (comments.isEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: gutter,
                            vertical: AppSpacing.md,
                          ),
                          child: Text(
                            'Henüz yorum yok.',
                            style: context.text.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        )
                      else
                        for (final c in comments)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              gutter,
                              0,
                              gutter,
                              AppSpacing.sm,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ProfileAvatar(
                                  name: _s(
                                    _asMap(c['author'])['name'],
                                    'Kullanıcı',
                                  ),
                                  imageUrl: _mediaUrl(
                                    _s(
                                      _asMap(c['author'])['avatar_media_id'],
                                    ),
                                  ),
                                  size: AppSizes.avatarSmall,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              _s(
                                                _asMap(c['author'])['name'],
                                                'Kullanıcı',
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context.text.labelMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(width: AppSpacing.xs),
                                          Text(
                                            _ago(c['created_at']),
                                            style: context.text.labelSmall
                                                ?.copyWith(
                                                  color: colors.textSecondary,
                                                ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _s(c['body']),
                                        style: context.text.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.divider)),
              ),
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpacing.sm,
                gutter,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chat,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => send(),
                      decoration: const InputDecoration(
                        hintText: 'Yorum yaz…',
                      ),
                    ),
                  ),
                  AnimatedIconButton(
                    icon: LucideIcons.send,
                    semanticLabel: 'Gönder',
                    onPressed: send,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return _withSkeleton(content, _loadingNow);
  }

  // ---- s19 messages -------------------------------------------------------

  Widget _messagesView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
    final convs = [for (final c in _ql('dm_list')) _asMap(c)];
    final loading = _loadingNow;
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
    final emptyText = _msgTab == 'Aramalar'
        ? 'Arama geçmişi henüz kaydedilmiyor.'
        : (_msgTab == 'Okunmamış'
              ? 'Okunmamış mesajın yok.'
              : 'Henüz sohbetin yok. Yeni mesaj ile başla.');

    final content = Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(gutter, AppSpacing.xxs, gutter - 8, 0),
              child: SizedBox(
                height: AppSizes.minTapTarget,
                child: Row(
                  children: [
                    Text(
                      'Mesajlar',
                      style: context.text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    AnimatedIconButton(
                      icon: LucideIcons.pencil,
                      semanticLabel: 'Yeni mesaj',
                      onPressed: _peoplePicker,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: MotionSpec.of(context, MotionSpec.short),
              switchInCurve: MotionSpec.emphasized,
              switchOutCurve: MotionSpec.exit,
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('messages-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.sm,
                  gutter,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sohbete kaldığın yerden devam et.',
                      style: context.text.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SearchField(
                      controller: _search,
                      hint: 'Kişi veya sohbet ara',
                      onChanged: (_) => _set(() {}),
                      onClear: () => _set(() {}),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _FilterChips(
                      labels: const ['Tümü', 'Okunmamış', 'Aramalar'],
                      selected: _msgTab,
                      onSelect: (l) => _set(() => _msgTab = l),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Text('Sohbetler', style: context.text.titleMedium),
                        const Spacer(),
                        TextButton(
                          onPressed: _peoplePicker,
                          child: const Text('Yeni mesaj'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    if (_msgTab == 'Aramalar' || list.isEmpty)
                      EmptyState(
                        icon: LucideIcons.messageCircle,
                        illustration:
                            'assets/ui/illustrations/websachat_empty_state.png',
                        title: emptyText,
                        actionLabel: _msgTab == 'Aramalar'
                            ? null
                            : 'Yeni mesaj',
                        onAction: _msgTab == 'Aramalar'
                            ? null
                            : _peoplePicker,
                      )
                    else
                      for (var i = 0; i < list.length; i++)
                        StaggeredReveal(
                          index: i,
                          offset: const Offset(0, 0.04),
                          child: _ConversationRow(
                            peer: _asMap(list[i]['peer']),
                            last: _s(list[i]['last'], 'Sohbeti başlat'),
                            unread: (list[i]['unread'] as num? ?? 0).toInt(),
                            time: _ago(list[i]['last_at']),
                            avatarUrl: _mediaUrl(
                              _s(_asMap(list[i]['peer'])['avatar_media_id']),
                            ),
                            onTap: () => _push(
                              '/chat?c=${list[i]['conversation_id']}',
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return _withSkeleton(content, loading);
  }

  // ---- s20 direct chat ----------------------------------------------------

  Widget _chatView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
    final cid = _params['c'];
    final t = cid == null
        ? const <String, dynamic>{}
        : _qm('dm_thread', {'conversation_id': cid});
    final peer = _asMap(t['peer']);
    final peerName = _s(peer['name'], 'Sohbet');
    final peerId = _s(peer['id']);
    final msgs = [for (final m in _asList(t['messages'])) _asMap(m)];
    _lastCount = msgs.length;

    Future<void> send() async {
      final text = _chat.text.trim();
      if (text.isEmpty || cid == null) return;
      _chat.clear();
      final res = await _act('dm_send', {
        'conversation_id': cid,
        'body': text,
      });
      if (res != null && peerId.isNotEmpty) {
        ref.read(realtimeClientProvider).send(peerId, {
          'kind': 'dm_notify',
          'conversation_id': cid,
        });
      }
    }

    void back() {
      ref.invalidate(appQueryProvider(AppQuery('dm_unread_count')));
      ref.invalidate(appQueryProvider(AppQuery('dm_list')));
      context.go('/messages');
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(bottom: BorderSide(color: colors.divider)),
              ),
              padding: EdgeInsets.fromLTRB(
                gutter - 12,
                AppSpacing.xxs,
                gutter - 12,
                AppSpacing.xxs,
              ),
              child: Row(
                children: [
                  AnimatedIconButton(
                    icon: LucideIcons.arrowLeft,
                    semanticLabel: 'Mesajlara dön',
                    onPressed: back,
                  ),
                  Pressable(
                    onTap: peerId.isEmpty
                        ? null
                        : () => _push('/profile?u=$peerId'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ProfileAvatar(
                          name: peerName,
                          imageUrl: _mediaUrl(_s(peer['avatar_media_id'])),
                          size: AppSizes.avatarMedium,
                          online: peer['online'] == true,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 150),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                peerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.titleMedium,
                              ),
                              Text(
                                peer['online'] == true
                                    ? 'Şu an aktif'
                                    : _handle(peer),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.labelSmall?.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  AnimatedIconButton(
                    icon: LucideIcons.phone,
                    semanticLabel: 'Sesli ara',
                    onPressed: peerId.isEmpty
                        ? null
                        : () => _startCall(peerId, CallMode.voice),
                  ),
                  AnimatedIconButton(
                    icon: LucideIcons.video,
                    semanticLabel: 'Görüntülü ara',
                    onPressed: peerId.isEmpty
                        ? null
                        : () => _startCall(peerId, CallMode.video),
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: MotionSpec.of(context, MotionSpec.short),
              switchInCurve: MotionSpec.emphasized,
              switchOutCurve: MotionSpec.exit,
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('chat-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.sm,
                  gutter,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (msgs.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xxl,
                        ),
                        child: Text(
                          'Henüz mesaj yok. Merhaba de.',
                          textAlign: TextAlign.center,
                          style: context.text.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      )
                    else
                      for (final m in msgs)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: MessageBubble(
                            isMine: m['mine'] == true,
                            timeLabel: _clock(m['created_at']),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap:
                                  m['kind'] == 'audio' &&
                                      _s(m['media_id']).isNotEmpty
                                  ? () => _playVoiceMessage(_s(m['media_id']))
                                  : null,
                              child: Text(
                                m['kind'] == 'audio'
                                    ? '🎤 Sesli mesaj (Dinlemek için dokun)'
                                    : _s(m['body']),
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.divider)),
              ),
              padding: EdgeInsets.fromLTRB(
                gutter - 8,
                AppSpacing.xs,
                gutter - 8,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Emoji',
                    icon: const Icon(
                      LucideIcons.smile,
                      size: AppSizes.iconMedium,
                    ),
                    onPressed: _openEmojiPicker,
                  ),
                  IconButton(
                    tooltip: _recordingVoice
                        ? 'Kaydı durdur ve gönder'
                        : 'Sesli mesaj',
                    icon: Icon(
                      _recordingVoice
                          ? LucideIcons.circleStop
                          : LucideIcons.mic,
                      size: AppSizes.iconMedium,
                      color: _recordingVoice ? colors.error : null,
                    ),
                    onPressed: cid == null
                        ? null
                        : () => _toggleVoiceRecord(cid, peerId),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _chat,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => send(),
                      decoration: const InputDecoration(
                        hintText: 'Mesaj yaz…',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Gönder',
                    icon: const Icon(
                      LucideIcons.send,
                      size: AppSizes.iconMedium,
                    ),
                    onPressed: send,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- s21 incoming call --------------------------------------------------

  Widget _incomingCallView(BuildContext context) {
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
    final name = _params['name'] ?? 'Aras Demir';
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter - 12,
                AppSpacing.xxs,
                gutter - 12,
                0,
              ),
              child: SizedBox(
                height: AppSizes.minTapTarget,
                child: Row(
                  children: [
                    AnimatedIconButton(
                      icon: LucideIcons.arrowLeft,
                      semanticLabel: 'Geri',
                      onPressed: _back,
                    ),
                    Expanded(
                      child: Text(
                        'Gelen arama',
                        style: context.text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.minTapTarget),
                  ],
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: MotionSpec.of(context, MotionSpec.short),
              switchInCurve: MotionSpec.emphasized,
              switchOutCurve: MotionSpec.exit,
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('incoming-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: gutter),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ProfileAvatar(
                        name: name,
                        size: 104,
                        ringColor: colors.accent,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      const _AuthEyebrow('WEBSACHAT ÜZERİNDEN'),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: context.text.displayMedium?.copyWith(
                          height: 1.08,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Gelen sesli arama',
                        style: context.text.bodyLarge?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'Kabul ettiğinde mikrofonun açılır.',
                        textAlign: TextAlign.center,
                        style: context.text.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpacing.xs,
                gutter,
                AppSpacing.md,
              ),
              child: PremiumButton(
                label: 'Yanıtla',
                icon: LucideIcons.phone,
                onPressed: () => context.pushReplacement('/call-voice'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- s22 voice call -----------------------------------------------------

  Widget _voiceCallView(BuildContext context) {
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
    final name = _params['name'] ?? 'Aras Demir';
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter - 12,
                AppSpacing.xxs,
                gutter - 12,
                0,
              ),
              child: SizedBox(
                height: AppSizes.minTapTarget,
                child: Row(
                  children: [
                    const SizedBox(width: AppSizes.minTapTarget),
                    Expanded(
                      child: Text(
                        'Sesli arama',
                        textAlign: TextAlign.center,
                        style: context.text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.minTapTarget),
                  ],
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: MotionSpec.of(context, MotionSpec.short),
              switchInCurve: MotionSpec.emphasized,
              switchOutCurve: MotionSpec.exit,
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('voice-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: gutter),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ProfileAvatar(
                        name: name,
                        size: 104,
                        ringColor: colors.accent,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: colors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            'BAĞLI · 02:18',
                            style: context.text.labelSmall?.copyWith(
                              color: colors.success,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: context.text.displayMedium?.copyWith(
                          height: 1.08,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Sesli arama',
                        style: context.text.bodyLarge?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadii.control),
                          border: Border.all(color: colors.divider),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.lock,
                              size: AppSizes.iconSmall,
                              color: colors.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                'Görüşme yalnızca bu aramadaki katılımcılara açık.',
                                style: context.text.bodySmall?.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpacing.xs,
                gutter,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SecondaryButton(
                    label: 'Görüntülüye geç',
                    icon: LucideIcons.video,
                    onPressed: () => context.pushReplacement('/call-video'),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  PremiumButton(
                    label: 'Aramayı bitir',
                    icon: LucideIcons.phoneOff,
                    onPressed: _back,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- s23 video call -----------------------------------------------------

  Widget _videoCallView(BuildContext context) {
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
    final name = _params['name'] ?? 'Aras Demir';
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter - 12,
                AppSpacing.xxs,
                gutter - 12,
                0,
              ),
              child: SizedBox(
                height: AppSizes.minTapTarget,
                child: Row(
                  children: [
                    const SizedBox(width: AppSizes.minTapTarget),
                    Expanded(
                      child: Text(
                        'Görüntülü arama',
                        textAlign: TextAlign.center,
                        style: context.text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.minTapTarget),
                  ],
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: MotionSpec.of(context, MotionSpec.short),
              switchInCurve: MotionSpec.emphasized,
              switchOutCurve: MotionSpec.exit,
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('video-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.sm,
                  gutter,
                  AppSpacing.sm,
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadii.media),
                          border: Border.all(color: colors.divider),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ProfileAvatar(
                                name: name,
                                size: AppSizes.avatarXLarge,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: colors.success,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    'BAĞLI · 03:42',
                                    style: context.text.labelSmall?.copyWith(
                                      color: colors.success,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                name,
                                style: context.text.headlineMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: AppSpacing.sm,
                      bottom: AppSpacing.sm,
                      child: Container(
                        width: 112,
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(AppRadii.control),
                          border: Border.all(color: colors.accent),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.video,
                              size: AppSizes.iconLarge,
                              color: colors.accent,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              'Sen',
                              style: context.text.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Kameran açık',
                              textAlign: TextAlign.center,
                              style: context.text.labelSmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpacing.xs,
                gutter,
                AppSpacing.md,
              ),
              child: PremiumButton(
                label: 'Aramayı bitir',
                icon: LucideIcons.phoneOff,
                onPressed: _back,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- shared editorial pieces for the feed and messages group ----------------

class _ConversationRow extends StatelessWidget {
  const _ConversationRow({
    required this.peer,
    required this.last,
    required this.unread,
    required this.time,
    required this.avatarUrl,
    required this.onTap,
  });

  final Map<String, dynamic> peer;
  final String last;
  final int unread;
  final String time;
  final String? avatarUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rawName = peer['name']?.toString().trim() ?? '';
    final name = rawName.isEmpty ? 'Kullanıcı' : rawName;
    final fresh = unread > 0;
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.divider)),
        ),
        child: Row(
          children: [
            ProfileAvatar(
              name: name,
              imageUrl: avatarUrl,
              size: AppSizes.avatarMedium,
              online: peer['online'] == true,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium?.copyWith(
                      fontWeight: fresh ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: fresh ? colors.textPrimary : colors.textSecondary,
                      fontWeight: fresh ? FontWeight.w600 : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            if (fresh)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Text(
                  '$unread yeni',
                  style: context.text.labelSmall?.copyWith(
                    color: colors.onAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            else
              Text(
                time,
                style: context.text.labelSmall?.copyWith(
                  color: colors.textDisabled,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
