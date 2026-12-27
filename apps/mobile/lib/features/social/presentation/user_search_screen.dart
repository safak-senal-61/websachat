import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:websachat/core/widgets/social_scaffold.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide LoadingIndicator;

import '../../../core/app/app_api.dart';
import '../../../core/motion/motion_system.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/custom_app_bar.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../data/media_uploader.dart';

/// Kişi arama sekmesi. Arama yapılmadan liste gösterilmez.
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
          ? res
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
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
      final followed = res is Map
          ? res['followed'] == true
          : !(user['followed'] == true);
      MotionFeedback.success();
      setState(() {
        user['followed'] = followed;
      });
      ref.invalidate(appQueryProvider);
    } on Object catch (e) {
      MotionFeedback.error();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(appErrorText(e))));
      }
    } finally {
      if (mounted) setState(() => _busyIds.remove(uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SocialScaffold(
      backgroundColor: context.colors.background,
      appBar: const CustomAppBar(title: 'Kişiler', showBack: false),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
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
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.contentMaxWidth,
                ),
                child: AnimatedSwitcher(
                  duration: MotionSpec.of(context, MotionSpec.standard),
                  switchInCurve: MotionSpec.emphasized,
                  switchOutCurve: MotionSpec.exit,
                  child: _body(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) {
      return const KeyedSubtree(
        key: ValueKey('loading'),
        child: SingleChildScrollView(
          physics: NeverScrollableScrollPhysics(),
          child: SkeletonLoader(rows: 7),
        ),
      );
    }
    if (_error != null) {
      return KeyedSubtree(
        key: const ValueKey('error'),
        child: SingleChildScrollView(
          child: ErrorState(
            title: 'Kişiler yüklenemedi',
            message: _error,
            onRetry: _load,
          ),
        ),
      );
    }
    if (_query.isEmpty) {
      return const KeyedSubtree(
        key: ValueKey('idle'),
        child: SingleChildScrollView(
          child: EmptyState(
            icon: LucideIcons.userSearch,
            title: 'Kişi ara',
            message:
                'İsim veya @kullanıcı adı yaz. Eşleşen kişiler burada görünür.',
          ),
        ),
      );
    }
    if (_users.isEmpty) {
      return const KeyedSubtree(
        key: ValueKey('empty'),
        child: SingleChildScrollView(
          child: EmptyState(
            icon: LucideIcons.userX,
            title: 'Eşleşen kişi yok',
            message: 'Yazımı kontrol et veya başka bir ad dene.',
          ),
        ),
      );
    }
    return RefreshIndicator(
      key: const ValueKey('list'),
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xxs,
          AppSpacing.md,
          110,
        ),
        itemCount: _users.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
        itemBuilder: (_, index) =>
            StaggeredReveal(index: index, child: _row(context, _users[index])),
      ),
    );
  }

  Widget _row(BuildContext context, Map<String, dynamic> u) {
    final uid = u['id']?.toString() ?? '';
    final name = u['name']?.toString() ?? 'Kullanıcı';
    final handle = u['handle']?.toString() ?? '';
    final bio = u['bio']?.toString() ?? '';
    final followed = u['followed'] == true;
    final online = u['online'] == true;
    final avatarId = u['avatar_media_id']?.toString() ?? '';
    final avatarUrl = avatarId.isEmpty ? null : mediaUrlOf(ref, avatarId);
    final busy = _busyIds.contains(uid);
    final c = context.colors;

    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.media),
        side: BorderSide(color: c.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/profile?u=$uid'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              ProfileAvatar(
                name: name,
                imageUrl: avatarUrl,
                size: AppSizes.avatarLarge - 8,
                online: online,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      bio.isEmpty
                          ? (handle.isEmpty ? '' : '@$handle')
                          : '@$handle · $bio',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              _FollowButton(
                followed: followed,
                busy: busy,
                onPressed: () => _toggleFollow(u),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Takip düğmesi: durum değişince etiket spring ile yerine oturur.
class _FollowButton extends StatelessWidget {
  const _FollowButton({
    required this.followed,
    required this.busy,
    required this.onPressed,
  });

  final bool followed;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      toggled: followed,
      label: followed ? 'Takipten çık' : 'Takip et',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: MotionSpec.of(context, MotionSpec.standard),
        curve: MotionSpec.emphasized,
        height: 36,
        constraints: const BoxConstraints(minWidth: 92),
        decoration: SocialDecoration(
          color: followed ? colors.surfaceElevated : colors.strong,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: followed ? colors.border : colors.strong),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: busy ? null : onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                widthFactor: 1,
                child: busy
                    ? LoadingIndicator(
                        size: 16,
                        color: followed
                            ? colors.textSecondary
                            : colors.onStrong,
                      )
                    : AnimatedSwitcher(
                        duration: MotionSpec.of(context, MotionSpec.short),
                        switchInCurve: MotionSpec.springSoft,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: animation,
                            child: child,
                          ),
                        ),
                        child: Text(
                          followed ? 'Takipte' : 'Takip et',
                          key: ValueKey(followed),
                          maxLines: 1,
                          softWrap: false,
                          style: context.text.labelMedium?.copyWith(
                            color: followed
                                ? colors.textPrimary
                                : colors.onStrong,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
