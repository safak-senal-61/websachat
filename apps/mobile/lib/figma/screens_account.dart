part of 'pages.dart';

extension _AccountScreens on _DesignPageState {
  // ---- onboarding and auth -----------------------------------------------

  void _wireAuth(_H h) {
    switch (_asset) {
      case 's01':
        h.names['Ana eylem'] = () => context.go('/register');
        h.labels['Zaten bir hesabın var mı?*'] = () => context.go('/login');
      case 's02':
        h.names['back'] = () => context.go('/onboarding');
        h.names['Ana eylem'] = _signIn;
        h.inputs['ornek@eposta.com'] = FigmaInput(
          _email,
          keyboard: TextInputType.emailAddress,
        );
        h.inputs['••••••••'] = FigmaInput(
          _password,
          obscure: true,
          onSubmit: _signIn,
        );
        h.labels['Şifremi unuttum'] = () => _push('/forgot-password');
        h.ids['2:2178'] = () => _push('/forgot-password');
        h.ids['2:2197'] = () => context.go('/register');
        h.labels['Google ile devam et'] = () =>
            _showNotice('Google ile giriş henüz yok. E-posta ile giriş yap.');
        h.labels['Telefon numarasıyla giriş'] = () =>
            _showNotice('Telefonla giriş henüz yok. E-posta ile giriş yap.');
      case 's03':
        h.names['back'] = () {
          if (_registerStep == 1) {
            _set(() {
              _registerStep = 0;
              _error = null;
            });
          } else {
            context.go('/login');
          }
        };
        h.names['Ana eylem'] = _signUp;
        h.inputs['Adın ve soyadın'] = FigmaInput(_name);
        h.inputs['@kullaniciadi'] = FigmaInput(_username);
        h.inputs['ornek@eposta.com'] = FigmaInput(
          _email,
          keyboard: TextInputType.emailAddress,
        );
        h.inputs['En az 8 karakter'] = FigmaInput(
          _password,
          obscure: true,
          onSubmit: _signUp,
        );
        final firstStep = _registerStep == 0;
        h.textById['2:2199'] = firstStep
            ? '01 / 02 · KULLANICI ADI'
            : '02 / 02 · HESAP BİLGİLERİ';
        h.textById['2:2200'] = firstStep
            ? 'Kullanıcı adını seç.'
            : 'Hesabını tamamla.';
        h.textById['2:2201'] = firstStep
            ? 'Bu adla bulunacaksın. Sonraki adımda hesabını tamamla.'
            : 'Adın, e-postan ve parolanla hesabını oluştur.';
        h.textById['2:487'] = firstStep ? 'Devam et' : 'Hesap oluştur';
        if (firstStep) {
          h.hide.addAll(['2:2203', '2:2213', '2:2219', '2:2225']);
        } else {
          h.hide.add('2:2209');
        }
    }
  }

  // ---- interests -----------------------------------------------------------

  void _wireInterests(_H h) {
    const tiles = {
      'Müzik': '2:2235',
      'Oyun': '2:2239',
      'Sohbet': '2:2244',
      'Sinema': '2:2248',
      'Gündem': '2:2253',
      'Yaşam': '2:2257',
      'Arkadaşlık': '2:2262',
      'Popüler': '2:2266',
    };
    tiles.forEach((label, id) {
      h.restyle[id] = _picked.contains(label);
      h.ids[id] = () => _set(() {
        if (!_picked.remove(label)) _picked.add(label);
      });
    });
    h.overrides['3 KONU SEÇİLDİ'] = '${_picked.length} KONU SEÇİLDİ';
    h.names['back'] = () => context.go('/register');
    h.names['Ana eylem'] = () async {
      if (_picked.length < 3) {
        _showNotice('En az üç konu seç.');
        return;
      }
      final done = await _act('profile_update', {
        'interests': _picked.toList(),
      });
      if (done != null && mounted) context.go('/discover');
    };
  }

  // ---- profile -----------------------------------------------------------------

  void _wireProfile(_H h) {
    final uid = _params['u'];
    final self = uid == null;
    final prof = self ? _qm('me') : _qm('profile_get', {'user_id': uid});
    if (!self) h.hide.add('2:1056');
    h.replace['2:409'] = (_) => _profileBody(self: self, uid: uid, prof: prof);
  }

  Widget _profileBody({
    required bool self,
    required String? uid,
    required Map<String, dynamic> prof,
  }) {
    if (prof.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 72),
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.colors.accent,
          ),
        ),
      );
    }
    final posts = [
      for (final p in _ql('posts_by', self ? const {} : {'user_id': uid}))
        _asMap(p),
    ];
    final name = _s(prof['name'], 'Kullanıcı');
    final handle = _handle(prof);
    final bio = _s(prof['bio']).trim();
    final followed = prof['followed'] == true;
    final blocked = prof['blocked'] == true;
    final rooms = self
        ? [for (final r in _asList(prof['rooms'])) _asMap(r)]
        : const <Map<String, dynamic>>[];
    final giftCollection = _qm(
      'gift_collection',
      self ? const {} : {'user_id': uid},
    );
    final online = self || prof['online'] == true;
    final level = (prof['level'] as num?)?.toInt() ?? 1;
    final xp = (prof['xp'] as num?)?.toInt();
    final interests = [for (final i in _asList(prof['interests'])) _s(i)]
        .where((e) => e.isNotEmpty)
        .toList();
    var step = 0;
    Widget reveal(Widget child) => RevealOnMount(
      delay: Duration(milliseconds: 30 * step++),
      offset: const Offset(0, 0.05),
      child: child,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          reveal(
            _profileHeader(
              prof: prof,
              name: name,
              handle: handle,
              level: level,
              online: online,
              bio: bio,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          reveal(_profileStatsCard(prof)),
          const SizedBox(height: AppSpacing.sm),
          _profileActions(
            self: self,
            uid: uid,
            prof: prof,
            followed: followed,
            blocked: blocked,
            hasPosts: posts.isNotEmpty,
          ),
          if (_asList(giftCollection['items']).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            reveal(
              _profileGiftCollection(
                self: self,
                uid: uid,
                name: name,
                collection: giftCollection,
              ),
            ),
          ],
          if (self && xp != null) ...[
            const SizedBox(height: AppSpacing.sm),
            reveal(_profileLevelCard(level, xp)),
          ],
          if (interests.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            reveal(_profileInterests(interests)),
          ],
          const SizedBox(height: AppSpacing.sm),
          reveal(_profileAchievements(level)),
          if (rooms.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            reveal(_profileRoomCard(rooms.first)),
          ],
          const SizedBox(height: AppSpacing.lg),
          _profileTabs(),
          const SizedBox(height: AppSpacing.sm),
          if (_profileTab == 'Gönderiler')
            posts.isEmpty
                ? _profileEmpty('Henüz gönderi yok.')
                : _profilePostGrid(posts)
          else if (_profileTab == 'Videolar')
            _profileEmpty('Henüz video yok.')
          else if (rooms.isEmpty)
            _profileEmpty(
              self
                  ? 'Henüz odan yok.'
                  : 'Oda listesi yalnızca sahibine görünür.',
            )
          else
            Column(
              children: [
                for (final room in rooms)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      LucideIcons.audioLines,
                      color: context.colors.accent,
                    ),
                    title: Text(_s(room['title'], 'Oda')),
                    subtitle: Text(
                      'Seviye ${_level(room['level'] as num? ?? 1)}',
                    ),
                    trailing: const Icon(LucideIcons.chevronRight),
                    onTap: () => _push('/room-manage?id=${_asMap(room)['id']}'),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  /// Hediye koleksiyonu şeridi: sade kart, yatay hızlı bakış.
  Widget _profileGiftCollection({
    required bool self,
    required String? uid,
    required String name,
    required Map<String, dynamic> collection,
  }) {
    final colors = context.colors;
    final items = [
      for (final item in _asList(collection['items'])) _asMap(item),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final unique = _s(collection['total_unique'], '${items.length}');
    final total = _s(collection['total_received'], '${items.length}');
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.media),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.gift, color: colors.accent, size: 19),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hediye koleksiyonu', style: context.text.titleSmall),
                    Text(
                      '$unique farklı · $total hediye',
                      style: context.text.labelSmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  final query = self
                      ? 'name=${Uri.encodeComponent(name)}'
                      : 'u=$uid&name=${Uri.encodeComponent(name)}';
                  _push('/gift-collection?$query');
                },
                child: const Text('Tümü'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length > 8 ? 8 : items.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (_, index) {
                final item = items[index];
                final asset = _s(item['asset']);
                final count = item['count'] as num? ?? 1;
                return Container(
                  width: 68,
                  padding: const EdgeInsets.fromLTRB(6, 5, 6, 6),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(color: colors.divider),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: asset.isEmpty
                            ? Icon(
                                LucideIcons.gift,
                                color: colors.accent,
                                size: 28,
                              )
                            : Image.asset(
                                asset,
                                fit: BoxFit.contain,
                                cacheWidth: 320,
                                errorBuilder: (_, _, _) => Icon(
                                  LucideIcons.gift,
                                  color: colors.accent,
                                  size: 28,
                                ),
                              ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '×${_coins(count)}',
                        style: context.text.labelSmall?.copyWith(
                          color: colors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileAvatar(Object? mediaId, String name, double size) {
    return ProfileAvatar(
      name: name,
      imageUrl: _mediaUrl(_s(mediaId)),
      size: size,
      heroTag: 'profile-avatar-$name',
    );
  }

  Widget _profileHeader({
    required Map<String, dynamic> prof,
    required String name,
    required String handle,
    required int level,
    required bool online,
    required String bio,
  }) {
    final colors = context.colors;
    final verified = prof['verified'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _profileAvatar(prof['avatar_media_id'], name, 84),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.headlineMedium,
                        ),
                      ),
                      if (verified) ...[
                        const SizedBox(width: AppSpacing.xs),
                        const UserBadge(
                          label: 'Onaylı',
                          icon: LucideIcons.badgeCheck,
                          tone: UserBadgeTone.accent,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    handle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      UserBadge(
                        label: 'SV. $level',
                        icon: LucideIcons.sparkles,
                      ),
                      if (online)
                        UserBadge(
                          label: 'Çevrimiçi',
                          tone: UserBadgeTone.success,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (bio.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(bio, style: context.text.bodyMedium?.copyWith(height: 1.4)),
        ],
      ],
    );
  }

  Widget _profileStatsCard(Map<String, dynamic> prof) {
    final colors = context.colors;
    Widget divider() => Container(width: 1, height: 32, color: colors.divider);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.media),
        border: Border.all(color: colors.divider),
      ),
      child: Row(
        children: [
          _statCell(
            LucideIcons.send,
            _coins(prof['posts'] as num? ?? 0),
            'Gönderi',
            null,
          ),
          divider(),
          _statCell(
            LucideIcons.users,
            _coins(prof['followers'] as num? ?? 0),
            'Takipçi',
            () => _openFollowList(prof, 'followers'),
          ),
          divider(),
          _statCell(
            LucideIcons.heart,
            _coins(prof['following'] as num? ?? 0),
            'Takip',
            () => _openFollowList(prof, 'following'),
          ),
        ],
      ),
    );
  }

  Widget _statCell(
    IconData icon,
    String value,
    String label,
    VoidCallback? onTap,
  ) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadii.control),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: AppSpacing.xxs,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15, color: context.colors.textSecondary),
                  const SizedBox(width: 5),
                  Text(value, style: context.text.titleMedium),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: context.text.labelSmall?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  String _levelTitle(int level) {
    if (level < 3) return 'Yeni Başlayan';
    if (level < 6) return 'Sohbet Sever';
    if (level < 10) return 'Frekans Ustası';
    return 'Efsane';
  }

  Widget _profileLevelCard(int level, int xp) {
    final colors = context.colors;
    final into = xp % 100;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.media),
        border: Border.all(color: colors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: Icon(LucideIcons.trophy, color: colors.accent, size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('SV. $level', style: context.text.titleSmall),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        _levelTitle(level),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall,
                      ),
                    ),
                    Text(
                      '$into / 100 XP',
                      style: context.text.labelSmall?.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: LinearProgressIndicator(
                    value: into / 100,
                    minHeight: 6,
                    color: colors.accent,
                    backgroundColor: colors.divider,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Basarim rozetleri. Kilit durumu profildeki seviyeden turetilir;
  /// boylece herkese "kazanilmis" gibi gosterilmez.
  Widget _profileAchievements(int level) {
    final colors = context.colors;
    const badges = [
      ('kit_badge_newbie', 'Yeni Başlayan', 1),
      ('kit_badge_rising', 'Yükselen', 5),
      ('kit_badge_master', 'Usta', 10),
      ('kit_badge_legend', 'Efsane', 20),
      ('kit_badge_gifter', 'Hediye Ustası', 30),
      ('kit_badge_friend', 'Sadık Dost', 40),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.media),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.medal, size: 17, color: colors.accent),
              const SizedBox(width: AppSpacing.xs),
              Text('Başarımlar', style: context.text.titleSmall),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var row = 0; row < 2; row++) ...[
            if (row > 0) const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final badge in badges.skip(row * 3).take(3))
                  Expanded(
                    child: _ProfileBadge(
                      asset: badge.$1,
                      label: badge.$2,
                      earned: level >= badge.$3,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _profileInterests(List<String> interests) {
    final colors = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.media),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.sparkles, size: 17, color: colors.accent),
              const SizedBox(width: AppSpacing.xs),
              Text('İlgi Alanlarım', style: context.text.titleSmall),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final i in interests)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(color: colors.divider),
                  ),
                  child: Text(
                    i,
                    style: context.text.labelMedium?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _squareButton(IconData icon, {VoidCallback? onTap}) {
    final colors = context.colors;
    return Material(
      color: colors.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, size: 20, color: colors.textPrimary),
        ),
      ),
    );
  }

  void _openFollowList(Map<String, dynamic> prof, String kind) {
    final id = _s(prof['id']);
    if (id.isEmpty) return;
    final name = Uri.encodeComponent(_s(prof['name'], 'Profil'));
    _push('/follows?u=$id&kind=$kind&name=$name');
  }

  Widget _profileActions({
    required bool self,
    required String? uid,
    required Map<String, dynamic> prof,
    required bool followed,
    required bool blocked,
    required bool hasPosts,
  }) {
    final colors = context.colors;
    final name = Uri.encodeComponent(_s(prof['name'], 'Profil'));
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
    );
    if (self) {
      return Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _push('/profile-edit'),
              icon: const Icon(LucideIcons.pencil, size: 18),
              label: const Text('Profili düzenle'),
              style: FilledButton.styleFrom(
                backgroundColor: colors.strong,
                foregroundColor: colors.onStrong,
                minimumSize: const Size(0, 48),
                shape: shape,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          _squareButton(
            LucideIcons.share2,
            onTap: () {
              final me = _s(_qm('me')['id']);
              _copy(me.isEmpty ? _share : _profileLink(me));
            },
          ),
          const SizedBox(width: AppSpacing.xs),
          PopupMenuButton<String>(
            tooltip: 'Daha fazla',
            onSelected: (value) {
              if (value == 'manage') _managePostsSheet();
              if (value == 'settings') _push('/settings');
            },
            itemBuilder: (_) => [
              if (hasPosts)
                const PopupMenuItem(
                  value: 'manage',
                  child: Text('Gönderileri yönet'),
                ),
              const PopupMenuItem(value: 'settings', child: Text('Ayarlar')),
            ],
            child: IgnorePointer(child: _squareButton(LucideIcons.ellipsis)),
          ),
        ],
      );
    }
    // Takip eylemi genis kalir; mesaj ve alt eylemler ikon buton olarak
    // durur. Boylece dar ekranda etiketler kesilmez ("Me..." gibi).
    return Row(
      children: [
        Expanded(
          child: PremiumButton(
            label: followed ? 'Takipte' : 'Takip et',
            icon: followed ? LucideIcons.userCheck : LucideIcons.userPlus,
            tone: followed ? PremiumTone.outline : PremiumTone.ink,
            onPressed: () => _act('follow_toggle', {'user_id': uid}),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        PremiumIconButton(
          icon: LucideIcons.messageCircle,
          semanticLabel: 'Mesaj',
          square: true,
          tone: PremiumTone.outline,
          onPressed: () => _openDm(uid!),
        ),
        const SizedBox(width: AppSpacing.xs),
        _squareButton(
          LucideIcons.gift,
          onTap: () => _push('/gifts?to=$uid&name=$name'),
        ),
        const SizedBox(width: AppSpacing.xs),
        PopupMenuButton<String>(
          tooltip: 'Diğer işlemler',
          onSelected: (value) async {
            if (value == 'block') {
              final r = await _act('block_toggle', {'user_id': uid});
              if (r is Map && r['blocked'] == true) _showNotice('Engellendi.');
            } else if (value == 'report') {
              _push('/safety?u=$uid&kind=user');
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'block',
              child: Text(blocked ? 'Engeli kaldır' : 'Engelle'),
            ),
            const PopupMenuItem(value: 'report', child: Text('Şikâyet et')),
          ],
          child: IgnorePointer(child: _squareButton(LucideIcons.ellipsis)),
        ),
      ],
    );
  }

  Widget _profileRoomCard(Map<String, dynamic> room) {
    final colors = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.media),
      onTap: () => _push('/room-manage?id=${room['id']}'),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadii.media),
          border: Border.all(color: colors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              child: Icon(LucideIcons.audioLines, color: colors.accent),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _s(room['title'], 'Oda'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall,
                  ),
                  Text(
                    'Odan  ·  Seviye ${_level(room['level'] as num? ?? 1)}',
                    style: context.text.labelSmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              LucideIcons.chevronRight,
              size: 19,
              color: colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileTabs() {
    final colors = context.colors;
    const tabs = <(String, IconData)>[
      ('Gönderiler', LucideIcons.layoutGrid),
      ('Videolar', LucideIcons.play),
      ('Odalar', LucideIcons.headphones),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: colors.divider),
      ),
      child: Row(
        children: [
          for (final (tab, icon) in tabs)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _set(() => _profileTab = tab),
                child: AnimatedContainer(
                  duration: context.reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: _profileTab == tab
                        ? colors.strong
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.chip),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: 16,
                          color: _profileTab == tab
                              ? colors.onStrong
                              : colors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tab,
                          style: context.text.labelMedium?.copyWith(
                            color: _profileTab == tab
                                ? colors.onStrong
                                : colors.textSecondary,
                            fontWeight: FontWeight.w700,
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
    );
  }

  Widget _profileEmpty(String message) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
    child: Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: context.text.bodyMedium?.copyWith(
          color: context.colors.textSecondary,
        ),
      ),
    ),
  );

  Widget _profilePostGrid(List<Map<String, dynamic>> posts) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.zero,
    itemCount: posts.length,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: 4,
      mainAxisSpacing: 4,
      childAspectRatio: 1,
    ),
    itemBuilder: (_, index) {
      final post = posts[index];
      final media = _asList(post['media']);
      final mediaId = media.isEmpty ? '' : _s(_asMap(media.first)['id']);
      final url = mediaId.isEmpty ? null : _mediaUrl(mediaId);
      final body = _s(post['body']).trim();
      return StaggeredReveal(
        index: index,
        child: InkWell(
          onTap: () => _push('/post?id=${post['id']}'),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.chip),
            child: url != null
                ? mediaImage(
                    url,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => _profileTextTile(body),
                  )
                : _profileTextTile(body),
          ),
        ),
      );
    },
  );

  Widget _profileTextTile(String body) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        border: Border.all(color: colors.divider),
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Center(
        child: Text(
          body.isEmpty ? 'Gönderi' : body,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: context.text.bodySmall?.copyWith(
            fontSize: 11.5,
            height: 1.25,
            color: colors.textSecondary,
          ),
        ),
      ),
    );
  }

  Future<void> _managePostsSheet() async {
    final posts = [for (final p in _ql('posts_by')) _asMap(p)];
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surface,
      builder: (ctx) => SafeArea(
        child: posts.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Henüz gönderin yok.'),
              )
            : ListView(
                shrinkWrap: true,
                children: [
                  const ListTile(title: Text('Gönderilerini yönet')),
                  for (final p in posts)
                    ListTile(
                      title: Text(
                        _s(p['body']).isEmpty
                            ? 'Fotoğraf gönderisi'
                            : _s(p['body']),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(_ago(p['created_at'])),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Düzenle',
                            onPressed: () {
                              Navigator.pop(ctx);
                              _editPost(p);
                            },
                            icon: const Icon(LucideIcons.pencil),
                          ),
                          IconButton(
                            tooltip: 'Sil',
                            onPressed: () {
                              Navigator.pop(ctx);
                              _deletePost(p);
                            },
                            icon: const Icon(LucideIcons.trash2),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Future<void> _pickProfilePhoto() async {
    if (_busy) return;
    XFile? picked;
    try {
      picked = await _photoPicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
    } on Object catch (e) {
      _showNotice(e);
      return;
    }
    if (picked == null || !mounted) return;
    _set(() => _busy = true);
    try {
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        throw const ApiException(422, 'empty_photo', 'Seçilen fotoğraf boş.');
      }
      final mediaId = await ref
          .read(mediaUploaderProvider)
          .uploadPhoto(bytes: bytes, mimeType: _imageMimeType(picked));
      await _act('profile_update', {'avatar_media_id': mediaId});
    } on Object catch (e) {
      _showNotice(e);
    } finally {
      if (mounted) _set(() => _busy = false);
    }
  }

  void _wireProfileEdit(_H h) {
    final me = _qm('me');
    if (!_prefilled && me.isNotEmpty) {
      _prefilled = true;
      _name.text = _s(me['name']);
      _username.text = '@${_s(me['handle'])}';
      _bio.text = _s(me['bio']);
      _interestsText.text = _asList(me['interests']).join(', ');
    }
    h.inputs['Duru Yılmaz'] = FigmaInput(_name);
    h.inputs['@duru'] = FigmaInput(_username);
    h.inputs['Gece Frekansı’nın ev sahibi. İyi müzik, uzun sohbetler. 🌙'] =
        FigmaInput(_bio, maxLines: 4);
    h.inputs['Müzik, Gece sohbeti, Şehir'] = FigmaInput(_interestsText);
    h.list(
      '2:413',
      FigmaList(
        templates: const [1],
        from: 1,
        items: [
          FigmaItem(
            seed: _s(me['name'], '?'),
            avatarUrl: _mediaUrl(_s(me['avatar_media_id'])),
            taps: {'Değiştir': _pickProfilePhoto},
          ),
        ],
      ),
    );
    h.names['Ana eylem'] = () async {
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
    };
  }

  // ---- settings, safety, wallet -------------------------------------------

  void _wireSettings(_H h) {
    h.ids['2:2467'] = () {
      _signOut();
    };
    h.labels['Profil bilgileri*'] = () => _push('/profile-edit');
    h.labels['Gizlilik ve güvenlik*'] = () => _push('/safety');
    h.labels['Bildirimler|*'] = () => _push('/notifications');
    h.labels['Yardım merkezi*'] = () => _push('/safety');
    h.labels['Dil*'] = () => _showNotice('Şu anda yalnızca Türkçe var.');
    h.labels['Görünüm*'] = () => showAppearanceSheet(context);
  }

  static const _kinds = {
    'Kullanıcı': 'user',
    'Oda veya canlı yayın': 'room',
    'Gönderi': 'post',
  };
  static const _reasons = [
    'Taciz veya rahatsız etme',
    'Spam veya sahte hesap',
    'Nefret söylemi',
    'Uygunsuz içerik',
    'Diğer',
  ];

  void _wireSafety(_H h) {
    if (_params['u'] != null && _reportKind == 'Kullanıcı') {
      // The report comes from a profile.
    }
    h.inputs['Ne olduğunu kısaca anlat…'] = FigmaInput(_details, maxLines: 4);
    h.overrides['Oda veya canlı yayın'] = _reportKind;
    h.overrides['Taciz veya rahatsız etme'] = _reportReason;
    h.labels['Bildirim türü|Oda veya canlı yayın'] = () {
      final keys = _kinds.keys.toList();
      _set(
        () => _reportKind = keys[(keys.indexOf(_reportKind) + 1) % keys.length],
      );
    };
    h.labels['Şikâyet nedeni|Taciz veya rahatsız etme'] = () {
      _set(
        () => _reportReason =
            _reasons[(_reasons.indexOf(_reportReason) + 1) % _reasons.length],
      );
    };
    h.labels['Engellenen hesaplar*'] = _blocksSheet;
    h.labels['Topluluk kuralları*'] = _rulesDialog;
    h.names['Ana eylem'] = () async {
      final done = await _act('report_create', {
        'reason': _reportReason,
        'details': _details.text.trim(),
        'kind': _kinds[_reportKind] ?? 'user',
        'user_id': _params['u'],
      });
      if (done != null) _back();
    };
  }

  Future<void> _blocksSheet() async {
    final list = await _api.list('blocks').catchError((_) => <dynamic>[]);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surface,
      builder: (ctx) => SafeArea(
        child: list.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Engellediğin kimse yok.'),
              )
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final b in list)
                    ListTile(
                      title: Text(_s(_asMap(b)['name'])),
                      subtitle: Text(_handle(_asMap(b))),
                      trailing: TextButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await _act('block_toggle', {
                            'user_id': _asMap(b)['id'],
                          });
                        },
                        child: const Text('Engeli kaldır'),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Future<void> _rulesDialog() => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: _surface,
      title: const Text('Topluluk kuralları'),
      content: const Text(
        'Herkese saygılı ol. Taciz, nefret söylemi, spam ve yasa dışı içerik '
        'yasaktır. Başkalarını rahatsız eden hesapları engelleyebilir ve '
        'bildirebilirsin.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Tamam'),
        ),
      ],
    ),
  );

  void _wireWallet(_H h) {
    final w = _qm('wallet');
    final coins = w['coins'] as num? ?? 0;
    final canClaim = w['can_claim'] == true;
    Future<void> claim() async {
      final r = await _act('coin_daily', const {});
      if (r == null) return;
    }

    h.list(
      '2:421',
      FigmaList(
        templates: const [1],
        from: 1,
        items: [
          FigmaItem(texts: [null, '${_coins(coins)} jeton']),
        ],
      ),
    );
    h.overrides['Jeton paketleri'] = 'Ücretsiz jeton';
    h.list(
      '2:2357',
      FigmaList(
        templates: const [0],
        from: 0,
        to: 5,
        items: [
          FigmaItem(
            texts: [
              'Günlük ücretsiz jeton',
              canClaim ? '+50 jeton' : 'Yarın tekrar',
            ],
            onTap: canClaim
                ? claim
                : () => _showNotice('Bugünkü jetonunu aldın.'),
          ),
        ],
      ),
    );
    h.list(
      '2:2389',
      FigmaList(
        templates: const [0],
        from: 0,
        empty: 'Henüz işlem yok.',
        items: [
          for (final i in _asList(w['items']))
            FigmaItem(
              texts: [
                _s(_asMap(i)['reason']),
                '${_ago(_asMap(i)['created_at'])} · '
                    '${(_asMap(i)['delta'] as num? ?? 0) >= 0 ? '+' : '−'}'
                    '${_coins((_asMap(i)['delta'] as num? ?? 0).abs())} jeton',
              ],
            ),
        ],
      ),
    );
    h.overrides['Jeton al'] = 'Günlük jetonu al';
    h.names['Ana eylem'] = canClaim
        ? claim
        : () => _showNotice('Bugünkü jetonunu aldın.');
  }

  void _wireCallPages(_H h) {
    switch (_asset) {
      case 's21':
        h.names['leave'] = _back;
        h.names['Yanıtla'] = () => context.pushReplacement('/call-voice');
      case 's22':
        h.names['Aramayı bitir'] = _back;
        h.names['video'] = () => context.pushReplacement('/call-video');
      case 's23':
        h.names['Aramayı bitir'] = _back;
    }
  }

  void _wireShorts(_H h) {
    h.labels['Takip et'] = () =>
        _showNotice('Kısa videolar henüz paylaşılamıyor.');
  }
}

/// Profildeki tek bir basarim rozeti. Kilitli rozet soluk gosterilir.
class _ProfileBadge extends StatelessWidget {
  const _ProfileBadge({
    required this.asset,
    required this.label,
    required this.earned,
  });

  final String asset;
  final String label;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: earned ? '$label kazanıldı' : '$label kilitli',
      child: Opacity(
        opacity: earned ? 1 : 0.34,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              Image.asset(
                'assets/ui/badges/$asset.png',
                width: 52,
                height: 52,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelSmall?.copyWith(
                  color: colors.textSecondary,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
