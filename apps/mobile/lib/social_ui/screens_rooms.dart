part of 'pages.dart';

extension _RoomScreens on _DesignPageState {
  String? get _roomId => _params['id'];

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
                _act('room_kick', {'room_id': _roomId, 'user_id': user['id']});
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
      final payload = _asMap(created);
      final saved = payload['room'] is Map ? _asMap(payload['room']) : payload;
      if (_s(saved['id']).isEmpty) {
        await ctrl.end();
        ctrl.reset();
        _showNotice('Sunucu oda kimliği döndürmedi.');
        return;
      }
      // Older API versions can return an unattached room.
      if (_s(saved['channel']).isEmpty) {
        final attached = await _act('room_attach', {
          'room_id': saved['id'],
          'channel': st.room!.value,
        });
        if (attached == null) {
          await ctrl.end();
          ctrl.reset();
          return;
        }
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
}
