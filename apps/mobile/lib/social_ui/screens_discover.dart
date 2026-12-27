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
}
