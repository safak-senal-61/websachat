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
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 72),
        child: Center(child: CircularProgressIndicator()),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _profileHeader(
            prof: prof,
            name: name,
            handle: handle,
            level: level,
            online: online,
            bio: bio,
          ),
          const SizedBox(height: 16),
          _profileStatsCard(prof),
          const SizedBox(height: 14),
          _profileActions(
            self: self,
            uid: uid,
            prof: prof,
            followed: followed,
            blocked: blocked,
            hasPosts: posts.isNotEmpty,
          ),
          if (_asList(giftCollection['items']).isNotEmpty) ...[
            const SizedBox(height: 14),
            _profileGiftCollection(
              self: self,
              uid: uid,
              name: name,
              collection: giftCollection,
            ),
          ],
          if (self && xp != null) ...[
            const SizedBox(height: 14),
            _profileLevelCard(level, xp),
          ],
          if (interests.isNotEmpty) ...[
            const SizedBox(height: 14),
            _profileInterests(interests),
          ],
          if (rooms.isNotEmpty) ...[
            const SizedBox(height: 14),
            _profileRoomCard(rooms.first),
          ],
          const SizedBox(height: 22),
          _profileTabs(),
          const SizedBox(height: 14),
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
                    leading: const Icon(Icons.graphic_eq_rounded, color: _lime),
                    title: Text(_s(room['title'], 'Oda')),
                    subtitle: Text(
                      'Seviye ${_level(room['level'] as num? ?? 1)}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _push('/room-manage?id=${_asMap(room)['id']}'),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _profileGiftCollection({
    required bool self,
    required String? uid,
    required String name,
    required Map<String, dynamic> collection,
  }) {
    final items = [
      for (final item in _asList(collection['items'])) _asMap(item),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final unique = _s(collection['total_unique'], '${items.length}');
    final total = _s(collection['total_received'], '${items.length}');
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
      decoration: BoxDecoration(
        color: const Color(0xFF211E2D),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: .07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.gift, color: _pink, size: 19),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hediye koleksiyonu',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$unique farklı · $total hediye',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .5),
                        fontSize: 11.5,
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
          const SizedBox(height: 8),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length > 8 ? 8 : items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final item = items[index];
                final asset = _s(item['asset']);
                final count = item['count'] as num? ?? 1;
                return Container(
                  width: 76,
                  padding: const EdgeInsets.fromLTRB(6, 5, 6, 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .035),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .06),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: asset.isEmpty
                            ? const Icon(
                                Icons.card_giftcard_rounded,
                                color: _pink,
                                size: 28,
                              )
                            : Image.asset(
                                asset,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.card_giftcard_rounded,
                                  color: _pink,
                                  size: 28,
                                ),
                              ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '×${_coins(count)}',
                        style: const TextStyle(
                          color: _lime,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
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
    final image = _avatarImage(mediaId);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [_lime, _pink, _lime.withValues(alpha: .35)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipOval(
        child: image == null
            ? ColoredBox(
                color: const Color(0xFF2A253B),
                child: Center(
                  child: Text(
                    _first(name).isEmpty ? '?' : _first(name)[0].toUpperCase(),
                    style: const TextStyle(
                      color: _lime,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              )
            : Image(
                image: image,
                width: size,
                height: size,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: const Color(0xFF2A253B),
                  child: Center(
                    child: Text(
                      _first(name).isEmpty
                          ? '?'
                          : _first(name)[0].toUpperCase(),
                      style: const TextStyle(
                        color: _lime,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  static const _coverPalettes = <List<Color>>[
    [Color(0xFF2B1B54), Color(0xFFB4457A), Color(0xFFFF9A62)],
    [Color(0xFF12304D), Color(0xFF3F6BFF), Color(0xFF7CF0D0)],
    [Color(0xFF3A1747), Color(0xFF8E3DFF), Color(0xFFFF6FB5)],
    [Color(0xFF1F2F1A), Color(0xFF4C9F5A), Color(0xFFD8FF76)],
    [Color(0xFF3B1F12), Color(0xFFD9573F), Color(0xFFFFC46B)],
  ];

  Widget _profileHeader({
    required Map<String, dynamic> prof,
    required String name,
    required String handle,
    required int level,
    required bool online,
    required String bio,
  }) {
    final pal =
        _coverPalettes[_s(prof['id']).hashCode.abs() % _coverPalettes.length];
    final verified = prof['verified'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 132,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: pal,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Stack(
                  children: [
                    Positioned(
                      right: -30,
                      top: -40,
                      child: Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.white.withValues(alpha: .22),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: -20,
                      bottom: -50,
                      child: Container(
                        width: 190,
                        height: 130,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              pal[2].withValues(alpha: .35),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              const Color(0xFF15131D).withValues(alpha: .55),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 14,
              bottom: -48,
              child: Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF15131D),
                    ),
                    child: _profileAvatar(prof['avatar_media_id'], name, 96),
                  ),
                  if (online)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: _lime,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF15131D),
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 56),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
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
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.4,
                      ),
                    ),
                  ),
                  if (verified) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      LucideIcons.badgeCheck,
                      size: 20,
                      color: Color(0xFF8E7BFF),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      handle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .6),
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _lime.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'SV. $level',
                      style: const TextStyle(
                        color: _lime,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              if (bio.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .06),
                    ),
                  ),
                  child: Text(
                    bio,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .82),
                      height: 1.35,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _profileStatsCard(Map<String, dynamic> prof) {
    Widget divider() => Container(
      width: 1,
      height: 32,
      color: Colors.white.withValues(alpha: .08),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: .06)),
      ),
      child: Row(
        children: [
          _statCell(
            LucideIcons.send,
            _lime,
            _coins(prof['posts'] as num? ?? 0),
            'Gönderi',
            null,
          ),
          divider(),
          _statCell(
            LucideIcons.users,
            const Color(0xFFB69CFF),
            _coins(prof['followers'] as num? ?? 0),
            'Takipçi',
            () => _openFollowList(prof, 'followers'),
          ),
          divider(),
          _statCell(
            LucideIcons.heart,
            _pink,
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
    Color color,
    String value,
    String label,
    VoidCallback? onTap,
  ) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: .14),
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.white.withValues(alpha: .5),
                    ),
                  ),
                ],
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
    final into = xp % 100;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .06)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                colors: [Color(0xFF8E7BFF), Color(0xFFFF6FB5)],
              ),
            ),
            child: const Icon(
              LucideIcons.trophy,
              color: Colors.white,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'SV. $level',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _levelTitle(level),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .6),
                        fontSize: 12.5,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$into / 100 XP',
                      style: const TextStyle(
                        color: _lime,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: into / 100,
                    minHeight: 7,
                    color: _lime,
                    backgroundColor: Colors.white.withValues(alpha: .08),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileInterests(List<String> interests) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: .06)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(LucideIcons.sparkles, size: 18, color: Color(0xFFFFC857)),
            SizedBox(width: 8),
            Text(
              'İlgi Alanlarım',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final i in interests)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .06),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(i, style: const TextStyle(fontSize: 12.5)),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _squareButton(IconData icon, {VoidCallback? onTap}) => Material(
    color: _surface,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: .07)),
        ),
        child: Icon(icon, size: 20),
      ),
    ),
  );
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
    final name = Uri.encodeComponent(_s(prof['name'], 'Profil'));
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    if (self) {
      return Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _push('/profile-edit'),
              icon: const Icon(LucideIcons.pencil, size: 18),
              label: const Text(
                'Profili düzenle',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _lime,
                foregroundColor: const Color(0xFF15131D),
                minimumSize: const Size(0, 50),
                shape: shape,
              ),
            ),
          ),
          const SizedBox(width: 10),
          _squareButton(
            LucideIcons.share2,
            onTap: () {
              final me = _s(_qm('me')['id']);
              _copy(me.isEmpty ? _share : _profileLink(me));
            },
          ),
          const SizedBox(width: 10),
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
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: FilledButton.icon(
            onPressed: () => _act('follow_toggle', {'user_id': uid}),
            icon: Icon(
              followed ? LucideIcons.userCheck : LucideIcons.userPlus,
              size: 18,
            ),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                followed ? 'Takipte' : 'Takip et',
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: followed ? const Color(0xFF2A253B) : _lime,
              foregroundColor: followed
                  ? Colors.white
                  : const Color(0xFF15131D),
              minimumSize: const Size(0, 50),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: shape,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 4,
          child: OutlinedButton.icon(
            onPressed: () => _openDm(uid!),
            icon: const Icon(LucideIcons.messageCircle, size: 18),
            label: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Mesaj', maxLines: 1, softWrap: false),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 50),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: shape,
            ),
          ),
        ),
        const SizedBox(width: 10),
        _squareButton(
          LucideIcons.gift,
          onTap: () => _push('/gifts?to=$uid&name=$name'),
        ),
        const SizedBox(width: 10),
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

  Widget _profileRoomCard(Map<String, dynamic> room) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: () => _push('/room-manage?id=${room['id']}'),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF211E2D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: .06)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                colors: [
                  _pink.withValues(alpha: .85),
                  _lime.withValues(alpha: .7),
                ],
              ),
            ),
            child: const Icon(Icons.graphic_eq_rounded, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _s(room['title'], 'Oda'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Odan  ·  Seviye ${_level(room['level'] as num? ?? 1)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .55),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, size: 19),
        ],
      ),
    ),
  );

  Widget _profileTabs() {
    const tabs = <(String, IconData)>[
      ('Gönderiler', LucideIcons.layoutGrid),
      ('Videolar', LucideIcons.play),
      ('Odalar', LucideIcons.headphones),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: .05)),
      ),
      child: Row(
        children: [
          for (final (tab, icon) in tabs)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _set(() => _profileTab = tab),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _profileTab == tab ? _lime : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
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
                              ? const Color(0xFF15131D)
                              : Colors.white.withValues(alpha: .62),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tab,
                          style: TextStyle(
                            color: _profileTab == tab
                                ? const Color(0xFF15131D)
                                : Colors.white.withValues(alpha: .62),
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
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
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Center(
      child: Text(
        message,
        style: TextStyle(color: Colors.white.withValues(alpha: .5)),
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
      crossAxisSpacing: 3,
      mainAxisSpacing: 3,
      childAspectRatio: 1,
    ),
    itemBuilder: (_, index) {
      final post = posts[index];
      final media = _asList(post['media']);
      final mediaId = media.isEmpty ? '' : _s(_asMap(media.first)['id']);
      final url = mediaId.isEmpty ? null : _mediaUrl(mediaId);
      final body = _s(post['body']).trim();
      return InkWell(
        onTap: () => _push('/post?id=${post['id']}'),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: url != null
              ? mediaImage(
                  url,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => _profileTextTile(body),
                )
              : _profileTextTile(body),
        ),
      );
    },
  );

  Widget _profileTextTile(String body) => Container(
    padding: const EdgeInsets.all(8),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF312B48), Color(0xFF211E2D)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Center(
      child: Text(
        body.isEmpty ? 'Gönderi' : body,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 11.5, height: 1.25),
      ),
    ),
  );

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
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Sil',
                            onPressed: () {
                              Navigator.pop(ctx);
                              _deletePost(p);
                            },
                            icon: const Icon(Icons.delete_outline),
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
