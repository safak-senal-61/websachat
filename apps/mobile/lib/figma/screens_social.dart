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
    return FigmaItem(
      dropMedia: true,
      seed: _s(a['name']),
      texts: [
        _s(a['name']),
        '${_handle(a)}  ·  ${_ago(p['created_at'])}',
        _s(p['body']),
        '${p['likes'] ?? 0}',
        '${p['comments'] ?? 0}',
        'Paylaş',
      ],
      taps: {
        '248': () => _act('post_like', {'post_id': id}),
        '32': () => open ? _push('/post?id=$id') : null,
        'Paylaş': () => _copy('$_share?p=$id', 'Bağlantı kopyalandı.'),
      },
      onTap: open ? () => _push('/post?id=$id') : null,
    );
  }

  // ---- s16 feed ------------------------------------------------------------------

  void _wireFeed(_H h) {
    final posts = [
      for (final p in _ql('feed', {'mode': _feedMode})) _asMap(p),
    ];
    h.list(
      '2:1187',
      FigmaList(
        templates: const [0, 1],
        from: 0,
        to: 2,
        items: _chips(
          const ['Takip ettiklerin', 'Senin için'],
          _feedMode == 'following' ? 'Takip ettiklerin' : 'Senin için',
          (l) => _set(
            () => _feedMode = l == 'Takip ettiklerin' ? 'following' : 'foryou',
          ),
        ),
      ),
    );
    final people = [for (final p in _ql('people', const {}).take(6)) _asMap(p)];
    h.list(
      '2:1192',
      FigmaList(
        templates: const [1],
        from: 1,
        to: 4,
        scroll: true,
        items: [
          for (final p in people)
            FigmaItem(
              seed: _s(p['name']),
              texts: [_first(_s(p['name']))],
              onTap: () => _push('/profile?u=${p['id']}'),
            ),
        ],
      ),
    );
    h.labels['Hikâyen'] = () => _push('/post-new');
    h.list(
      '2:373',
      FigmaList(
        templates: const [3],
        from: 3,
        to: 5,
        empty: _feedMode == 'following'
            ? 'Takip ettiklerinden henüz gönderi yok.'
            : 'Henüz gönderi yok. İlkini sen paylaş.',
        items: [for (final p in posts) _postItem(p)],
      ),
    );
    h.names['plus'] = () => _push('/post-new');
  }

  // ---- s17 new post -----------------------------------------------------------------

  String _photoMimeType(XFile file) {
    final type = file.mimeType?.trim().toLowerCase();
    if (type != null && type.startsWith('image/')) return type;
    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.heic') || name.endsWith('.heif')) return 'image/heic';
    if (name.endsWith('.avif')) return 'image/avif';
    return 'image/jpeg';
  }

  Future<void> _pickPostPhoto() async {
    if (_postMediaBusy || _postMediaId != null) {
      if (_postMediaId != null) _snack('Fotoğraf zaten eklendi.');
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
    setState(() => _postMediaBusy = true);
    _snack('Fotoğraf yükleniyor…');
    try {
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        throw const ApiException(422, 'empty_photo', 'Seçilen fotoğraf boş.');
      }
      final mediaId = await ref
          .read(mediaUploaderProvider)
          .uploadPhoto(bytes: bytes, mimeType: _photoMimeType(picked));
      if (!mounted) return;
      setState(() => _postMediaId = mediaId);
      _snack('Fotoğraf eklendi.');
    } on Object catch (e) {
      _showNotice(e);
    } finally {
      if (mounted) setState(() => _postMediaBusy = false);
    }
  }

  void _wirePostNew(_H h) {
    final me = _qm('me');
    h.overrides['Duru Yılmaz'] = _s(me['name'], 'Sen');
    h.overrides['@duru'] = me.isEmpty ? '' : _handle(me);
    h.inputs['Şehir uyurken ışıklar başka güzel.'] = FigmaInput(
      _compose,
      maxLines: 6,
    );
    h.hide.addAll(['2:1253', '2:1254']);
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
      if (_postMediaId != null) args['media_ids'] = [_postMediaId];
      final r = await _act('post_create', args, 'Gönderin paylaşıldı.');
      if (r != null && mounted) {
        setState(() => _postMediaId = null);
        context.go('/feed');
      }
    };
  }

  // ---- s18 post ---------------------------------------------------------------------------

  void _wirePost(_H h) {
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
      backgroundColor: _surface,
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
              texts: [_s(m['body']), _clock(m['created_at'])],
            ),
        ],
      ),
    );
    Future<void> send() async {
      final text = _chat.text.trim();
      if (text.isEmpty || cid == null) return;
      _chat.clear();
      await _act('dm_send', {'conversation_id': cid, 'body': text});
    }

    h.inputs['Mesaj yaz…'] = FigmaInput(_chat, onSubmit: send);
    h.names['Gönder'] = send;
    h.names['back'] = () => context.go('/messages');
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
    const room = {'gift', 'room'};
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
      switch (_s(i['kind'])) {
        case 'follow' || 'friend':
          if (ref0.isNotEmpty) _push('/profile?u=$ref0');
        case 'like' || 'comment':
          if (ref0.isNotEmpty) _push('/post?id=$ref0');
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
    h.labels['Bugün|Tümünü okundu işaretle'] = () => _act(
      'notifications_read',
      const {},
      'Hepsi okundu olarak işaretlendi.',
    );
    h.labels['Tümünü okundu işaretle'] = () => _act(
      'notifications_read',
      const {},
      'Hepsi okundu olarak işaretlendi.',
    );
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
                variant: 1,
                texts: [
                  _s(p['name']),
                  _handle(p),
                  _friendTab == 'Önerilen' ? 'Ekle' : 'Kabul et',
                ],
                onTap: () => _push('/profile?u=${p['id']}'),
                taps: {
                  'Kabul et': () => _friendTab == 'Önerilen'
                      ? _act('friend_request', {
                          'user_id': p['id'],
                        }, 'İstek gönderildi.')
                      : _act('friend_respond', {
                          'user_id': p['id'],
                          'accept': true,
                        }, 'Arkadaş eklendi.'),
                },
              ),
        ],
      ),
    );
    h.labels['Davet bağlantısını paylaş'] = () =>
        _copy(_share, 'Davet bağlantısı kopyalandı.');
  }
}
