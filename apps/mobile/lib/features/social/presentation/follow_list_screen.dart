import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app/app_api.dart';
import '../../../core/media/media_image.dart';
import '../data/media_uploader.dart';
import '../../../core/widgets/shimmer_skeleton.dart';

/// Followers / following list of a profile.
class FollowListScreen extends ConsumerStatefulWidget {
  const FollowListScreen({
    required this.userId,
    required this.kind,
    this.name = '',
    super.key,
  });

  final String userId;
  final String kind;
  final String name;

  @override
  ConsumerState<FollowListScreen> createState() => _FollowListScreenState();
}

class _FollowListScreenState extends ConsumerState<FollowListScreen> {
  static const _bg = Color(0xFF14111D);
  static const _surface = Color(0xFF211E2D);
  static const _lime = Color(0xFFD8FF76);

  List<Map<String, dynamic>>? _rows;
  String? _error;

  bool get _followers => widget.kind != 'following';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ref.read(appApiProvider).list('follow_list', {
        'user_id': widget.userId,
        'kind': _followers ? 'followers' : 'following',
      });
      if (!mounted) return;
      setState(() {
        _rows = [
          for (final r in res)
            if (r is Map) Map<String, dynamic>.from(r),
        ];
        _error = null;
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = appErrorText(e));
    }
  }

  Future<void> _toggle(Map<String, dynamic> row) async {
    final before = row['followed'] == true;
    setState(() => row['followed'] = !before);
    try {
      await ref.read(appApiProvider).call('follow_toggle', {
        'user_id': row['id'],
      });
    } on Object {
      if (mounted) setState(() => row['followed'] = before);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _followers ? 'Takipçiler' : 'Takip edilenler';
    final rows = _rows;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            if (widget.name.isNotEmpty)
              Text(
                widget.name,
                style: const TextStyle(fontSize: 12, color: Colors.white54),
              ),
          ],
        ),
      ),
      body: rows == null
          ? Center(
              child: _error == null
                  ? const ShimmerSkeleton(rows: 7)
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_error!, textAlign: TextAlign.center),
                    ),
            )
          : rows.isEmpty
          ? Center(
              child: Text(
                _followers
                    ? 'Henüz takipçi yok.'
                    : 'Henüz kimse takip edilmiyor.',
                style: const TextStyle(color: Colors.white54),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) => _row(rows[i])
                    .animate()
                    .fadeIn(delay: (30 * i.clamp(0, 12)).ms, duration: 260.ms)
                    .slideY(begin: .08, end: 0, curve: Curves.easeOutCubic),
              ),
            ),
    );
  }

  Widget _row(Map<String, dynamic> row) {
    final name = (row['name'] ?? 'Kullanıcı').toString();
    final handle = (row['handle'] ?? '').toString();
    final avatarId = (row['avatar_media_id'] ?? '').toString();
    final url = avatarId.isEmpty ? null : mediaUrlOf(ref, avatarId);
    final followed = row['followed'] == true;
    final me = row['me'] == true;
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/member?u=${row['id']}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFF2D2742),
                backgroundImage: url == null ? null : mediaImageProvider(url),
                child: url == null
                    ? Text(
                        name.isEmpty ? '?' : name[0].toUpperCase(),
                        style: const TextStyle(color: _lime),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (handle.isNotEmpty)
                      Text(
                        '@$handle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white54,
                        ),
                      ),
                  ],
                ),
              ),
              if (!me)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  decoration: BoxDecoration(
                    color: followed ? const Color(0xFF2A253B) : _lime,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _toggle(row),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(
                        followed ? 'Takipte' : 'Takip et',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: followed
                              ? Colors.white
                              : const Color(0xFF15131D),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
