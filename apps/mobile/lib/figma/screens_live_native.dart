part of 'pages.dart';

/// Editorial redesign of the live, shorts and gifts group (s11–s15).
///
/// The screens reuse the controllers, queries and actions of
/// [_DesignPageState]; only the layout changes. One thought per screen, a
/// display headline, thin dividers and rows instead of repeated cards, and a
/// clear primary action.
extension _LiveEditorial on _DesignPageState {
  bool get _isLiveEditorial =>
      const {'s11', 's12', 's13', 's14', 's15'}.contains(_asset);

  Widget _liveEditorial(BuildContext context) {
    switch (_asset) {
      case 's11':
        return _liveDiscoverView(context);
      case 's12':
        return _liveWatchView(context);
      case 's13':
        return _liveNewView(context);
      case 's14':
        return _shortsView(context);
      default:
        return _giftsView(context);
    }
  }

  // ---- s11 live discover -------------------------------------------------------

  Widget _liveDiscoverView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    const cats = ['Önerilen', 'Müzik', 'Sohbet', 'Oyun'];
    final list = [
      for (final r in _rooms('live'))
        if (_liveFilter == 'Önerilen' || r['category'] == _liveFilter) r,
    ];
    final feat = list.isEmpty ? null : list.first;
    final others = list.skip(1).toList();
    final loading = _loadingNow;
    final colors = context.colors;
    final gutter = context.pageGutter;

    final content = Scaffold(
      body: SafeArea(
        bottom: false,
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
                      'Canlı yayınlar',
                      style: context.text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    AnimatedIconButton(
                      icon: LucideIcons.plus,
                      semanticLabel: 'Yayın başlat',
                      onPressed: () => _push('/live-new'),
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
                  ? const SizedBox.shrink(key: ValueKey('live-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.md,
                  gutter,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const RevealOnMount(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _AuthEyebrow('02 / CANLI YAYIN'),
                          SizedBox(height: AppSpacing.xs),
                          _AuthHeadline('Canlı yayınlar'),
                          SizedBox(height: AppSpacing.sm),
                          _AuthLead('Şu anda yayında olanlara katıl.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _FilterChips(
                      labels: cats,
                      selected: _liveFilter,
                      onSelect: (l) => _set(() => _liveFilter = l),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (feat != null)
                      RevealOnMount(
                        delay: MotionSpec.short,
                        child: _FeatureRoom(
                          eyebrow: 'CANLI · ${feat['listeners'] ?? 0}',
                          title: _s(feat['title']),
                          meta:
                              '${_owner(feat).toUpperCase()}  ·  ${_s(feat['category']).toUpperCase()}',
                          avatarName: _owner(feat),
                          avatarUrl: _mediaUrl(
                            _s(_asMap(feat['owner'])['avatar_media_id']),
                          ),
                          onTap: () => _enterRoom(feat),
                        ),
                      )
                    else
                      EmptyState(
                        icon: LucideIcons.radio,
                        title: 'Şu anda canlı yayın yok.',
                        message: 'İlk yayını sen başlat.',
                        actionLabel: 'Yayın başlat',
                        onAction: () => _push('/live-new'),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        Text(
                          'Diğer yayınlar',
                          style: context.text.titleMedium,
                        ),
                        const Spacer(),
                        Text(
                          '${others.length} CANLI',
                          style: context.text.labelSmall?.copyWith(
                            color: colors.textSecondary,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    if (others.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          'Başka yayın yok.',
                          style: context.text.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < others.length; i++)
                        StaggeredReveal(
                          index: i,
                          offset: const Offset(0, 0.04),
                          child: _RoomRow(
                            title: _s(others[i]['title']),
                            meta: _first(_owner(others[i])),
                            avatarName: _owner(others[i]),
                            avatarUrl: _mediaUrl(
                              _s(
                                _asMap(others[i]['owner'])['avatar_media_id'],
                              ),
                            ),
                            trailing: '● ${others[i]['listeners'] ?? 0}',
                            live: true,
                            onTap: () => _enterRoom(others[i]),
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
                AppSpacing.sm,
              ),
              child: PrimaryButton(
                label: 'Yayın başlat',
                icon: LucideIcons.video,
                onPressed: () => _push('/live-new'),
              ),
            ),
            _TabStrip(
              onSelect: (label) => _tabs[label]?.call(),
            ),
          ],
        ),
      ),
    );
    return _withSkeleton(content, loading);
  }

  // ---- s12 live watch ------------------------------------------------------------

  Widget _liveWatchView(BuildContext context) {
    _loadingNow = false;
    final poll = _qm('room_poll', {'room_id': _roomId});
    final room = _asMap(poll['room']);
    final owner = _asMap(room['owner']);
    final messages = [for (final m in _asList(poll['messages'])) _asMap(m)];
    _lastCount = messages.length;
    _watchClosed(poll);
    final profile = owner['id'] == null
        ? const <String, dynamic>{}
        : _qm('profile_get', {'user_id': owner['id']});
    final followed = profile['followed'] == true;
    final call = ref.watch(callControllerProvider);
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
    final shownMessages = messages.reversed.take(5).toList().reversed.toList();
    final video = liveVideo();

    final screen = Scaffold(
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
              child: Row(
                children: [
                  AnimatedIconButton(
                    icon: LucideIcons.arrowLeft,
                    semanticLabel: 'Canlı yayından ayrıl',
                    onPressed: _leaveRoomUi,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CANLI YAYIN',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelSmall?.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          _s(room['title'], 'Canlı yayın'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  AnimatedIconButton(
                    icon: LucideIcons.share,
                    semanticLabel: 'Paylaş',
                    onPressed: () => _copy(_share),
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: MotionSpec.of(context, MotionSpec.short),
              switchInCurve: MotionSpec.emphasized,
              switchOutCurve: MotionSpec.exit,
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('watch-no-notice'))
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RevealOnMount(
                      child: Row(
                        children: [
                          ProfileAvatar(
                            name: _s(owner['name'], 'Yayıncı'),
                            imageUrl: _mediaUrl(
                              _s(owner['avatar_media_id']),
                            ),
                            size: AppSizes.avatarLarge,
                            online: true,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _s(owner['name'], 'Yayıncı'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_handle(owner)} · ${_s(room['title'])}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.bodySmall?.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          if (call.isHost)
                            const _MetaTag(label: 'Sen')
                          else
                            _FollowButton(
                              followed: followed,
                              onTap: () => _act('follow_toggle', {
                                'user_id': owner['id'],
                              }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: colors.live,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'CANLI · ${room['listeners'] ?? 0}',
                          style: context.text.labelSmall?.copyWith(
                            color: colors.live,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _s(room['title']),
                      style: context.text.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${_s(room['category']).toUpperCase()}  /  ${_owner(room).toUpperCase()}',
                      style: context.text.labelSmall?.copyWith(
                        color: colors.textSecondary,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.media),
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: video ??
                            ColoredBox(
                              color: colors.surfaceElevated,
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      LucideIcons.video,
                                      size: AppSizes.iconLarge,
                                      color: colors.textSecondary,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      'Yayıncı bekleniyor…',
                                      style: context.text.bodySmall?.copyWith(
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${room['listeners'] ?? 0} İZLİYOR',
                      style: context.text.labelSmall?.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Divider(color: colors.divider),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Canlı sohbet', style: context.text.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    if (shownMessages.isEmpty)
                      Text(
                        'Henüz mesaj yok.',
                        style: context.text.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      )
                    else
                      for (final m in shownMessages)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (m['system'] != true) ...[
                                ProfileAvatar(
                                  name: _s(_asMap(m['user'])['name']),
                                  imageUrl: _mediaUrl(
                                    _s(
                                      _asMap(m['user'])['avatar_media_id'],
                                    ),
                                  ),
                                  size: AppSizes.avatarSmall,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m['system'] == true
                                          ? 'Yayın'
                                          : _first(
                                              _s(_asMap(m['user'])['name']),
                                            ),
                                      style: context.text.labelSmall?.copyWith(
                                        color: colors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      _s(m['body']),
                                      style: context.text.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ],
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
                      onSubmitted: (_) => _sendRoomMessage(),
                      decoration: const InputDecoration(
                        hintText: 'Yayına mesaj yaz…',
                      ),
                    ),
                  ),
                  AnimatedIconButton(
                    icon: LucideIcons.gift,
                    semanticLabel: 'Hediye gönder',
                    onPressed: () => _openGift(room),
                  ),
                  AnimatedIconButton(
                    icon: LucideIcons.arrowUp,
                    semanticLabel: 'Gönder',
                    onPressed: _sendRoomMessage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leaveRoomUi();
      },
      child: screen,
    );
  }

  // ---- s13 live setup --------------------------------------------------------------

  Widget _liveNewView(BuildContext context) {
    final notice = _error ?? _notice;
    final colors = context.colors;
    const cats = ['Müzik', 'Sohbet', 'Oyun'];
    final current = cats.contains(_category) ? _category : 'Müzik';
    void cycleCategory() => _set(() {
      _category = cats[(cats.indexOf(current) + 1) % cats.length];
    });
    return _AuthPage(
      top: _AuthBack(onPressed: _back),
      notice: notice,
      body: [
        const RevealOnMount(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AuthEyebrow('CANLI YAYIN KURULUMU'),
              SizedBox(height: AppSpacing.xs),
              _AuthHeadline('Yayın başlat'),
              SizedBox(height: AppSpacing.sm),
              _AuthLead(
                'Kameranı ve sesini yayına çıkmadan kontrol et.',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.media),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/studio_night.webp',
                  fit: BoxFit.cover,
                  cacheWidth: 720,
                  semanticLabel: 'Kamera önizleme görseli',
                ),
                Positioned(
                  left: AppSpacing.sm,
                  top: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(AppRadii.chip),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: colors.live,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          'KAMERA ÖNİZLEME',
                          style: context.text.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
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
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _RoomControl(
                icon: _micPref ? LucideIcons.mic : LucideIcons.micOff,
                label: _micPref ? 'Mikrofon açık' : 'Mikrofon kapalı',
                active: _micPref,
                onTap: () => _set(() => _micPref = !_micPref),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _RoomControl(
                icon: _camPref ? LucideIcons.camera : LucideIcons.cameraOff,
                label: _camPref ? 'Kamera açık' : 'Kamera kapalı',
                active: _camPref,
                onTap: () => _set(() => _camPref = !_camPref),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _RoomControl(
                icon: LucideIcons.refreshCw,
                label: 'Çevir',
                onTap: () =>
                    _showNotice('Kamerayı yayın başlayınca çevirebilirsin.'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const _AuthEyebrow('YAYIN AYRINTILARI'),
        const SizedBox(height: AppSpacing.sm),
        CustomTextField(
          controller: _title,
          label: 'Yayın başlığı',
          hint: 'Stüdyo Gece',
          icon: LucideIcons.video,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.md),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Kategori',
          subtitle: 'Yayın kategorisi',
          value: current,
          onTap: cycleCategory,
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Yayın görünürlüğü',
          subtitle: 'Herkese açık',
          value: _public ? 'AÇIK' : 'KAPALI',
          onTap: () => _set(() => _public = !_public),
        ),
        Divider(color: colors.divider),
      ],
      footer: PrimaryButton(
        label: 'Yayını başlat',
        icon: LucideIcons.video,
        loading: _busy,
        onPressed: () => _createRoom('live'),
      ),
    );
  }

  // ---- s14 shorts ---------------------------------------------------------------------

  Widget _shortsView(BuildContext context) {
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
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
              child: Row(
                children: [
                  AnimatedIconButton(
                    icon: LucideIcons.arrowLeft,
                    semanticLabel: 'Geri',
                    onPressed: _back,
                  ),
                  Expanded(
                    child: Text(
                      'Kısa videolar',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium,
                    ),
                  ),
                  AnimatedIconButton(
                    icon: LucideIcons.share,
                    semanticLabel: 'Paylaş',
                    onPressed: () => _copy(_share),
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: MotionSpec.of(context, MotionSpec.short),
              switchInCurve: MotionSpec.emphasized,
              switchOutCurve: MotionSpec.exit,
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('shorts-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.sm,
                  gutter,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RevealOnMount(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.media),
                        child: AspectRatio(
                          aspectRatio: 9 / 13,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                'assets/images/night_frequency.webp',
                                fit: BoxFit.cover,
                                cacheWidth: 720,
                                semanticLabel: 'İstanbul kısa video görseli',
                              ),
                              Positioned(
                                left: AppSpacing.sm,
                                top: AppSpacing.sm,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: .55),
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.chip,
                                    ),
                                  ),
                                  child: Text(
                                    'KISA VİDEO',
                                    style: context.text.labelSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Text(
                          '@duru',
                          style: context.text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Pressable(
                          onTap: () =>
                              _showNotice('Kısa videolar henüz paylaşılamıyor.'),
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: AppSizes.minTapTarget,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors.accentSoft,
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                            ),
                            child: Text(
                              'Takip et',
                              style: context.text.labelMedium?.copyWith(
                                color: colors.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const _AuthHeadline('Şehir uyumuyor.'),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'İstanbul’un ışıkları ✦  #gece',
                      style: context.text.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.music,
                          size: AppSizes.iconSmall,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Expanded(
                          child: Text(
                            'Duru · Orijinal ses',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Divider(color: colors.divider),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.heart,
                          size: AppSizes.iconMedium,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          '2,4 B',
                          style: context.text.labelMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Icon(
                          LucideIcons.messageCircle,
                          size: AppSizes.iconMedium,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          '86',
                          style: context.text.labelMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        Semantics(
                          button: true,
                          label: 'Paylaş',
                          child: Pressable(
                            onTap: () => _copy(_share),
                            child: SizedBox(
                              height: AppSizes.minTapTarget,
                              child: Row(
                                children: [
                                  Icon(
                                    LucideIcons.share,
                                    size: AppSizes.iconMedium,
                                    color: colors.textPrimary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    'Paylaş',
                                    style: context.text.labelMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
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
                AppSpacing.sm,
              ),
              child: const Center(child: Wordmark(fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }

  // ---- s15 gifts --------------------------------------------------------------------------

  static const _giftItems = [
    ('gul', 'Gül', 10),
    ('parilti', 'Parıltı', 25),
    ('kalp', 'Kalp', 50),
    ('simsek', 'Şimşek', 80),
    ('ay', 'Ay ışığı', 120),
    ('roket', 'Roket', 250),
    ('gezegen', 'Gezegen', 400),
    ('tac', 'Taç', 600),
    ('yildiz', 'Süper yıldız', 900),
  ];

  Widget _giftsView(BuildContext context) {
    final notice = _error ?? _notice;
    final to = _params['to'];
    final name = _params['name'] ?? 'Alıcı';
    final coins = (_qm('wallet')['coins'] as num?) ?? 0;
    final sel = _giftItems.firstWhere(
      (g) => g.$1 == _gift,
      orElse: () => _giftItems.first,
    );
    final shown = switch (_giftFilter) {
      'Klasik' => _giftItems.take(6).toList(),
      'Özel' => _giftItems.skip(6).toList(),
      _ => _giftItems,
    };
    final colors = context.colors;
    return _AuthPage(
      top: _AuthBack(onPressed: _back),
      notice: notice,
      body: [
        RevealOnMount(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _AuthEyebrow('HEDİYE / DESTEK'),
              const SizedBox(height: AppSpacing.xs),
              const _AuthHeadline('Hediye gönder'),
              const SizedBox(height: AppSpacing.sm),
              _AuthLead('$name için bir hediye seç, renk kat.'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            ProfileAvatar(name: name, size: AppSizes.avatarMedium),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hediye alıcısı',
                    style: context.text.labelSmall?.copyWith(
                      color: colors.textSecondary,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            _MetaTag(label: '${_coins(coins)} jeton'),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _FilterChips(
          labels: const ['Popüler', 'Klasik', 'Özel'],
          selected: _giftFilter,
          onSelect: (l) => _set(() => _giftFilter = l),
        ),
        const SizedBox(height: AppSpacing.md),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: shown.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: AppSpacing.xs,
            crossAxisSpacing: AppSpacing.xs,
            mainAxisExtent: 112,
          ),
          itemBuilder: (context, index) {
            final item = shown[index];
            return GiftItem(
              asset: 'assets/gifts/${item.$1}.webp',
              name: item.$2,
              cost: item.$3,
              selected: _gift == item.$1,
              onTap: () => _set(() {
                _gift = item.$1;
                MotionFeedback.select();
              }),
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Divider(color: colors.divider),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: Text(
                '${sel.$2} × $_qty',
                style: context.text.titleMedium,
              ),
            ),
            Semantics(
              button: true,
              label: 'Adet seç',
              child: Pressable(
                onTap: () => _set(() {
                  const q = [1, 2, 5, 10];
                  _qty = q[(q.indexOf(_qty) + 1) % q.length];
                  MotionFeedback.select();
                }),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.minTapTarget,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.plus,
                        size: AppSizes.iconSmall,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(
                        'Adet: $_qty',
                        style: context.text.labelMedium?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${_coins(sel.$3 * _qty)} JETON',
          style: context.text.labelMedium?.copyWith(
            color: colors.accent,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
      ],
      footer: PrimaryButton(
        label: 'Hediye gönder',
        icon: LucideIcons.gift,
        onPressed: () async {
          if (to == null) {
            _showNotice('Hediye için bir alıcı seç.');
            return;
          }
          final r = await _act('gift_send', {
            'to_user': to,
            'room_id': _params['room'],
            'gift': _gift,
            'qty': _qty,
          });
          if (r != null) _back();
        },
      ),
    );
  }
}

// ---- shared editorial pieces for the live group ---------------------------------

class _FollowButton extends StatelessWidget {
  const _FollowButton({required this.followed, required this.onTap});

  final bool followed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: followed,
      label: followed ? 'Takipte' : 'Takip et',
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: MotionSpec.of(context, MotionSpec.short),
          curve: MotionSpec.emphasized,
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: followed ? Colors.transparent : colors.accentSoft,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(
              color: followed ? colors.border : colors.accent,
            ),
          ),
          child: Text(
            followed ? 'Takipte' : 'Takip et',
            style: context.text.labelMedium?.copyWith(
              color: followed ? colors.textSecondary : colors.accent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _TabStrip extends StatelessWidget {
  const _TabStrip({required this.onSelect});

  final void Function(String label) onSelect;

  static const _items = [
    ('Keşfet', LucideIcons.compass),
    ('Odalar', LucideIcons.headphones),
    ('Akış', LucideIcons.newspaper),
    ('Mesajlar', LucideIcons.messageCircle),
    ('Profil', LucideIcons.circleUser),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final item in _items)
              Expanded(
                child: Semantics(
                  button: true,
                  label: item.$1,
                  child: Pressable(
                    onTap: () => onSelect(item.$1),
                    child: SizedBox(
                      height: 56,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            item.$2,
                            size: AppSizes.iconMedium,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.labelSmall?.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
