part of 'pages.dart';

/// Editorial redesign of the discover and rooms group (s05–s10).
///
/// The screens reuse the controllers, queries and actions of
/// [_DesignPageState]; only the layout changes. One thought per screen, a
/// display headline, thin dividers and rows instead of repeated cards, and a
/// clear primary action.
extension _DiscoverEditorial on _DesignPageState {
  bool get _isDiscoverEditorial =>
      const {'s05', 's06', 's07', 's08', 's09', 's10'}.contains(_asset);

  Widget _discoverEditorial(BuildContext context) {
    switch (_asset) {
      case 's05':
        return _discoverView(context);
      case 's06':
        return _roomsView(context);
      case 's07':
        return _roomView(context);
      case 's08':
        return _roomNewView(context);
      case 's09':
        return _roomManageView(context);
      default:
        return _roomLevelView(context);
    }
  }

  // ---- s05 discover ---------------------------------------------------------

  Widget _discoverView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    final voice = _rooms('voice');
    final live = _rooms('live');
    final all = [...voice, ...live];
    final shown = switch (_discoverFilter) {
      'SES' => voice,
      'CANLI' || 'VİDEO' => live,
      _ => all,
    };
    final feat = voice.isNotEmpty
        ? voice.first
        : (live.isNotEmpty ? live.first : null);
    final liveShown = shown
        .where((r) => r['kind'] == 'live')
        .take(10)
        .toList();
    final loading = _loadingNow;
    final colors = context.colors;
    final gutter = context.pageGutter;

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
                    const Wordmark(fontSize: 22),
                    const Spacer(),
                    AnimatedIconButton(
                      icon: LucideIcons.search,
                      semanticLabel: 'Ara',
                      active: _discoverSearchOpen,
                      onPressed: () => _set(() {
                        _discoverSearchOpen = !_discoverSearchOpen;
                        if (!_discoverSearchOpen && _search.text.isNotEmpty) {
                          _search.clear();
                          _query = '';
                        }
                      }),
                    ),
                    AnimatedIconButton(
                      icon: LucideIcons.bell,
                      semanticLabel: 'Bildirimler',
                      onPressed: () => _push('/notifications'),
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
                  ? const SizedBox.shrink(key: ValueKey('discover-no-notice'))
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
                    if (_discoverSearchOpen) ...[
                      SearchField(
                        controller: _search,
                        hint: 'Oda, yayın veya kişi ara…',
                        autofocus: true,
                        onClear: () {
                          _query = '';
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    const RevealOnMount(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _AuthEyebrow('CANLI KEŞİF'),
                          SizedBox(height: AppSpacing.xs),
                          _AuthHeadline('Frekansını bul.'),
                          SizedBox(height: AppSpacing.sm),
                          _AuthLead(
                            'Sohbete katıl, yeni insanlarla tanış.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    RevealOnMount(
                      delay: MotionSpec.standard,
                      child: _MatchRow(onTap: () => _push('/match')),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _FilterChips(
                      labels: const ['SANA ÖZEL', 'SES', 'CANLI', 'VİDEO'],
                      selected: _discoverFilter,
                      onSelect: (l) => _set(() => _discoverFilter = l),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (feat != null)
                      RevealOnMount(
                        delay: MotionSpec.short,
                        child: _FeatureRoom(
                          eyebrow: _s(feat['kind']) == 'live'
                              ? 'CANLI YAYIN'
                              : 'ÖNE ÇIKAN ODA',
                          title: _s(feat['title']),
                          meta:
                              '${_owner(feat)} · ${feat['listeners'] ?? 0} dinleyici',
                          avatarName: _owner(feat),
                          avatarUrl: _mediaUrl(
                            _s(_asMap(feat['owner'])['avatar_media_id']),
                          ),
                          onTap: () => _enterRoom(feat),
                        ),
                      )
                    else
                      EmptyState(
                        icon: LucideIcons.headphones,
                        title: 'Şu anda açık oda yok.',
                        message: 'İlk odayı sen kur.',
                        actionLabel: 'Oda kur',
                        onAction: () => _push('/room-new'),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          Text(
                            'Şu an yayında',
                            style: context.text.titleMedium,
                          ),
                          TextButton(
                            onPressed: () => context.go('/live'),
                            child: const Text('Tümünü gör'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    if (liveShown.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          'Şu an yayında kimse yok.',
                          style: context.text.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < liveShown.length; i++)
                        StaggeredReveal(
                          index: i,
                          offset: const Offset(0, 0.04),
                          child: _RoomRow(
                            title: _s(liveShown[i]['title']),
                            meta: 'CANLI · ${liveShown[i]['listeners'] ?? 0}',
                            avatarName: _owner(liveShown[i]),
                            avatarUrl: _mediaUrl(
                              _s(
                                _asMap(liveShown[i]['owner'])['avatar_media_id'],
                              ),
                            ),
                            live: true,
                            onTap: () => _enterRoom(liveShown[i]),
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

  // ---- s06 rooms --------------------------------------------------------------

  Widget _roomsView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    const cats = ['Senin için', 'Müzik', 'Oyun', 'Sohbet'];
    final list = [
      for (final r in _rooms('voice'))
        if (_roomFilter == 'Senin için' || r['category'] == _roomFilter) r,
    ];
    final feat = list.isEmpty ? null : list.first;
    final loading = _loadingNow;
    final colors = context.colors;
    final gutter = context.pageGutter;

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
                      'Odalar',
                      style: context.text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    AnimatedIconButton(
                      icon: LucideIcons.plus,
                      semanticLabel: 'Oda kur',
                      onPressed: () => _push('/room-new'),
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
                  ? const SizedBox.shrink(key: ValueKey('rooms-no-notice'))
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
                          _AuthEyebrow('01 / SESLİ SOHBET'),
                          SizedBox(height: AppSpacing.xs),
                          _AuthHeadline('Sesli odalar'),
                          SizedBox(height: AppSpacing.sm),
                          _AuthLead('Mikrofonu aç, yeni insanlarla tanış.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SearchField(
                      controller: _search,
                      hint: 'Oda veya konu ara',
                      onClear: () {
                        _query = '';
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _FilterChips(
                      labels: cats,
                      selected: _roomFilter,
                      onSelect: (l) => _set(() => _roomFilter = l),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (feat != null) ...[
                      RevealOnMount(
                        delay: MotionSpec.short,
                        child: _FeatureRoom(
                          title: _s(feat['title']),
                          meta:
                              'SEVİYE ${_level(feat['level'] as num? ?? 1)}  •  ${feat['listeners'] ?? 0} DİNLEYİCİ',
                          avatarName: _owner(feat),
                          avatarUrl: _mediaUrl(
                            _s(_asMap(feat['owner'])['avatar_media_id']),
                          ),
                          onTap: () => _enterRoom(feat),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    Text('Popüler odalar', style: context.text.titleMedium),
                    const SizedBox(height: AppSpacing.xxs),
                    if (list.skip(1).isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          feat == null
                              ? 'Bu filtrede açık oda yok.'
                              : 'Şu an başka açık oda yok.',
                          style: context.text.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < list.skip(1).length; i++)
                        StaggeredReveal(
                          index: i,
                          offset: const Offset(0, 0.04),
                          child: _RoomRow(
                            title: _s(list.skip(1).elementAt(i)['title']),
                            meta:
                                '${_s(list.skip(1).elementAt(i)['category'])} · ${_owner(list.skip(1).elementAt(i))}’in odası',
                            avatarName: _owner(list.skip(1).elementAt(i)),
                            avatarUrl: _mediaUrl(
                              _s(
                                _asMap(
                                  list.skip(1).elementAt(i)['owner'],
                                )['avatar_media_id'],
                              ),
                            ),
                            trailing:
                                '${list.skip(1).elementAt(i)['listeners'] ?? 0}',
                            onTap: () =>
                                _enterRoom(list.skip(1).elementAt(i)),
                          ),
                        ),
                    const SizedBox(height: AppSpacing.xl),
                    PremiumButton(
                      label: 'Oda kur',
                      icon: LucideIcons.plus,
                      onPressed: () => _push('/room-new'),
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

  // ---- s07 voice room ---------------------------------------------------------

  Widget _roomView(BuildContext context) {
    _loadingNow = false;
    final poll = _qm('room_poll', {'room_id': _roomId});
    final room = _asMap(poll['room']);
    final members = [for (final m in _asList(poll['members'])) _asMap(m)];
    final messages = [for (final m in _asList(poll['messages'])) _asMap(m)];
    final myId = _s(_qm('me')['id']);
    String? myRole;
    for (final m in members) {
      if (_s(_asMap(m['user'])['id']) == myId) myRole = _s(m['role']);
    }
    _lastCount = messages.length;
    _watchClosed(poll);
    final call = ref.watch(callControllerProvider);
    final iAmHost = call.isHost;
    final ctrl = ref.read(callControllerProvider.notifier);
    final mediaState = ctrl.engine?.state.value;
    final shouldPublish = myRole == 'host' || myRole == 'speaker';
    if (myRole != null &&
        mediaState != null &&
        mediaState.connected &&
        mediaState.canPublish != shouldPublish &&
        !_roleSyncing) {
      _roleSyncing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          _roleSyncing = false;
          return;
        }
        unawaited(() async {
          try {
            await ctrl.setPublish(shouldPublish);
          } on Object {
            // The room poll will retry on the next refresh.
          } finally {
            _roleSyncing = false;
            if (mounted) _set(() {});
          }
        }());
      });
    }
    final stage = [
      for (final m in members)
        if (m['role'] == 'host' || m['role'] == 'speaker') m,
    ];
    final listeners = [
      for (final m in members)
        if (m['role'] == 'listener') m,
    ];
    final owner = _asMap(room['owner']);
    final gameState = ref.watch(partyGameProvider);
    final reactionBadge = gameState.recentReactions.isEmpty
        ? ''
        : '  ${gameState.recentReactions.last.emoji}';
    final gameBadge = gameState.activeGame == null
        ? ''
        : ' · 🎮 ${gameState.activeGame!.title}';
    final notice = _error ?? _notice;
    final colors = context.colors;
    final gutter = context.pageGutter;
    final micOn = mediaState?.micOn == true;
    final localSpeaking = mediaState?.localSpeaking == true;
    final remoteSpeaking = mediaState?.peers.any((p) => p.isSpeaking) == true;

    Future<void> mic() async {
      final controller = ref.read(callControllerProvider.notifier);
      final media = controller.engine?.state.value;
      if (media == null) {
        _showNotice('Bağlantı kuruluyor…');
        return;
      }
      if (!media.canPublish) {
        _showNotice('Konuşmak için söz iste.');
        return;
      }
      await controller.toggleMic();
      if (mounted) _set(() {});
    }

    void hand() {
      if (myRole != 'listener') {
        _showNotice(
          myRole == null ? 'Önce odaya katılmalısın.' : 'Zaten sahnedesin.',
        );
        return;
      }
      _act('room_hand', {'room_id': _roomId});
    }

    void more() {
      final memberIds = [
        for (final m in members)
          if (_s(_asMap(m['user'])['id']).isNotEmpty)
            _s(_asMap(m['user'])['id']),
      ];
      final memberNames = [
        for (final m in members)
          if (_first(_s(_asMap(m['user'])['name'])).isNotEmpty)
            _first(_s(_asMap(m['user'])['name'])),
      ];
      final myName = _first(_s(_qm('me')['name'], 'Sen'));
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: _surface,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(LucideIcons.gamepad2),
                title: const Text('Parti Oyunları & Tepki'),
                subtitle: const Text('Kim Casus?, Doğruluk/Cesaret, Trivia'),
                onTap: () {
                  Navigator.pop(ctx);
                  showPartyGameSheet(
                    context,
                    myName: myName,
                    playerNames: memberNames,
                    roomUserIds: memberIds,
                  );
                },
              ),
              ListTile(
                leading: Icon(
                  mediaState?.speakerphoneOn == false
                      ? LucideIcons.ear
                      : LucideIcons.volume2,
                ),
                title: Text(
                  mediaState?.speakerphoneOn == false
                      ? 'Hoparlöre geç'
                      : 'Ahizeye geç',
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await ctrl.toggleSpeakerphone();
                  if (mounted) _set(() {});
                },
              ),
              ListTile(
                leading: Icon(
                  iAmHost
                      ? LucideIcons.slidersHorizontal
                      : LucideIcons.star,
                ),
                title: Text(iAmHost ? 'Oda Yönetimi' : 'Oda Seviyesi'),
                onTap: () {
                  Navigator.pop(ctx);
                  _push(
                    iAmHost
                        ? '/room-manage?id=$_roomId'
                        : '/room-level?id=$_roomId',
                  );
                },
              ),
            ],
          ),
        ),
      );
    }

    Widget seat(Map<String, dynamic> m, {bool compact = false}) {
      final user = _asMap(m['user']);
      final role = _s(m['role']);
      final isMe = _s(user['id']) == myId;
      final speaking =
          (isMe && localSpeaking) ||
          (!isMe && role != 'listener' && remoteSpeaking);
      final label = speaking
          ? 'Konuşuyor'
          : role == 'host'
          ? 'Sunucu'
          : role == 'speaker'
          ? 'Konuşmacı'
          : (m['hand'] == true ? 'El kaldırdı' : 'Dinleyici');
      final name = _s(user['name']);
      return Pressable(
        onTap: iAmHost && user['id'] != _qm('me')['id']
            ? () => _memberSheet(m)
            : () => _push('/profile?u=${user['id']}'),
        child: SizedBox(
          width: 88,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProfileAvatar(
                name: name,
                imageUrl: _mediaUrl(_s(user['avatar_media_id'])),
                size: compact ? AppSizes.avatarMedium : AppSizes.avatarLarge,
                ringColor: speaking ? colors.accent : null,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _first(name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: context.text.labelSmall?.copyWith(
                  color: speaking ? colors.accent : colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final shownMessages = messages.reversed.take(6).toList().reversed.toList();
    final screen = Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(gutter - 12, AppSpacing.xxs, gutter - 12, 0),
              child: Row(
                children: [
                  AnimatedIconButton(
                    icon: LucideIcons.arrowLeft,
                    semanticLabel: 'Odadan ayrıl',
                    onPressed: _leaveRoomUi,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SESLİ ODA$gameBadge',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelSmall?.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          _s(room['title'], 'Oda'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  AnimatedIconButton(
                    icon: LucideIcons.ellipsisVertical,
                    semanticLabel: 'Oda seçenekleri',
                    onPressed: more,
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: MotionSpec.of(context, MotionSpec.short),
              switchInCurve: MotionSpec.emphasized,
              switchOutCurve: MotionSpec.exit,
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('room-no-notice'))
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_s(owner['name'])}’in odası · ${room['listeners'] ?? 0} dinleyici$reactionBadge',
                            style: context.text.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              _MetaTag(
                                label:
                                    'SEVİYE ${_level(room['level'] as num? ?? 1)}',
                              ),
                              _MetaTag(label: _s(room['category'], 'Sohbet')),
                              if (room['chat_open'] == false)
                                const _MetaTag(label: 'Sohbet kapalı'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Text('Sahne', style: context.text.titleMedium),
                        const Spacer(),
                        Text(
                          '${stage.length} KONUŞMACI',
                          style: context.text.labelSmall?.copyWith(
                            color: colors.textSecondary,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (stage.isEmpty)
                      Text(
                        'Sahnede henüz kimse yok.',
                        style: context.text.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      )
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final m in stage) seat(m),
                          ],
                        ),
                      ),
                    if (listeners.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Text(
                            'Dinleyiciler',
                            style: context.text.titleMedium,
                          ),
                          const Spacer(),
                          Text(
                            '${listeners.length}',
                            style: context.text.labelSmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final m in listeners)
                              seat(m, compact: true),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Divider(color: colors.divider),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Text('Oda sohbeti', style: context.text.titleMedium),
                        const Spacer(),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: colors.live,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          'CANLI',
                          style: context.text.labelSmall?.copyWith(
                            color: colors.live,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (shownMessages.isEmpty)
                      Text(
                        'Henüz mesaj yok. İlk mesajı sen yaz.',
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
                                          ? 'Oda'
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _chat,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendRoomMessage(),
                          decoration: const InputDecoration(
                            hintText: 'Sohbete bir şey yaz…',
                          ),
                        ),
                      ),
                      AnimatedIconButton(
                        icon: LucideIcons.arrowUp,
                        semanticLabel: 'Gönder',
                        onPressed: _sendRoomMessage,
                      ),
                      AnimatedIconButton(
                        icon: LucideIcons.gift,
                        semanticLabel: 'Hediye gönder',
                        onPressed: () => _openGift(room),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: _RoomControl(
                          icon: micOn
                              ? LucideIcons.mic
                              : LucideIcons.micOff,
                          label: micOn
                              ? 'Mikrofon açık'
                              : 'Mikrofon kapalı',
                          active: micOn,
                          onTap: mic,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _RoomControl(
                          icon: LucideIcons.hand,
                          label: 'El kaldır',
                          onTap: hand,
                        ),
                      ),
                    ],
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

  // ---- s08 new voice room ------------------------------------------------------

  static const _roomCategories = ['Müzik', 'Sohbet', 'Oyun'];

  Widget _roomNewView(BuildContext context) {
    final notice = _error ?? _notice;
    final colors = context.colors;
    return _AuthPage(
      top: _AuthBack(onPressed: _back),
      notice: notice,
      body: [
        const RevealOnMount(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AuthEyebrow('ODA KURULUMU'),
              SizedBox(height: AppSpacing.xs),
              _AuthHeadline('Sesli oda kur'),
              SizedBox(height: AppSpacing.sm),
              _AuthLead('Bir konu seç, sahneyi hazırla ve sohbeti başlat.'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        CustomTextField(
          controller: _title,
          label: 'Oda adı',
          hint: 'Gece Frekansı',
          icon: LucideIcons.mic,
          helper: 'Oda adın keşfet sayfasında görünür.',
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.md),
        CustomTextField(
          controller: _desc,
          label: 'Açıklama',
          hint: 'Geceye müzik ve bol sohbetle devam.',
          icon: LucideIcons.alignLeft,
          maxLines: 3,
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Kategori', style: context.text.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        _FilterChips(
          labels: _roomCategories,
          selected: _roomCategories.contains(_category) ? _category : 'Sohbet',
          onSelect: (l) => _set(() => _category = l),
        ),
        const SizedBox(height: AppSpacing.lg),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Sahne kapasitesi',
          subtitle: 'Aynı anda konuşabilecek kişi sayısı',
          value: '$_capacity KİŞİ',
          onTap: () => _set(() {
            const caps = [4, 8, 12, 20];
            _capacity = caps[(caps.indexOf(_capacity) + 1) % caps.length];
          }),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Oda görünürlüğü',
          subtitle: 'Keşfet’te listelensin',
          value: _public ? 'HERKESE AÇIK' : 'GİZLİ',
          onTap: () => _set(() => _public = !_public),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Oda sohbeti',
          subtitle: 'Dinleyiciler mesaj yazabilir',
          value: _chatOpen ? 'AÇIK' : 'KAPALI',
          onTap: () => _set(() => _chatOpen = !_chatOpen),
        ),
        Divider(color: colors.divider),
      ],
      footer: PremiumButton(
        label: 'Odayı aç',
        icon: LucideIcons.mic,
        loading: _busy,
        onPressed: () => _createRoom('voice'),
      ),
    );
  }

  // ---- s09 room management -------------------------------------------------------

  Widget _roomManageView(BuildContext context) {
    _loadingNow = false;
    final notice = _error ?? _notice;
    final poll = _qm('room_poll', {'room_id': _roomId});
    final room = _asMap(poll['room']);
    final members = [for (final m in _asList(poll['members'])) _asMap(m)];
    final hands = [
      for (final m in members)
        if (m['hand'] == true) m,
    ];
    final speakers = members
        .where((m) => m['role'] == 'speaker' || m['role'] == 'host')
        .length;
    final owner = _asMap(room['owner']);
    final colors = context.colors;
    final chatOpen = room['chat_open'] != false;
    final isPublic = room['is_public'] != false;
    return _AuthPage(
      top: _AuthBack(onPressed: _back),
      notice: notice,
      body: [
        RevealOnMount(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AuthEyebrow('${_s(room['title']).toUpperCase()} / SUNUCU'),
              const SizedBox(height: AppSpacing.xs),
              const _AuthHeadline('Oda yönetimi'),
              const SizedBox(height: AppSpacing.sm),
              const _AuthLead('Odanı, sahneni ve katılımcıları yönet.'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            ProfileAvatar(
              name: _s(owner['name']),
              imageUrl: _mediaUrl(_s(owner['avatar_media_id'])),
              size: AppSizes.avatarLarge,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_s(owner['name']), style: context.text.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    '${_handle(owner)}  •  Oda sahibi',
                    style: context.text.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            _MetaTag(label: 'SEVİYE ${_level(room['level'] as num? ?? 1)}'),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Katılımcılar',
          subtitle:
              '${room['listeners'] ?? 0} dinleyici · $speakers konuşmacı',
          onTap: () => _membersSheet(members),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Sahne istekleri',
          subtitle: 'Konuşmak isteyenleri onayla',
          value: '${hands.length} YENİ',
          onTap: () => _membersSheet(hands, title: 'Sahne istekleri'),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Sohbet izinleri',
          subtitle: 'Yavaş mod ve mesaj izinleri',
          value: chatOpen ? 'Sohbet açık' : 'Sohbet kapalı',
          onTap: () => _act('room_update', {
            'room_id': _roomId,
            'chat_open': !chatOpen,
          }),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Moderatörler',
          subtitle: 'Yetkileri ve engellemeleri yönet',
          onTap: () => _membersSheet(members, title: 'Moderatörler'),
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Oda erişimi',
          subtitle: 'Odayı kimlerin bulabileceğini düzenle',
          value: isPublic ? 'Herkese açık' : 'Gizli oda',
          onTap: () => _act('room_update', {
            'room_id': _roomId,
            'is_public': !isPublic,
          }),
        ),
        Divider(color: colors.divider),
        const SizedBox(height: AppSpacing.lg),
        _EditorialRow(
          title: 'Odayı kapat',
          destructive: true,
          onTap: () async {
            final ok = await _act('room_close', {'room_id': _roomId});
            if (ok == null) return;
            final ctrl = ref.read(callControllerProvider.notifier);
            await ctrl.end();
            ctrl.reset();
            if (mounted) this.context.go('/rooms');
          },
        ),
        Divider(color: colors.divider),
      ],
      footer: const SizedBox.shrink(),
    );
  }

  // ---- s10 room level -------------------------------------------------------------

  Widget _roomLevelView(BuildContext context) {
    final notice = _error ?? _notice;
    final l = _qm('room_level', {'room_id': _roomId});
    final room = _asMap(l['room']);
    final level = l['level'] as num? ?? 1;
    final xp = l['xp'] as num? ?? 0;
    final next = (l['next'] as num?) ?? 100;
    final minutes = l['minutes'] as num? ?? 0;
    final giftSent = l['gift_sent'] == true;
    final colors = context.colors;
    final xpProgress = next <= 0 ? 0.0 : (xp / next).clamp(0.0, 1.0);
    final minuteProgress = (minutes / 30).clamp(0.0, 1.0);
    final unlocked = level >= 8;
    return _AuthPage(
      top: _AuthBack(onPressed: _back),
      notice: notice,
      body: [
        RevealOnMount(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AuthEyebrow('${_s(room['title']).toUpperCase()} / GELİŞİM'),
              const SizedBox(height: AppSpacing.xs),
              const _AuthHeadline('Oda seviyesi'),
              const SizedBox(height: AppSpacing.sm),
              const _AuthLead('Sohbet ettikçe birlikte büyüyün.'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        RevealOnMount(
          delay: MotionSpec.short,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadii.media),
              border: Border.all(color: colors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ODA SEVİYESİ',
                  style: context.text.labelSmall?.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _level(level),
                      style: context.text.displayMedium?.copyWith(
                        color: colors.accent,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          'Sonraki: Seviye ${_level(level + 1)}',
                          style: context.text.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: LinearProgressIndicator(
                    value: xpProgress,
                    minHeight: 6,
                    backgroundColor: colors.divider,
                    valueColor: AlwaysStoppedAnimation(colors.accent),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${_coins(xp)} / ${_coins(next)} XP',
                  style: context.text.labelSmall?.copyWith(
                    color: colors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Seviye avantajları', style: context.text.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Parlayan oda rozeti',
          subtitle: 'Keşfet kartında özel seviye rozeti',
          value: unlocked ? 'AÇIK' : 'SV. 08',
        ),
        Divider(color: colors.divider),
        _EditorialRow(
          title: 'Özel oda çerçevesi',
          subtitle: 'Profilinde sergileyebileceğin çerçeve',
          value: unlocked ? 'AÇIK' : 'SV. 08',
        ),
        Divider(color: colors.divider),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Text('Günlük görevler', style: context.text.titleMedium),
            const Spacer(),
            Text(
              'YENİLENİR',
              style: context.text.labelSmall?.copyWith(
                color: colors.textSecondary,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        _TaskRow(
          title: '30 dk sesli sohbet',
          subtitle: '$minutes / 30 dakika tamamlandı',
          reward: '+120 XP',
          progress: minuteProgress,
        ),
        const SizedBox(height: AppSpacing.sm),
        _TaskRow(
          title: 'Bir hediye gönder',
          subtitle: giftSent
              ? 'Bugün tamamlandı'
              : 'Bugün henüz tamamlanmadı',
          reward: '+80 XP',
          progress: giftSent ? 1 : 0,
        ),
      ],
      footer: PremiumButton(label: 'Geri dön', onPressed: _back),
    );
  }
}

// ---- shared editorial pieces ---------------------------------------------------

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final label in labels)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: Semantics(
                button: true,
                selected: label == selected,
                child: Pressable(
                  onTap: () => onSelect(label),
                  child: SizedBox(
                    height: AppSizes.minTapTarget,
                    child: Center(
                      child: AnimatedContainer(
                        duration: MotionSpec.of(context, MotionSpec.short),
                        curve: MotionSpec.emphasized,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        height: 36,
                        decoration: BoxDecoration(
                          color: label == selected
                              ? colors.accentSoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          border: Border.all(
                            color: label == selected
                                ? colors.accent
                                : colors.border,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            label,
                            style: context.text.labelMedium?.copyWith(
                              color: label == selected
                                  ? colors.accent
                                  : colors.textSecondary,
                              fontWeight: FontWeight.w600,
                              letterSpacing: label.length > 6 ? 0.8 : 0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EditorialRow extends StatelessWidget {
  const _EditorialRow({
    required this.title,
    this.subtitle,
    this.value,
    this.onTap,
    this.destructive = false,
  });

  final String title;
  final String? subtitle;
  final String? value;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final titleColor = destructive ? colors.error : colors.textPrimary;
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: context.text.titleMedium?.copyWith(color: titleColor),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: context.text.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Text(
                value!,
                style: context.text.labelSmall?.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
              ),
            ],
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.xxs),
              Icon(
                LucideIcons.chevronRight,
                size: AppSizes.iconMedium,
                color: destructive ? colors.error : colors.textDisabled,
              ),
            ],
          ],
        ),
      ),
    );
    if (onTap == null) return body;
    return Semantics(
      button: true,
      child: Pressable(onTap: onTap, child: body),
    );
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({
    required this.title,
    required this.meta,
    required this.avatarName,
    required this.onTap,
    this.avatarUrl,
    this.trailing,
    this.live = false,
  });

  final String title;
  final String meta;
  final String avatarName;
  final String? avatarUrl;
  final String? trailing;
  final bool live;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
              name: avatarName,
              imageUrl: avatarUrl,
              size: AppSizes.avatarMedium,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (live) ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: colors.live,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                      ],
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: live ? colors.live : colors.textSecondary,
                      fontWeight: live ? FontWeight.w600 : null,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Text(
                trailing!,
                style: context.text.labelMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeatureRoom extends StatelessWidget {
  const _FeatureRoom({
    required this.title,
    required this.meta,
    required this.avatarName,
    required this.onTap,
    this.avatarUrl,
    this.eyebrow = 'ÖNE ÇIKAN',
  });

  final String eyebrow;
  final String title;
  final String meta;
  final String avatarName;
  final String? avatarUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadii.media),
            border: Border.all(color: colors.divider),
          ),
          child: Row(
            children: [
              ProfileAvatar(
                name: avatarName,
                imageUrl: avatarUrl,
                size: AppSizes.avatarLarge,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: context.text.labelSmall?.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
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
              Text(
                'KATIL',
                style: context.text.labelMedium?.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchRow extends StatelessWidget {
  const _MatchRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(AppRadii.media),
          ),
          child: Row(
            children: [
              Icon(
                LucideIcons.video,
                size: AppSizes.iconLarge,
                color: colors.accent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Görüntülü Eşleş',
                      style: context.text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kaydır, yeni insanlarla canlı görüntülü sohbet et',
                      style: context.text.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(
                LucideIcons.moveHorizontal,
                size: AppSizes.iconMedium,
                color: colors.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.chip),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        label,
        style: context.text.labelSmall?.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _RoomControl extends StatelessWidget {
  const _RoomControl({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: Container(
          height: AppSizes.minTapTarget,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            color: active ? colors.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.control),
            border: Border.all(
              color: active ? colors.accent : colors.border,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: AppSizes.iconMedium,
                color: active ? colors.accent : colors.textPrimary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelMedium?.copyWith(
                    color: active ? colors.accent : colors.textPrimary,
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

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.title,
    required this.subtitle,
    required this.reward,
    required this.progress,
  });

  final String title;
  final String subtitle;
  final String reward;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final done = progress >= 1;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: context.text.titleMedium),
              ),
              Text(
                reward,
                style: context.text.labelMedium?.copyWith(
                  color: done ? colors.success : colors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: context.text.bodySmall?.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: colors.divider,
              valueColor: AlwaysStoppedAnimation(
                done ? colors.success : colors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
