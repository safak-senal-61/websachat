part of 'pages.dart';

extension _DiscoverScreens on _DesignPageState {
  String _owner(Map<String, dynamic> r) =>
      _s(_asMap(r['owner'])['name'], 'Birisi');

  /// Joins a room (voice or live) and opens its page.
  Future<void> _enterRoom(Map<String, dynamic> room) async {
    if (_busy) return;
    final id = _s(room['id']);
    final code = RoomCode.tryParse(_s(room['channel']));
    if (code == null) {
      _showNotice('Bu odanın ses bağlantısı hazır değil.');
      return;
    }
    _set(() => _busy = true);
    try {
      final ctrl = ref.read(callControllerProvider.notifier);
      final st = ref.read(callControllerProvider);
      if (st.room?.value != code.value) {
        if (st.room != null) {
          await ctrl.end();
          ctrl.reset();
        }
        // Run room membership RPC and RTC credential/join in parallel for
        // instant room entry.
        final results = await Future.wait<dynamic>([
          _act('room_join', {'room_id': id}),
          ctrl.join(code),
        ]);
        final joined = results[0];
        final failure = ref.read(callControllerProvider).failure;
        final text = failureText(failure);
        if (joined == null || text != null) {
          if (text != null) _showNotice(text);
          if (joined != null) {
            try {
              await _api.call('room_leave', {'room_id': id});
            } on Object {
              // The membership was never created or is already gone.
            }
          }
          if (ref.read(callControllerProvider).room != null) {
            await ctrl.end();
          }
          ctrl.reset();
          return;
        }
      } else {
        final joined = await _act('room_join', {'room_id': id});
        if (joined == null) return;
      }
      if (!mounted) return;
      _push(
        _s(room['kind']) == 'live' ? '/live-watch?id=$id' : '/room-view?id=$id',
      );
    } finally {
      if (mounted) _set(() => _busy = false);
    }
  }

  List<Map<String, dynamic>> _rooms(String kind) => [
    for (final r in _ql('rooms', {
      'kind': kind,
      if (_query.isNotEmpty) 'q': _query,
    }))
      _asMap(r),
  ];

  // ---- s05 discover ---------------------------------------------------------

  void _wireDiscover(_H h) {
    h.ids['2:521'] = () => _set(() {
      _discoverSearchOpen = !_discoverSearchOpen;
      if (!_discoverSearchOpen && _search.text.isNotEmpty) {
        _search.clear();
        _query = '';
      }
    });
    h.replace['2:2272'] = (n) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => SizeTransition(
            sizeFactor: anim,
            alignment: Alignment.topCenter,
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: _discoverSearchOpen
              ? Padding(
                  key: const ValueKey('discover-search-open'),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: _search,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Oda, yayın veya kişi ara…',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => _set(() {
                          _discoverSearchOpen = false;
                          _search.clear();
                          _query = '';
                        }),
                      ),
                      filled: true,
                      fillColor: const Color(0xFF211E2D),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('discover-search-closed')),
        ),
        const Text(
          'CANLI KEŞİF',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Frekansını bul.',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text('Sohbete katıl, yeni insanlarla tanış.'),
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.96, end: 1.0),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _push('/match'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0EA5E9), Color(0xFF6366F1)],
                ),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.videocam_rounded, color: Colors.white),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Görüntülü Eşleş',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Kaydır, yeni insanlarla canlı görüntülü sohbet et',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.swipe_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ],
    );
    final voice = _rooms('voice');
    final live = _rooms('live');
    final all = [...voice, ...live];
    final shown = switch (_discoverFilter) {
      'SES' => voice,
      'CANLI' || 'VİDEO' => live,
      _ => all,
    };
    h.list(
      '2:2276',
      FigmaList(
        templates: const [0, 1],
        from: 0,
        to: 4,
        items: _chips(
          const ['SANA ÖZEL', 'SES', 'CANLI', 'VİDEO'],
          _discoverFilter,
          (l) => _set(() => _discoverFilter = l),
        ),
      ),
    );
    final feat = voice.isNotEmpty
        ? voice.first
        : (live.isNotEmpty ? live.first : null);
    h.list(
      '2:329',
      FigmaList(
        templates: const [2],
        from: 2,
        items: feat == null
            ? const []
            : [
                FigmaItem(
                  texts: [
                    _s(feat['title']),
                    '${_owner(feat)} · ${feat['listeners'] ?? 0} dinleyici',
                    'KATIL',
                  ],
                  onTap: () => _enterRoom(feat),
                  taps: {'KATIL': () => _enterRoom(feat)},
                ),
              ],
        empty: 'Şu anda açık oda yok. İlk odayı sen kur.',
      ),
    );
    h.list(
      '2:2296',
      FigmaList(
        templates: const [0],
        from: 0,
        to: 2,
        scroll: true,
        empty: 'Şu an yayında kimse yok.',
        items: [
          for (final r in shown.where((r) => r['kind'] == 'live').take(10))
            FigmaItem(
              seed: _s(r['title']),
              texts: [_s(r['title']), 'CANLI · ${r['listeners'] ?? 0}'],
              onTap: () => _enterRoom(r),
            ),
        ],
      ),
    );
    h.labels['Tümünü gör'] = () => context.go('/live');
  }

  // ---- s06 rooms --------------------------------------------------------------

  void _wireRooms(_H h) {
    h.inputs['Oda veya konu ara'] = FigmaInput(_search);
    const cats = ['Senin için', 'Müzik', 'Oyun', 'Sohbet'];
    h.list(
      '2:1592',
      FigmaList(
        templates: const [0, 1],
        from: 0,
        to: 4,
        items: _chips(cats, _roomFilter, (l) => _set(() => _roomFilter = l)),
      ),
    );
    final list = [
      for (final r in _rooms('voice'))
        if (_roomFilter == 'Senin için' || r['category'] == _roomFilter) r,
    ];
    final feat = list.isEmpty ? null : list.first;
    h.list(
      '2:333',
      FigmaList(
        templates: const [3],
        from: 3,
        items: feat == null
            ? const []
            : [
                FigmaItem(
                  texts: [
                    'ÖNE ÇIKAN',
                    _s(feat['title']),
                    'SEVİYE ${_level(feat['level'] as num? ?? 1)}  •  ${feat['listeners'] ?? 0} DİNLEYİCİ',
                  ],
                  onTap: () => _enterRoom(feat),
                ),
              ],
      ),
    );
    h.list(
      '2:333',
      FigmaList(
        templates: const [5],
        from: 5,
        to: 7,
        empty: 'Bu filtrede açık oda yok.',
        items: [
          for (final r in list.skip(1))
            FigmaItem(
              texts: [
                _s(r['title']),
                '${_s(r['category'])} · ${_owner(r)}’in odası',
                '${r['listeners'] ?? 0}',
              ],
              onTap: () => _enterRoom(r),
            ),
        ],
      ),
    );
    h.labels['Oda kur'] = () => _push('/room-new');
  }

  // ---- s11 live ------------------------------------------------------------------

  void _wireLive(_H h) {
    const cats = ['Önerilen', 'Müzik', 'Sohbet', 'Oyun'];
    h.list(
      '2:1900',
      FigmaList(
        templates: const [0, 1],
        from: 0,
        to: 4,
        items: _chips(cats, _liveFilter, (l) => _set(() => _liveFilter = l)),
      ),
    );
    final list = [
      for (final r in _rooms('live'))
        if (_liveFilter == 'Önerilen' || r['category'] == _liveFilter) r,
    ];
    final feat = list.isEmpty ? null : list.first;
    h.list(
      '2:353',
      FigmaList(
        templates: const [2],
        from: 2,
        empty: 'Şu anda canlı yayın yok.',
        items: feat == null
            ? const []
            : [
                FigmaItem(
                  texts: [
                    'CANLI  •  ${feat['listeners'] ?? 0}',
                    _s(feat['title']),
                    '${_owner(feat).toUpperCase()}  ·  ${_s(feat['category']).toUpperCase()}',
                  ],
                  onTap: () => _enterRoom(feat),
                ),
              ],
      ),
    );
    h.overrides['Yayındaki arkadaşların'] = 'Diğer yayınlar';
    h.overrides['2 CANLI'] = '${list.length > 1 ? list.length - 1 : 0} CANLI';
    h.list(
      '2:1919',
      FigmaList(
        templates: const [0],
        from: 0,
        to: 2,
        scroll: true,
        empty: 'Başka yayın yok.',
        items: [
          for (final r in list.skip(1))
            FigmaItem(
              seed: _s(r['title']),
              texts: [
                _s(r['title']),
                _first(_owner(r)),
                '● ${r['listeners'] ?? 0}',
              ],
              onTap: () => _enterRoom(r),
            ),
        ],
      ),
    );
    h.labels['Yayın başlat'] = () => _push('/live-new');
  }
}
