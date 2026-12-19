import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../social/data/media_uploader.dart';

class UserSearchScreen extends ConsumerStatefulWidget {
  const UserSearchScreen({super.key});

  @override
  ConsumerState<UserSearchScreen> createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends ConsumerState<UserSearchScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _users = const [];
  final Set<String> _busyIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(appApiProvider).call('users_search', {
        'q': _query,
        'limit': 40,
      });
      if (!mounted) return;
      final list = res is List
          ? res.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _users = list;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = appErrorText(e);
        _loading = false;
      });
    }
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
      _load();
    });
  }

  Future<void> _toggleFollow(Map<String, dynamic> user) async {
    final uid = user['id']?.toString() ?? '';
    if (uid.isEmpty || _busyIds.contains(uid)) return;
    setState(() => _busyIds.add(uid));
    try {
      final res = await ref.read(appApiProvider).call('follow_toggle', {
        'user_id': uid,
      });
      if (!mounted) return;
      final followed = res is Map ? res['followed'] == true : !(user['followed'] == true);
      setState(() {
        user['followed'] = followed;
      });
      ref.invalidate(appQueryProvider);
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appErrorText(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _busyIds.remove(uid));
    }
  }

  Future<void> _openChat(Map<String, dynamic> user) async {
    final uid = user['id']?.toString() ?? '';
    if (uid.isEmpty || _busyIds.contains(uid)) return;
    setState(() => _busyIds.add(uid));
    try {
      final res = await ref.read(appApiProvider).call('dm_open', {
        'user_id': uid,
      });
      if (!mounted) return;
      final cid = res is Map ? res['conversation_id']?.toString() : null;
      if (cid != null && cid.isNotEmpty) {
        context.push('/chat?c=$cid');
      }
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appErrorText(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _busyIds.remove(uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF14111D);
    const surface = Color(0xFF211E2D);
    const lime = Color(0xFFD8FF76);
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        title: const Text('Kişiler'),
        actions: [
          IconButton(
            tooltip: 'Görüntülü Eşleş',
            icon: const Icon(Icons.video_call_rounded, color: lime),
            onPressed: () => context.push('/match'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onQueryChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (v) {
                _debounce?.cancel();
                setState(() => _query = v.trim());
                _load();
              },
              decoration: InputDecoration(
                hintText: 'İsim veya @kullanıcı adı ara…',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: surface,
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                          _load();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Tekrar dene'),
                        ),
                      ],
                    ),
                  )
                : _users.isEmpty
                ? const Center(child: Text('Eşleşen kullanıcı bulunamadı.'))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                      itemCount: _users.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final u = _users[index];
                        final uid = u['id']?.toString() ?? '';
                        final name = u['name']?.toString() ?? 'Kullanıcı';
                        final handle = u['handle']?.toString() ?? '';
                        final bio = u['bio']?.toString() ?? '';
                        final followed = u['followed'] == true;
                        final online = u['online'] == true;
                        final avatarId = u['avatar_media_id']?.toString() ?? '';
                        final avatarUrl = avatarId.isEmpty
                            ? null
                            : ref.watch(mediaUrlProvider(avatarId)).value;
                        final busy = _busyIds.contains(uid);

                        return Material(
                          color: surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            onTap: () => context.push('/profile?u=$uid'),
                            leading: Stack(
                              children: [
                                CircleAvatar(
                                  backgroundColor: const Color(0xFF2D2742),
                                  backgroundImage: avatarUrl != null
                                      ? NetworkImage(avatarUrl)
                                      : null,
                                  child: avatarUrl == null
                                      ? Text(
                                          name.isEmpty
                                              ? '?'
                                              : name[0].toUpperCase(),
                                          style: const TextStyle(color: lime),
                                        )
                                      : null,
                                ),
                                if (online)
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 11,
                                      height: 11,
                                      decoration: BoxDecoration(
                                        color: lime,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: surface,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              bio.isEmpty ? '@$handle' : '@$handle · $bio',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (followed) ...[
                                  IconButton.filledTonal(
                                    tooltip: 'Mesaj Yaz',
                                    style: IconButton.styleFrom(
                                      backgroundColor: lime.withValues(alpha: 0.16),
                                      foregroundColor: lime,
                                    ),
                                    onPressed: busy ? null : () => _openChat(u),
                                    icon: const Icon(Icons.chat_bubble_outline),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                followed
                                    ? OutlinedButton(
                                        onPressed: busy
                                            ? null
                                            : () => _toggleFollow(u),
                                        child: const Text('Takipten Çık'),
                                      )
                                    : FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: lime,
                                          foregroundColor: bg,
                                        ),
                                        onPressed: busy
                                            ? null
                                            : () => _toggleFollow(u),
                                        child: const Text('Takip Et'),
                                      ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
