part of 'pages.dart';

extension _RoomScreens on _DesignPageState {
  String? get _roomId => _params['id'];

  Map<String, dynamic> _poll() => _qm('room_poll', {'room_id': _roomId});

  Future<void> _leaveRoomUi() async {
    if (_leaving) return;
    _leaving = true;
    final ctrl = ref.read(callControllerProvider.notifier);
    final st = ref.read(callControllerProvider);
    try {
      if (st.isHost && _roomId != null) {
        await _api.call('room_close', {'room_id': _roomId});
      } else if (_roomId != null) {
        // Leave this specific room; without the id the server cannot clear the
        // membership and the user stays visible/listable after leaving.
        await _api.call('room_leave', {'room_id': _roomId});
      }
    } on Object {
      // The room may already be closed.
    }
    await ctrl.end();
    ctrl.reset();
    ref.invalidate(appQueryProvider);
    if (mounted) context.go(_asset == 's12' ? '/live' : '/rooms');
  }

  void _watchClosed(Map<String, dynamic> poll) {
    final room = _asMap(poll['room']);
    if (room['status'] == 'closed' && !_leaving) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || _leaving) return;
        _showNotice('Oda kapatıldı.');
        _leaving = true;
        final ctrl = ref.read(callControllerProvider.notifier);
        await ctrl.end();
        ctrl.reset();
        if (mounted) context.go(_asset == 's12' ? '/live' : '/rooms');
      });
    }
  }

  Future<void> _sendRoomMessage() async {
    final text = _chat.text.trim();
    if (text.isEmpty || _roomId == null) return;
    _chat.clear();
    await _act('room_message', {'room_id': _roomId, 'body': text});
  }

  void _openGift(Map<String, dynamic> room) {
    final owner = _asMap(room['owner']);
    _push(
      '/gifts?to=${owner['id']}&room=$_roomId&context=room&name=${Uri.encodeComponent(_s(owner['name']))}',
    );
  }

  Future<void> _memberSheet(Map<String, dynamic> m) async {
    final user = _asMap(m['user']);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(_s(user['name'])),
              subtitle: Text(_handle(user)),
            ),
            for (final entry in const {
              'speaker': 'Sahneye al',
              'listener': 'Dinleyiciye indir',
            }.entries)
              if (m['role'] != entry.key)
                ListTile(
                  title: Text(entry.value),
                  onTap: () {
                    Navigator.pop(ctx);
                    _act('room_role', {
                      'room_id': _roomId,
                      'user_id': user['id'],
                      'role': entry.key,
                    });
                  },
                ),
            ListTile(
              title: const Text('Odadan çıkar'),
              textColor: Theme.of(ctx).colorScheme.error,
              onTap: () {
                Navigator.pop(ctx);
                _act('room_kick', {
                  'room_id': _roomId,
                  'user_id': user['id'],
                });
              },
            ),
            ListTile(
              title: const Text('Profili aç'),
              onTap: () {
                Navigator.pop(ctx);
                _push('/profile?u=${user['id']}');
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---- s07 voice room ---------------------------------------------------------

  void _wireRoomView(_H h) {
    final poll = _poll();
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
    final owner = _asMap(room['owner']);
    final gameState = ref.watch(partyGameProvider);
    final reactionBadge = gameState.recentReactions.isEmpty
        ? ''
        : '  ${gameState.recentReactions.last.emoji}';
    final gameBadge = gameState.activeGame == null
        ? ''
        : ' · 🎮 ${gameState.activeGame!.title}';
    h.overrides.addAll({
      'SESLİ ODA / #027': 'SESLİ ODA$gameBadge',
      'Gece Frekansı': _s(room['title'], 'Oda'),
      'Duru Yılmaz’ın odası · 128 dinleyici':
          '${_s(owner['name'])}’in odası · ${room['listeners'] ?? 0} dinleyici$reactionBadge',
      'SEVİYE 07': 'SEVİYE ${_level(room['level'] as num? ?? 1)}',
      'Müzik ve sohbet': _s(room['category'], 'Sohbet'),
      '4 KONUŞMACI': '${stage.length} KONUŞMACI',
      'Mikrofon kapalı':
          ref.read(callControllerProvider.notifier).engine?.state.value.micOn ==
              true
          ? 'Mikrofon açık'
          : 'Mikrofon kapalı',
    });
    final localSpeaking = mediaState?.localSpeaking == true;
    final remoteSpeaking =
        mediaState?.peers.any((p) => p.isSpeaking) == true;
    FigmaItem seat(Map<String, dynamic> m) {
      final user = _asMap(m['user']);
      final role = _s(m['role']);
      final isMe = _s(user['id']) == myId;
      final speaking =
          (isMe && localSpeaking) || (!isMe && role != 'listener' && remoteSpeaking);
      return FigmaItem(
        seed: _s(user['name']),
        avatarUrl: _mediaUrl(_s(user['avatar_media_id'])),
        variant: role == 'host' ? 0 : (role == 'speaker' ? 1 : 2),
        texts: [
          _first(_s(user['name'])),
          speaking
              ? 'Konuşuyor'
              : role == 'host'
              ? 'Sunucu'
              : (role == 'speaker'
                    ? 'Konuşmacı'
                    : (m['hand'] == true ? 'El kaldırdı' : 'Dinleyici')),
        ],
        onTap: iAmHost && user['id'] != _qm('me')['id']
            ? () => _memberSheet(m)
            : () => _push('/profile?u=${user['id']}'),
      );
    }

    h.list(
      '2:1652',
      FigmaList(
        templates: const [0, 1, 2],
        from: 0,
        to: 4,
        scroll: true,
        items: [
          for (final m in stage) seat(m),
          for (final m in members)
            if (m['role'] == 'listener') seat(m),
        ],
      ),
    );
    h.list(
      '2:1694',
      FigmaList(
        templates: const [1],
        from: 1,
        to: 4,
        empty: 'Henüz mesaj yok. İlk mesajı sen yaz.',
        items: [
          for (final m in messages.reversed.take(6).toList().reversed)
            FigmaItem(
              seed: m['system'] == true ? null : _s(_asMap(m['user'])['name']),
              avatarUrl: m['system'] == true
                  ? null
                  : _mediaUrl(_s(_asMap(m['user'])['avatar_media_id'])),
              texts: [
                m['system'] == true
                    ? 'Oda'
                    : _first(_s(_asMap(m['user'])['name'])),
                _s(m['body']),
              ],
            ),
        ],
      ),
    );
    h.inputs['Sohbete bir şey yaz…'] = FigmaInput(
      _chat,
      onSubmit: _sendRoomMessage,
    );
    h.ids['2:1721'] = _sendRoomMessage;
    h.ids['2:1718'] = () => _openGift(room);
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
      // The server only accepts raise-hand from active listeners; asking as
      // host/speaker used to surface the misleading "Odada değilsin." error.
      if (myRole != 'listener') {
        _showNotice(
          myRole == null ? 'Önce odaya katılmalısın.' : 'Zaten sahnedesin.',
        );
        return;
      }
      _act('room_hand', {'room_id': _roomId});
    }
    h.labels['Mikrofon kapalı'] = mic;
    h.labels['Mikrofon açık'] = mic;
    h.labels['El kaldır'] = hand;
    h.names['mic'] = mic;
    h.names['gift'] = () => _openGift(room);
    h.names['Söz iste'] = hand;
    h.names['back'] = _leaveRoomUi;
    h.names['Odadan ayrıl'] = _leaveRoomUi;
    h.names['more'] = () {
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
                leading: const Icon(Icons.sports_esports_rounded),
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
                      ? Icons.hearing_outlined
                      : Icons.volume_up_outlined,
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
                leading: Icon(iAmHost ? Icons.tune_rounded : Icons.star_outline),
                title: Text(iAmHost ? 'Oda Yönetimi' : 'Oda Seviyesi'),
                onTap: () {
                  Navigator.pop(ctx);
                  _push(
                    iAmHost ? '/room-manage?id=$_roomId' : '/room-level?id=$_roomId',
                  );
                },
              ),
            ],
          ),
        ),
      );
    };
  }

  // ---- s08 new voice room ------------------------------------------------------

  static const _roomCategories = ['Müzik', 'Sohbet', 'Oyun'];

  void _wireRoomNew(_H h) {
    h.inputs['Gece Frekansı'] = FigmaInput(_title);
    h.inputs['Geceye müzik ve bol sohbetle devam.'] = FigmaInput(_desc);
    h.list(
      '2:1740',
      FigmaList(
        templates: const [0, 1],
        from: 0,
        to: 3,
        items: _chips(
          _roomCategories,
          _roomCategories.contains(_category) ? _category : 'Sohbet',
          (l) => _set(() => _category = l),
        ),
      ),
    );
    h.overrides['8 KİŞİ'] = '$_capacity KİŞİ';
    h.overrides['HERKESE AÇIK'] = _public ? 'HERKESE AÇIK' : 'GİZLİ';
    h.overrides['AÇIK'] = _chatOpen ? 'AÇIK' : 'KAPALI';
    h.ids['2:1748'] = () => _set(() {
      const caps = [4, 8, 12, 20];
      _capacity = caps[(caps.indexOf(_capacity) + 1) % caps.length];
    });
    h.ids['2:1757'] = () => _set(() => _public = !_public);
    h.ids['2:1766'] = () => _set(() => _chatOpen = !_chatOpen);
    h.names['Ana eylem'] = () => _createRoom('voice');
  }

  Future<void> _createRoom(String kind) async {
    if (_busy) return;
    final title = _title.text.trim();
    if (title.length < 2) {
      _showNotice('Önce bir ad yaz.');
      return;
    }
    _set(() => _busy = true);
    try {
      final ctrl = ref.read(callControllerProvider.notifier);
      if (ref.read(callControllerProvider).room != null) {
        await ctrl.end();
        ctrl.reset();
      }
      await ctrl.host(kind == 'live' ? CallMode.broadcast : CallMode.voice);
      final st = ref.read(callControllerProvider);
      final text = failureText(st.failure);
      if (text != null || st.room == null) {
        _showNotice(text ?? 'Oda açılamadı.');
        ctrl.reset();
        return;
      }
      final created = await _act('room_create', {
        'kind': kind,
        'title': title,
        'description': _desc.text.trim(),
        'category': _category,
        'capacity': _capacity,
        'chat_open': _chatOpen,
        'is_public': _public,
        'channel': st.room!.value,
      });
      if (created == null) {
        await ctrl.end();
        ctrl.reset();
        return;
      }
      if (kind == 'live') {
        final eng = ctrl.engine;
        if (!_micPref) await eng?.setMic(false);
        if (!_camPref) await eng?.setCamera(false);
      }
      final id = _asMap(created)['id'] ?? _asMap(_asMap(created)['room'])['id'];
      if (!mounted) return;
      context.pushReplacement(
        kind == 'live' ? '/live-watch?id=$id' : '/room-view?id=$id',
      );
    } finally {
      if (mounted) _set(() => _busy = false);
    }
  }

  // ---- s09 manage ----------------------------------------------------------------

  void _wireRoomManage(_H h) {
    final poll = _poll();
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
    h.overrides.addAll({
      'GECE FREKANSI / SUNUCU': '${_s(room['title']).toUpperCase()} / SUNUCU',
      'Duru Yılmaz': _s(owner['name']),
      '@duru  •  Oda sahibi': '${_handle(owner)}  •  Oda sahibi',
      'SEVİYE 07': 'SEVİYE ${_level(room['level'] as num? ?? 1)}',
      '128 dinleyici · 4 konuşmacı':
          '${room['listeners'] ?? 0} dinleyici · $speakers konuşmacı',
      '2 YENİ': '${hands.length} YENİ',
      'Yavaş mod ve mesaj izinleri': room['chat_open'] == false
          ? 'Sohbet kapalı'
          : 'Sohbet açık',
      'Odayı kimlerin bulabileceğini düzenle': room['is_public'] == false
          ? 'Gizli oda'
          : 'Herkese açık',
    });
    h.ids['2:1791'] = () => _membersSheet(members);
    h.ids['2:1801'] = () => _membersSheet(hands, title: 'Sahne istekleri');
    h.ids['2:1820'] = () => _membersSheet(members, title: 'Moderatörler');
    h.ids['2:1810'] = () => _act('room_update', {
      'room_id': _roomId,
      'chat_open': room['chat_open'] == false,
    });
    h.ids['2:1830'] = () => _act('room_update', {
      'room_id': _roomId,
      'is_public': room['is_public'] == false,
    });
    h.labels['Odayı kapat'] = () async {
      final ok = await _act('room_close', {
        'room_id': _roomId,
      });
      if (ok == null) return;
      final ctrl = ref.read(callControllerProvider.notifier);
      await ctrl.end();
      ctrl.reset();
      if (mounted) context.go('/rooms');
    };
    h.names['back'] = _back;
  }

  Future<void> _membersSheet(
    List<Map<String, dynamic>> list, {
    String title = 'Katılımcılar',
  }) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: _surface,
    builder: (ctx) => SafeArea(
      child: list.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Kimse yok.'),
            )
          : ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(title, style: const TextStyle(fontSize: 18)),
                ),
                for (final m in list)
                  ListTile(
                    title: Text(_s(_asMap(m['user'])['name'])),
                    subtitle: Text(_s(m['role'])),
                    onTap: () {
                      Navigator.pop(ctx);
                      if (m['role'] != 'host') _memberSheet(m);
                    },
                  ),
              ],
            ),
    ),
  );

  // ---- s10 level --------------------------------------------------------------------

  void _wireRoomLevel(_H h) {
    final l = _qm('room_level', {'room_id': _roomId});
    final room = _asMap(l['room']);
    final level = l['level'] as num? ?? 1;
    final xp = l['xp'] as num? ?? 0;
    final minutes = l['minutes'] as num? ?? 0;
    h.overrides.addAll({
      'GECE FREKANSI / GELİŞİM': '${_s(room['title']).toUpperCase()} / GELİŞİM',
      '07': _level(level),
      'Sonraki: Seviye 08': 'Sonraki: Seviye ${_level(level + 1)}',
      '2.480 / 3.000 XP': '$xp / 100 XP',
      '18 / 30 dakika tamamlandı': '$minutes / 30 dakika tamamlandı',
    });
    h.names['Ana eylem'] = _back;
  }

  // ---- s12 live watch -----------------------------------------------------------------

  void _wireLiveWatch(_H h) {
    final poll = _poll();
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
    h.list(
      '2:357',
      FigmaList(
        templates: const [0],
        from: 0,
        items: [
          FigmaItem(
            seed: _s(owner['name']),
            avatarUrl: _mediaUrl(_s(owner['avatar_media_id'])),
            texts: [
              _s(owner['name']),
              '${_handle(owner)} · ${_s(room['title'])}',
              call.isHost ? 'Sen' : (followed ? 'Takipte' : 'Takip et'),
            ],
            taps: {
              'Takip et': () {
                if (!call.isHost) {
                  _act('follow_toggle', {'user_id': owner['id']});
                }
              },
            },
          ),
        ],
      ),
    );
    h.list(
      '2:357',
      FigmaList(
        templates: const [1],
        from: 1,
        items: [
          FigmaItem(
            texts: [
              'CANLI  •  ${room['listeners'] ?? 0}',
              _s(room['title']),
              '${_s(room['category']).toUpperCase()}  /  ${_owner(room).toUpperCase()}',
            ],
          ),
        ],
      ),
    );
    h.replace['2:1947'] = (n) => SizedBox(
      width: 350,
      height: 273,
      child: liveVideo() ?? const SizedBox.shrink(),
    );
    h.overrides['842 İZLİYOR'] = '${room['listeners'] ?? 0} İZLİYOR';
    h.list(
      '2:1953',
      FigmaList(
        templates: const [2],
        from: 2,
        to: 5,
        empty: 'Henüz mesaj yok.',
        items: [
          for (final m in messages.reversed.take(5).toList().reversed)
            FigmaItem(
              seed: m['system'] == true ? null : _s(_asMap(m['user'])['name']),
              avatarUrl: m['system'] == true
                  ? null
                  : _mediaUrl(_s(_asMap(m['user'])['avatar_media_id'])),
              texts: [
                m['system'] == true
                    ? 'Yayın'
                    : _first(_s(_asMap(m['user'])['name'])),
                _s(m['body']),
              ],
            ),
        ],
      ),
    );
    h.inputs['Yayına mesaj yaz…'] = FigmaInput(
      _chat,
      onSubmit: _sendRoomMessage,
    );
    h.names['send'] = _sendRoomMessage;
    h.names['gift'] = () => _openGift(room);
    h.names['back'] = _leaveRoomUi;
    h.names['share'] = () => _copy(_share);
  }

  /// Video surface for the live page (host preview or first remote stream).
  Widget? liveVideo() {
    final engine = ref.read(callControllerProvider.notifier).engine;
    if (engine == null) return null;
    final st = ref.read(callControllerProvider);
    return ValueListenableBuilder<MediaState>(
      valueListenable: engine.state,
      builder: (_, media, _) {
        if (st.isHost) return engine.localView();
        if (media.peers.isEmpty) {
          return const Center(child: Text('Yayıncı bekleniyor…'));
        }
        return engine.remoteView(media.peers.first);
      },
    );
  }

  // ---- s13 live setup --------------------------------------------------------------------

  void _wireLiveNew(_H h) {
    h.inputs['Stüdyo Gece'] = FigmaInput(_title);
    const cats = ['Müzik', 'Sohbet', 'Oyun'];
    h.overrides['Müzik'] = _category == 'Sohbet' || cats.contains(_category)
        ? _category
        : 'Müzik';
    h.labels['Kategori|Müzik'] = () => _set(() {
      final c = cats.contains(_category) ? _category : 'Müzik';
      _category = cats[(cats.indexOf(c) + 1) % cats.length];
    });
    h.overrides['Mikrofon açık'] = _micPref
        ? 'Mikrofon açık'
        : 'Mikrofon kapalı';
    h.overrides['Kamera açık'] = _camPref ? 'Kamera açık' : 'Kamera kapalı';
    h.labels['Mikrofon açık'] = () => _set(() => _micPref = !_micPref);
    h.labels['Kamera açık'] = () => _set(() => _camPref = !_camPref);
    h.labels['Çevir'] = () =>
        _showNotice('Kamerayı yayın başlayınca çevirebilirsin.');
    h.overrides['AÇIK'] = _public ? 'AÇIK' : 'KAPALI';
    h.labels['Yayın görünürlüğü|Herkese açık|AÇIK'] = () =>
        _set(() => _public = !_public);
    h.names['Ana eylem'] = () => _createRoom('live');
  }

  // ---- s15 gifts -----------------------------------------------------------------------------

  static const _giftTiles = {
    'gul': ('2:2082', 'Gül', 10),
    'parilti': ('2:2088', 'Parıltı', 25),
    'kalp': ('2:2094', 'Kalp', 50),
    'simsek': ('2:2101', 'Şimşek', 80),
    'ay': ('2:2107', 'Ay ışığı', 120),
    'roket': ('2:2113', 'Roket', 250),
    'gezegen': ('2:2120', 'Gezegen', 400),
    'tac': ('2:2126', 'Taç', 600),
    'yildiz': ('2:2132', 'Süper yıldız', 900),
  };

  void _wireGifts(_H h) {
    final to = _params['to'];
    final name = _params['name'] ?? 'Alıcı';
    final coins = (_qm('wallet')['coins'] as num?) ?? 0;
    final sel = _giftTiles[_gift]!;
    _giftTiles.forEach((id, t) {
      h.ids[t.$1] = () => _set(() => _gift = id);
      h.restyle[t.$1] = id == _gift;
    });
    h.overrides.addAll({
      'GECE FREKANSI / DESTEK': 'HEDİYE / DESTEK',
      'Duru’ya bir hediye yolla, odaya renk kat.':
          '$name için bir hediye seç, renk kat.',
      'Duru Yılmaz': name,
      '1.280 jeton': '${_coins(coins)} jeton',
      'Gül × 1': '${sel.$2} × $_qty',
      '10 JETON': '${_coins(sel.$3 * _qty)} JETON',
    });
    h.list(
      '2:2074',
      FigmaList(
        templates: const [0, 1],
        from: 0,
        to: 3,
        items: _chips(
          const ['Popüler', 'Klasik', 'Özel'],
          _giftFilter,
          (l) => _set(() => _giftFilter = l),
        ),
      ),
    );
    if (_giftFilter == 'Klasik') h.hide.add('2:2119');
    if (_giftFilter == 'Özel') h.hide.addAll(['2:2081', '2:2100']);
    h.ids['2:2138'] = () => _set(() {
      const q = [1, 2, 5, 10];
      _qty = q[(q.indexOf(_qty) + 1) % q.length];
    });
    h.names['Ana eylem'] = () async {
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
    };
  }
}
