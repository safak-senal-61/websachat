part of 'pages.dart';

/// Editorial redesign of the notifications, profile, wallet, settings and
/// safety group (s24–s30). The screens reuse the queries, controllers and
/// actions of [_DesignPageState]; only the layout changes.
extension _AccountEditorial on _DesignPageState {
  bool get _isAccountEditorial =>
      const {'s24', 's25', 's26', 's27', 's28', 's29', 's30'}.contains(_asset);

  Widget _accountEditorial(BuildContext context) {
    switch (_asset) {
      case 's24':
        return _notificationsView(context);
      case 's25':
        return _profileView(context);
      case 's26':
        return _profileEditView(context);
      case 's27':
        return _friendsView(context);
      case 's28':
        return _walletView(context);
      case 's29':
        return _settingsView(context);
      default:
        return _safetyView(context);
    }
  }

  // ---- s24 notifications --------------------------------------------------

  Widget _notificationsView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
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
    final loading = _loadingNow;

    void markAll() => _act('notifications_read', const {});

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

    (IconData, Color, String) style(String kind) => switch (kind) {
      'like' => (LucideIcons.heart, colors.live, 'BEĞENİ'),
      'comment' => (LucideIcons.messageCircle, colors.info, 'YORUM'),
      'follow' => (LucideIcons.userPlus, colors.accent, 'TAKİP'),
      'friend' => (LucideIcons.users, colors.accent, 'ARKADAŞLIK'),
      'gift' => (LucideIcons.gift, colors.warning, 'HEDİYE'),
      'room' => (LucideIcons.headphones, colors.success, 'ODA'),
      _ => (LucideIcons.bell, colors.accent, 'BİLDİRİM'),
    };

    final content = SocialScaffold(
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
                        'Bildirimler',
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
                  ? const SizedBox.shrink(key: ValueKey('notif-no-notice'))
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
                    _FilterChips(
                      labels: const ['Tümü', 'Etkileşimler', 'Odalar'],
                      selected: _notifTab,
                      onSelect: (l) => _set(() => _notifTab = l),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          Text(
                            'Son bildirimler',
                            style: context.text.titleMedium,
                          ),
                          TextButton(
                            onPressed: markAll,
                            child: const Text('Tümünü okundu işaretle'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    if (items.isEmpty)
                      EmptyState(
                        icon: LucideIcons.bell,
                        title: 'Henüz bildirimin yok.',
                      )
                    else
                      for (var i = 0; i < items.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: StaggeredReveal(
                            index: i,
                            offset: const Offset(0, 0.04),
                            child: Builder(
                              builder: (context) {
                                final item = items[i];
                                final s = style(_s(item['kind']));
                                return NotificationItem(
                                  icon: s.$1,
                                  tint: s.$2,
                                  label: s.$3,
                                  body: _s(item['body']),
                                  timeLabel: _ago(item['created_at']),
                                  read: item['read'] == true,
                                  onTap: () => open(item),
                                );
                              },
                            ),
                          ),
                        ),
                    const SizedBox(height: AppSpacing.xl),
                    const Center(child: Wordmark(fontSize: 14)),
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

  // ---- s25 profile --------------------------------------------------------

  Widget _profileView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    final gutter = context.pageGutter;
    final uid = _params['u'];
    final self = uid == null;
    final prof = self ? _qm('me') : _qm('profile_get', {'user_id': uid});
    final body = _profileBody(self: self, uid: uid, prof: prof);
    return SocialScaffold(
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
                    if (!self)
                      AnimatedIconButton(
                        icon: LucideIcons.arrowLeft,
                        semanticLabel: 'Geri',
                        onPressed: _back,
                      ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: self ? 12 : 0),
                        child: Text(
                          'Profil',
                          style: context.text.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (self) ...[
                      AnimatedIconButton(
                        icon: LucideIcons.bell,
                        semanticLabel: 'Bildirimler',
                        onPressed: () => _push('/notifications'),
                      ),
                      AnimatedIconButton(
                        icon: LucideIcons.settings,
                        semanticLabel: 'Ayarlar',
                        onPressed: () => _push('/settings'),
                      ),
                    ] else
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
                  ? const SizedBox.shrink(key: ValueKey('profile-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(child: SingleChildScrollView(child: body)),
          ],
        ),
      ),
    );
  }

  // ---- s26 profile edit ---------------------------------------------------

  Widget _profileEditView(BuildContext context) {
    final notice = _error ?? _notice;
    final colors = context.colors;
    final me = _qm('me');
    if (!_prefilled && me.isNotEmpty) {
      _prefilled = true;
      _name.text = _s(me['name']);
      _username.text = '@${_s(me['handle'])}';
      _bio.text = _s(me['bio']);
      _interestsText.text = _asList(me['interests']).join(', ');
    }
    final myName = _s(me['name'], 'Sen');
    final myAvatar = _mediaUrl(_s(me['avatar_media_id']));

    Future<void> save() async {
      final done = await _act('profile_update', {
        'name': _name.text.trim(),
        'handle': _username.text.trim().replaceFirst('@', ''),
        'bio': _bio.text.trim(),
        'interests': [
          for (final t in _interestsText.text.split(','))
            if (t.trim().isNotEmpty) t.trim(),
        ],
      });
      if (done != null) _back();
    }

    return _AuthPage(
      top: _AuthBack(onPressed: _back),
      notice: notice,
      body: [
        const RevealOnMount(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AuthEyebrow('PROFİL'),
              SizedBox(height: AppSpacing.xs),
              _AuthHeadline('Profili düzenle'),
              SizedBox(height: AppSpacing.sm),
              _AuthLead('Seni diğer üyelerin göreceği şekilde düzenle.'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            ProfileAvatar(
              name: myName,
              imageUrl: myAvatar,
              size: AppSizes.avatarLarge,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Profil fotoğrafı', style: context.text.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'JPG veya PNG',
                    style: context.text.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            _PillAction(
              label: 'Değiştir',
              onTap: _busy ? null : _pickProfilePhoto,
            ),
          ],
        ),
        Divider(color: colors.divider, height: AppSpacing.xl),
        CustomTextField(
          controller: _name,
          label: 'Görünen ad',
          hint: 'Duru Yılmaz',
          icon: LucideIcons.user,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.md),
        CustomTextField(
          controller: _username,
          label: 'Kullanıcı adı',
          hint: '@duru',
          icon: LucideIcons.atSign,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.md),
        CustomTextField(
          controller: _bio,
          label: 'Hakkımda',
          hint: 'Gece Frekansı’nın ev sahibi. İyi müzik, uzun sohbetler. 🌙',
          icon: LucideIcons.pencil,
          maxLines: 4,
        ),
        const SizedBox(height: AppSpacing.md),
        CustomTextField(
          controller: _interestsText,
          label: 'İlgi alanları',
          hint: 'Müzik, Gece sohbeti, Şehir',
          icon: LucideIcons.sparkles,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => save(),
        ),
      ],
      footer: PremiumButton(
        label: 'Değişiklikleri kaydet',
        loading: _busy,
        onPressed: save,
      ),
    );
  }

  // ---- s27 friends --------------------------------------------------------

  Widget _friendsView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
    final f = _qm('friends');
    final loading = _loadingNow;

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
    final requestCount = _asList(f['requests']).length;
    final requestLabel = requestCount > 0
        ? 'İstekler $requestCount'
        : 'İstekler';
    final shown = switch (_friendTab) {
      'İstekler' => reqs,
      'Önerilen' => sugg,
      _ => friends,
    };
    final emptyText = switch (_friendTab) {
      'İstekler' => 'Bekleyen isteğin yok.',
      'Önerilen' => 'Şu an öneri yok.',
      _ => 'Henüz arkadaşın yok. Önerilenlerden ekle.',
    };
    final heading = switch (_friendTab) {
      'İstekler' => 'Bekleyen istek',
      'Önerilen' => 'Önerilen kişiler',
      _ => 'Çevrimiçi',
    };

    final content = SocialScaffold(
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
                        'Arkadaşlar',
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
                  ? const SizedBox.shrink(key: ValueKey('friends-no-notice'))
                  : InlineNotice(key: ValueKey(notice), message: notice),
            ),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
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
                          _AuthEyebrow('SOSYAL'),
                          SizedBox(height: AppSpacing.xs),
                          _AuthHeadline('Arkadaşlar'),
                          SizedBox(height: AppSpacing.sm),
                          _AuthLead('Birlikte sohbet edeceğin kişileri bul.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SearchField(
                      controller: _search,
                      hint: 'Ad veya kullanıcı adı ara',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _FilterChips(
                      labels: ['Arkadaşlar', requestLabel, 'Önerilen'],
                      selected: _friendTab == 'İstekler'
                          ? requestLabel
                          : _friendTab,
                      onSelect: (l) => _set(
                        () => _friendTab = l.startsWith('İstekler')
                            ? 'İstekler'
                            : l,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Text(heading, style: context.text.titleMedium),
                        const Spacer(),
                        Text(
                          '${shown.length} kişi',
                          style: context.text.labelSmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    if (shown.isEmpty)
                      EmptyState(icon: LucideIcons.users, title: emptyText)
                    else
                      for (var i = 0; i < shown.length; i++)
                        StaggeredReveal(
                          index: i,
                          offset: const Offset(0, 0.04),
                          child: _FriendRow(
                            person: shown[i],
                            onRemove: _friendTab == 'Önerilen'
                                ? null
                                : () async {
                                    final user = shown[i];
                                    final reject = _friendTab == 'İstekler';
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (dialog) => AlertDialog(
                                        title: Text(
                                          reject
                                              ? 'İsteği reddet'
                                              : 'Arkadaşlıktan çıkar',
                                        ),
                                        content: Text(_s(user['name'])),
                                        actions: [
                                          PremiumButton(
                                            label: 'Vazgeç',
                                            tone: PremiumTone.outline,
                                            onPressed: () =>
                                                Navigator.pop(dialog, false),
                                          ),
                                          PremiumButton(
                                            label: 'Onayla',
                                            onPressed: () =>
                                                Navigator.pop(dialog, true),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (ok == true && mounted) {
                                      await _act(
                                        reject
                                            ? 'friend_respond'
                                            : 'friend_remove',
                                        {
                                          'user_id': user['id'],
                                          if (reject) 'accept': false,
                                        },
                                      );
                                    }
                                  },
                            avatarUrl: _mediaUrl(
                              _s(shown[i]['avatar_media_id']),
                            ),
                            actionLabel: _friendTab == 'Arkadaşlar'
                                ? 'Mesaj'
                                : (_friendTab == 'Önerilen'
                                      ? 'Ekle'
                                      : 'Kabul et'),
                            onAction: () {
                              final id = shown[i]['id'];
                              if (_friendTab == 'Arkadaşlar') {
                                _openDm(_s(id));
                              } else if (_friendTab == 'Önerilen') {
                                _act('friend_request', {'user_id': id});
                              } else {
                                _act('friend_respond', {
                                  'user_id': id,
                                  'accept': true,
                                });
                              }
                            },
                            onTap: () => _push('/profile?u=${shown[i]['id']}'),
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
              child: SecondaryButton(
                label: 'Davet bağlantısını paylaş',
                icon: LucideIcons.share,
                onPressed: () => _copy(_share),
              ),
            ),
          ],
        ),
      ),
    );
    return _withSkeleton(content, loading);
  }

  // ---- s28 wallet ---------------------------------------------------------

  Widget _walletView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
    final w = _qm('wallet');
    final coins = w['coins'] as num? ?? 0;
    final canClaim = w['can_claim'] == true;
    final items = [for (final i in _asList(w['items'])) _asMap(i)];
    final loading = _loadingNow;

    Future<void> claim() async {
      final r = await _act('coin_daily', const {});
      if (r == null) return;
    }

    void claimOrNotice() {
      if (canClaim) {
        claim();
      } else {
        _showNotice('Bugünkü jetonunu aldın.');
      }
    }

    final content = SocialScaffold(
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
                        'Cüzdan',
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
                  ? const SizedBox.shrink(key: ValueKey('wallet-no-notice'))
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
                          _AuthEyebrow('JETON VE HEDİYELER'),
                          SizedBox(height: AppSpacing.xs),
                          _AuthHeadline('Cüzdanın'),
                          SizedBox(height: AppSpacing.sm),
                          _AuthLead(
                            'Jetonlarını canlı yayınlarda ve odalarda hediye göndermek için kullan.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    RevealOnMount(
                      delay: MotionSpec.short,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: SocialDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadii.media),
                          border: Border.all(color: colors.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'KULLANILABİLİR BAKİYE',
                              style: context.text.labelSmall?.copyWith(
                                color: colors.accent,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${_coins(coins)} jeton',
                              style: context.text.displayMedium?.copyWith(
                                height: 1.05,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text('Ücretsiz jeton', style: context.text.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Divider(color: colors.divider),
                    Pressable(
                      onTap: claimOrNotice,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 64),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.coins,
                                size: AppSizes.iconLarge,
                                color: colors.accent,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Günlük ücretsiz jeton',
                                      style: context.text.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      canClaim
                                          ? 'Her gün bir kez alabilirsin.'
                                          : 'Yarın tekrar alabilirsin.',
                                      style: context.text.bodySmall?.copyWith(
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                canClaim ? '+50 jeton' : 'Yarın tekrar',
                                style: context.text.labelMedium?.copyWith(
                                  color: canClaim
                                      ? colors.accent
                                      : colors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Divider(color: colors.divider),
                    const SizedBox(height: AppSpacing.xl),
                    Text('Son işlemler', style: context.text.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        child: Text(
                          'Henüz işlem yok.',
                          style: context.text.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      )
                    else
                      for (final i in items)
                        Container(
                          constraints: const BoxConstraints(minHeight: 56),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          decoration: SocialDecoration(
                            border: Border(
                              bottom: BorderSide(color: colors.divider),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _s(i['reason']),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.text.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_ago(i['created_at'])} · '
                                      '${(i['delta'] as num? ?? 0) >= 0 ? '+' : '−'}'
                                      '${_coins((i['delta'] as num? ?? 0).abs())} jeton',
                                      style: context.text.bodySmall?.copyWith(
                                        color: colors.textSecondary,
                                      ),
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
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpacing.xs,
                gutter,
                AppSpacing.md,
              ),
              child: PremiumButton(
                label: 'Günlük jetonu al',
                icon: LucideIcons.coins,
                onPressed: claimOrNotice,
              ),
            ),
          ],
        ),
      ),
    );
    return _withSkeleton(content, loading);
  }

  // ---- s29 settings -------------------------------------------------------

  Widget _settingsView(BuildContext context) {
    final notice = _error ?? _notice;
    final colors = context.colors;
    final themeMode = ref.watch(themeModeProvider);
    final themeLabel = switch (themeMode) {
      ThemeMode.light => 'Açık tema',
      ThemeMode.dark => 'Koyu tema',
      _ => 'Sistem teması',
    };
    return _AuthPage(
      top: SizedBox(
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
                'Ayarlar',
                style: context.text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSizes.minTapTarget),
          ],
        ),
      ),
      notice: notice,
      body: [
        RevealOnMount(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _AuthEyebrow('UYGULAMA TERCİHLERİ'),
              const SizedBox(height: AppSpacing.xs),
              const _AuthHeadline('Ayarlarını yönet.'),
              const SizedBox(height: AppSpacing.sm),
              const _AuthLead(
                'Hesabını, görünürlüğünü ve bildirimlerini buradan düzenle.',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const _AuthEyebrow('HESAP'),
        const SizedBox(height: AppSpacing.xs),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Profil bilgileri',
          subtitle: 'Ad, kullanıcı adı ve biyografi',
          onTap: () => _push('/profile-edit'),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Gizlilik ve güvenlik',
          subtitle: 'Görünürlük, engellenenler, şikâyetler',
          onTap: () => _push('/safety'),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Bildirimler',
          subtitle: 'Oda davetleri, mesajlar ve yayınlar',
          onTap: () => _push('/notifications'),
        ),
        Divider(color: colors.divider),
        const SizedBox(height: AppSpacing.xl),
        const _AuthEyebrow('UYGULAMA'),
        const SizedBox(height: AppSpacing.xs),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Görünüm',
          subtitle: themeLabel,
          onTap: () => showAppearanceSheet(context),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Dil',
          subtitle: 'Türkçe',
          onTap: () => _showNotice('Şu anda yalnızca Türkçe var.'),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Yardım merkezi',
          subtitle: 'Destek al veya sorun bildir',
          onTap: () => _push('/safety'),
        ),
        Divider(color: colors.divider),
        const SizedBox(height: AppSpacing.lg),
        _EditorialRow(
          title: 'Çıkış yap',
          destructive: true,
          onTap: () => _signOut(),
        ),
        Divider(color: colors.divider),
      ],
      footer: const Center(child: Wordmark(fontSize: 14)),
    );
  }

  // ---- s30 safety and report ----------------------------------------------

  static const _reportKinds = ['Kullanıcı', 'Oda veya canlı yayın', 'Gönderi'];
  static const _reportKindValues = {
    'Kullanıcı': 'user',
    'Oda veya canlı yayın': 'room',
    'Gönderi': 'post',
  };
  static const _reportReasons = [
    'Taciz veya rahatsız etme',
    'Spam veya sahte hesap',
    'Nefret söylemi',
    'Uygunsuz içerik',
    'Diğer',
  ];

  Widget _safetyView(BuildContext context) {
    final notice = _error ?? _notice;
    final colors = context.colors;
    return _AuthPage(
      top: SizedBox(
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
                'Güvenlik merkezi',
                style: context.text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSizes.minTapTarget),
          ],
        ),
      ),
      notice: notice,
      body: [
        RevealOnMount(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _AuthEyebrow('TOPLULUK GÜVENLİĞİ'),
              const SizedBox(height: AppSpacing.xs),
              const _AuthHeadline('Güvende kal.'),
              const SizedBox(height: AppSpacing.sm),
              const _AuthLead(
                'Bir hesabı, odayı veya gönderiyi bildirebilirsin. Bildirimin gizli kalır.',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const _AuthEyebrow('ŞİKÂYET FORMU'),
        const SizedBox(height: AppSpacing.xs),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Bildirim türü',
          value: _reportKind,
          onTap: () => _set(() {
            _reportKind =
                _reportKinds[(_reportKinds.indexOf(_reportKind) + 1) %
                    _reportKinds.length];
            MotionFeedback.select();
          }),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Şikâyet nedeni',
          value: _reportReason,
          onTap: () => _set(() {
            _reportReason =
                _reportReasons[(_reportReasons.indexOf(_reportReason) + 1) %
                    _reportReasons.length];
            MotionFeedback.select();
          }),
        ),
        Divider(color: colors.divider),
        const SizedBox(height: AppSpacing.md),
        CustomTextField(
          controller: _details,
          label: 'Ayrıntılar',
          hint: 'Ne olduğunu kısaca anlat…',
          icon: LucideIcons.pencil,
          maxLines: 4,
        ),
        const SizedBox(height: AppSpacing.xl),
        const _AuthEyebrow('GÜVENLİK SEÇENEKLERİ'),
        const SizedBox(height: AppSpacing.xs),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Engellenen hesaplar',
          subtitle: 'Engellediğin kişileri yönet.',
          onTap: _blocksSheet,
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Topluluk kuralları',
          subtitle: 'Websachat’te nelere izin verildiğini öğren.',
          onTap: _rulesDialog,
        ),
        Divider(color: colors.divider),
      ],
      footer: PremiumButton(
        label: 'Şikâyeti gönder',
        icon: LucideIcons.flag,
        onPressed: () async {
          final done = await _act('report_create', {
            'reason': _reportReason,
            'details': _details.text.trim(),
            'kind': _reportKindValues[_reportKind] ?? 'user',
            'user_id': _params['u'],
          });
          if (done != null) _back();
        },
      ),
    );
  }
}

// ---- shared editorial pieces for the account group --------------------------

class _PillAction extends StatelessWidget {
  const _PillAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          alignment: Alignment.center,
          decoration: SocialDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          child: Text(
            label,
            style: context.text.labelMedium?.copyWith(
              color: colors.accent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow({
    required this.person,
    this.onRemove,
    required this.avatarUrl,
    required this.actionLabel,
    required this.onAction,
    required this.onTap,
  });

  final Map<String, dynamic> person;
  final String? avatarUrl;
  final String actionLabel;
  final VoidCallback? onRemove;
  final VoidCallback onAction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rawName = person['name']?.toString().trim() ?? '';
    final name = rawName.isEmpty ? 'Kullanıcı' : rawName;
    final online = person['online'] == true;
    return Semantics(
      button: true,
      label: name,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: SocialDecoration(
            border: Border(bottom: BorderSide(color: colors.divider)),
          ),
          child: Row(
            children: [
              ProfileAvatar(
                name: name,
                imageUrl: avatarUrl,
                size: AppSizes.avatarMedium,
                online: online,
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
                      style: context.text.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${online ? 'Çevrimiçi' : 'Çevrimdışı'}  ·  @${person['handle'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(
                        color: online ? colors.success : colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              if (onRemove != null)
                AnimatedIconButton(
                  icon: LucideIcons.userMinus,
                  semanticLabel: actionLabel == 'Mesaj'
                      ? 'Arkadaşlıktan çıkar'
                      : 'Reddet',
                  onPressed: onRemove!,
                ),
              Pressable(
                onTap: onAction,
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.minTapTarget,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  alignment: Alignment.center,
                  decoration: SocialDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    actionLabel,
                    style: context.text.labelMedium?.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
