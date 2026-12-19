part of 'pages.dart';

FigmaNode? _findNode(FigmaNode? root, String id) {
  if (root == null) return null;
  if (root.id == id) return root;
  for (final c in root.children) {
    final found = _findNode(c, id);
    if (found != null) return found;
  }
  return null;
}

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
    final me = _qm('me');
    final prof = self ? me : _qm('profile_get', {'user_id': uid});
    final posts = _ql('posts_by', self ? const {} : {'user_id': uid});
    final name = _s(prof['name']);
    final extraPost = _findNode(_extra['s16'], '2:1232');
    final extraRoom = _findNode(_extra['s06'], '2:1611');

    h.list(
      '2:409',
      FigmaList(
        templates: const [0],
        from: 0,
        items: prof.isEmpty
            ? const []
            : [
                FigmaItem(
                  seed: name,
                  avatarUrl: _mediaUrl(_s(prof['avatar_media_id'])),
                  texts: [
                    name,
                    _handle(prof),
                    'SV. ${_s(prof['level'], '1')}',
                    _s(prof['bio']).isEmpty
                        ? 'Henüz bir açıklama yok.'
                        : _s(prof['bio']),
                    _coins(prof['posts'] as num? ?? 0),
                    'Gönderi',
                    _coins(prof['followers'] as num? ?? 0),
                    'Takipçi',
                    _coins(prof['following'] as num? ?? 0),
                    'Takip',
                  ],
                ),
              ],
      ),
    );
    final followed = prof['followed'] == true;
    h.list(
      '2:409',
      FigmaList(
        templates: const [1],
        from: 1,
        items: [
          FigmaItem(
            texts: self
                ? const ['Profili düzenle', 'Paylaş']
                : [followed ? 'Takibi bırak' : 'Takip et', 'Mesaj'],
            taps: self
                ? {
                    'Profili düzenle': () => _push('/profile-edit'),
                    'Paylaş': () => _copy(_share),
                  }
                : {
                    'Profili düzenle': () =>
                        _act('follow_toggle', {'user_id': uid}),
                    'Paylaş': () => _openDm(uid),
                  },
          ),
        ],
      ),
    );
    final myRooms = self ? _asList(me['rooms']) : const [];
    h.list(
      '2:409',
      FigmaList(
        templates: const [2],
        from: 2,
        items: [
          for (final r in myRooms.take(1))
            FigmaItem(
              seed: null,
              texts: [
                _s(_asMap(r)['title']),
                'Odan  ·  Seviye ${_level(_asMap(r)['level'] as num? ?? 1)}',
              ],
              onTap: () => _push('/room-manage?id=${_asMap(r)['id']}'),
            ),
        ],
      ),
    );
    h.list(
      '2:1493',
      FigmaList(
        templates: const [0, 1],
        from: 0,
        to: 3,
        items: _chips(
          const ['Gönderiler', 'Videolar', 'Odalar'],
          _profileTab,
          (l) => _set(() => _profileTab = l),
        ),
      ),
    );
    final extras = [?extraPost, ?extraRoom];
    final base = 5;
    if (_profileTab == 'Gönderiler') {
      h.list(
        '2:409',
        FigmaList(
          templates: [base],
          from: 4,
          extras: extras,
          empty: 'Henüz gönderi yok.',
          items: extraPost == null
              ? const []
              : [
                  for (final p in posts)
                    FigmaItem(
                      dropMedia: true,
                      seed: _s(_asMap(_asMap(p)['author'])['name']),
                      texts: [
                        _s(_asMap(_asMap(p)['author'])['name']),
                        '${_handle(_asMap(_asMap(p)['author']))}  ·  ${_ago(_asMap(p)['created_at'])}',
                        _s(_asMap(p)['body']),
                      ],
                      onTap: () => _push('/post?id=${_asMap(p)['id']}'),
                    ),
                ],
        ),
      );
    } else if (_profileTab == 'Odalar' && self && extraRoom != null) {
      h.list(
        '2:409',
        FigmaList(
          templates: [base + 1],
          from: 4,
          extras: extras,
          empty: 'Henüz odan yok.',
          items: [
            for (final r in myRooms)
              FigmaItem(
                texts: [
                  _s(_asMap(r)['title']),
                  'Seviye ${_level(_asMap(r)['level'] as num? ?? 1)}',
                  '',
                ],
                onTap: () => _push('/room-manage?id=${_asMap(r)['id']}'),
              ),
          ],
        ),
      );
    } else {
      h.list(
        '2:409',
        FigmaList(
          templates: const [4],
          from: 4,
          empty: _profileTab == 'Videolar'
              ? 'Henüz video yok.'
              : 'Oda listesi yalnızca sahibine görünür.',
          items: const [],
        ),
      );
    }
  }

  Widget _ownProfileFooter() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
    child: Center(
      child: TextButton.icon(
        onPressed: _managePostsSheet,
        icon: const Icon(Icons.tune_rounded, size: 18),
        label: const Text('Gönderileri yönet'),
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

  Widget _otherProfileFooter() {
    final uid = _params['u']!;
    final prof = _qm('profile_get', {'user_id': uid});
    final blocked = prof['blocked'] == true;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          TextButton(
            onPressed: () => _push(
              '/gifts?to=$uid&name=${Uri.encodeComponent(_s(prof['name']))}',
            ),
            child: const Text('Hediye gönder', style: TextStyle(color: _lime)),
          ),
          TextButton(
            onPressed: () async {
              final r = await _act('block_toggle', {'user_id': uid});
              if (r is Map && r['blocked'] == true) _showNotice('Engellendi.');
            },
            child: Text(
              blocked ? 'Engeli kaldır' : 'Engelle',
              style: const TextStyle(color: _pink),
            ),
          ),
          TextButton(
            onPressed: () => _push('/safety?u=$uid&kind=user'),
            child: const Text('Şikâyet et', style: TextStyle(color: _pink)),
          ),
          TextButton(onPressed: _back, child: const Text('Geri')),
        ],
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
            onTap: canClaim ? claim : () => _showNotice('Bugünkü jetonunu aldın.'),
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
    h.labels['Takip et'] = () => _showNotice('Kısa videolar henüz paylaşılamıyor.');
  }
}
