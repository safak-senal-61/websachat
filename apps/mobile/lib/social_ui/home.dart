part of 'pages.dart';

extension _Home on _DesignPageState {
  Widget _home(BuildContext context) {
    _loadingNow = false;
    final me = _qm('me'), connections = _qm('friends');
    final unread = (_qm('notifications')['unread'] as num?)?.toInt() ?? 0;
    final profiles = [
      if (me.isNotEmpty) me,
      for (final item in [
        ..._asList(connections['friends']),
        ..._asList(connections['suggestions']),
      ])
        if (_asMap(item)['id'] != null) _asMap(item),
    ];
    final rooms = [..._rooms('voice'), ..._rooms('live')]
      ..sort(
        (a, b) => ((b['listeners'] as num?) ?? 0).compareTo(
          (a['listeners'] as num?) ?? 0,
        ),
      );
    final lead = rooms.firstOrNull;
    final feed = _feedBody();
    final gap = SizedBox(height: AppSpacing.md);
    final gutter = context.pageGutter;
    Widget section(String title, String label, VoidCallback tap) => Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: context.text.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Semantics(
          button: true,
          child: Pressable(
            onTap: tap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                label,
                style: context.text.labelLarge?.copyWith(
                  color: context.colors.accent,
                ),
              ),
            ),
          ),
        ),
      ],
    );
    Widget shortcut(String label, Tile tile, String route) => Semantics(
      label: label,
      button: true,
      child: Pressable(
        onTap: () => _push(route),
        child: SizedBox.square(
          dimension: 48,
          child: Center(child: art(tile, 32)),
        ),
      ),
    );
    return SocialScaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            _set(() => _notice = null);
            ref.invalidate(appQueryProvider);
            try {
              await ref.read(
                appQueryProvider(AppQuery('feed', {'mode': _feedMode})).future,
              );
            } on Object catch (e) {
              _showNotice(e);
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(gutter, AppSpacing.sm, gutter, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Wordmark(fontSize: 28),
                          ),
                        ),
                        shortcut(
                          'Hediye koleksiyonu',
                          gifts[1],
                          '/gift-collection',
                        ),
                        Stack(
                          children: [
                            shortcut('Bildirimler', bell, '/notifications'),
                            if (unread > 0)
                              Positioned(
                                right: 0,
                                top: 0,
                                child: IgnorePointer(
                                  child: CircleAvatar(
                                    radius: 10,
                                    backgroundColor: context.colors.strong,
                                    child: Text(
                                      unread > 99 ? '99+' : '$unread',
                                      style: context.text.labelSmall?.copyWith(
                                        color: context.colors.onStrong,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (_notice != null) InlineNotice(message: _notice!),
                    if (_loadingNow) const LinearProgressIndicator(),
                    gap,
                    SizedBox(
                      height: 72 + MediaQuery.textScalerOf(context).scale(17),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: profiles.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final p = i < profiles.length ? profiles[i] : null;
                          final self = p == me;
                          final name = p == null
                              ? 'Arkadaşlar'
                              : self
                              ? 'Sen'
                              : _first(_s(p['name'], _s(p['handle'])));
                          return Semantics(
                            button: true,
                            child: Pressable(
                              onTap: () => p == null
                                  ? _push('/friends')
                                  : self
                                  ? context.go('/profile')
                                  : _push(
                                      '/user?u=${Uri.encodeQueryComponent(_s(p["id"]))}',
                                    ),
                              child: SizedBox(
                                width: 65,
                                child: Column(
                                  children: [
                                    if (p == null)
                                      art((4, 293, 55, 70, 68), 58, 58)
                                    else
                                      ProfileAvatar(
                                        name: _s(p['name'], name),
                                        imageUrl: _mediaUrl(
                                          _s(p['avatar_media_id']),
                                        ),
                                        online: p['online'] == true,
                                        size: 58,
                                        ringColor: violet,
                                      ),
                                    const SizedBox(height: 5),
                                    Text(
                                      name,
                                      style: context.text.labelMedium,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    gap,
                    if (lead != null)
                      _FeatureRoom(
                        title: _s(lead['title']),
                        meta: "${lead['listeners'] ?? 0} kişi sohbette",
                        avatarName: _owner(lead),
                        eyebrow: lead['kind'] == 'live'
                            ? 'CANLI YAYIN'
                            : 'ÖNE ÇIKAN ODA',
                        onTap: () => _enterRoom(lead),
                      )
                    else if (!_loadingNow && _notice == null)
                      _FeatureRoom(
                        title: 'İlk odayı sen aç',
                        meta: 'Arkadaşlarını davet et',
                        avatarName: '',
                        eyebrow: 'SESLİ SOHBET',
                        action: 'Oda aç',
                        onTap: () => _push('/room-new'),
                      ),
                    if (rooms.isNotEmpty) ...[
                      section(
                        'Popüler odalar',
                        'Tümü  ›',
                        () => context.go('/discover/rooms'),
                      ),
                      SizedBox(
                        height:
                            156 + MediaQuery.textScalerOf(context).scale(39),
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: rooms.length,
                          itemBuilder: (_, i) => _cover(rooms[i], i),
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                        ),
                      ),
                    ],
                    section('Akış', '+  Paylaş', () => _push('/post-new')),
                  ],
                ),
              ),
              feed,
            ],
          ),
        ),
      ),
    );
  }

  Widget _cover(Map<String, dynamic> room, int i) {
    final index = switch (room['category']) {
      'Müzik' => 0,
      'Sohbet' => 1,
      'Parti' => 2,
      _ => i % covers.length,
    };
    return Semantics(
      button: true,
      child: Pressable(
        onTap: () => _enterRoom(room),
        child: SizedBox(
          width: 142,
          child: frame(
            ColoredBox(
              color: _surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: art(covers[index], 140, 134, false)),
                  Padding(
                    padding: const EdgeInsets.all(9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _s(room['title']),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(
                              LucideIcons.audioLines,
                              size: 16,
                              color: mint,
                            ),
                            Expanded(
                              child: Text(
                                " ${room['listeners'] ?? 0}",
                                style: context.text.labelLarge?.copyWith(
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                              ),
                            ),
                            ProfileAvatar(
                              size: 24,
                              name: _owner(room),
                              imageUrl: _mediaUrl(
                                _s(_asMap(room['owner'])['avatar_media_id']),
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
            [pink, mint, violet, gold][i % 4],
            i.isOdd,
          ),
        ),
      ),
    );
  }
}
