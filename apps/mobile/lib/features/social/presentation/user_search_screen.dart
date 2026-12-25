import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../social/data/media_uploader.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/profile_avatar.dart';

class UserSearchScreen extends ConsumerStatefulWidget {
  const UserSearchScreen({super.key});

  @override
  ConsumerState<UserSearchScreen> createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends ConsumerState<UserSearchScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _users = const [];
  final Set<String> _busyIds = {};

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // Arama yapılmadan kullanıcı listesi gösterilmez.
    if (_query.isEmpty) {
      setState(() {
        _users = const [];
        _loading = false;
        _error = null;
      });
      return;
    }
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
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: SearchField(
              controller: _searchCtrl,
              hint: 'İsim veya @kullanıcı adı ara…',
              onChanged: _onQueryChanged,
              onSubmitted: (v) {
                _debounce?.cancel();
                setState(() => _query = v.trim());
                _load();
              },
              onClear: () {
                _debounce?.cancel();
                setState(() => _query = '');
                _load();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const SkeletonLoader(rows: 7)
                : _error != null
                ? ErrorState(
                    title: 'Kişiler yüklenemedi',
                    message: _error,
                    onRetry: _load,
                  )
                : _query.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        'Kişileri bulmak için isim veya @kullanıcı adı ara.',
                        textAlign: TextAlign.center,
                      ),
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
                            : mediaUrlOf(ref, avatarId);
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
                            leading: ProfileAvatar(
                              name: name,
                              imageUrl: avatarUrl,
                              online: online,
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
                            trailing: followed
                                ? OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: busy
                                        ? null
                                        : () => _toggleFollow(u),
                                    child: const Text(
                                      'Takipten Çık',
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  )
                                : FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: lime,
                                      foregroundColor: bg,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: busy
                                        ? null
                                        : () => _toggleFollow(u),
                                    child: const Text(
                                      'Takip Et',
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(fontSize: 12),
                                    ),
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
