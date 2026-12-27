import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:websachat/core/widgets/social_scaffold.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../../core/motion/motion_system.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/custom_app_bar.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../data/media_uploader.dart';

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
      MotionFeedback.success();
    } on Object {
      MotionFeedback.error();
      if (mounted) setState(() => row['followed'] = before);
    }
  }

  Future<void> _retry() async {
    setState(() => _error = null);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final title = _followers ? 'Takipçiler' : 'Takip edilenler';
    final rows = _rows;
    return SocialScaffold(
      backgroundColor: context.colors.background,
      appBar: CustomAppBar(
        title: title,
        subtitle: widget.name.isEmpty ? null : widget.name,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
          child: AnimatedSwitcher(
            duration: MotionSpec.of(context, MotionSpec.standard),
            switchInCurve: MotionSpec.emphasized,
            switchOutCurve: MotionSpec.exit,
            child: rows == null
                ? (_error == null
                      ? const KeyedSubtree(
                          key: ValueKey('loading'),
                          child: SingleChildScrollView(
                            physics: NeverScrollableScrollPhysics(),
                            child: ShimmerSkeleton(rows: 7),
                          ),
                        )
                      : KeyedSubtree(
                          key: const ValueKey('error'),
                          child: SingleChildScrollView(
                            child: ErrorState(
                              title: 'Liste yüklenemedi',
                              message: _error,
                              onRetry: _retry,
                            ),
                          ),
                        ))
                : rows.isEmpty
                ? KeyedSubtree(
                    key: const ValueKey('empty'),
                    child: SingleChildScrollView(
                      child: EmptyState(
                        icon: LucideIcons.users,
                        title: _followers
                            ? 'Henüz takipçi yok'
                            : 'Henüz kimse takip edilmiyor',
                        message: _followers
                            ? 'Biri seni takip ettiğinde burada görünür.'
                            : 'Takip ettiğin kişiler burada listelenir.',
                      ),
                    ),
                  )
                : RefreshIndicator(
                    key: const ValueKey('list'),
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.xxl,
                      ),
                      itemCount: rows.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.xs),
                      itemBuilder: (context, i) => StaggeredReveal(
                        index: i,
                        child: _row(context, rows[i]),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Map<String, dynamic> row) {
    final colors = context.colors;
    final name = (row['name'] ?? 'Kullanıcı').toString();
    final handle = (row['handle'] ?? '').toString();
    final avatarId = (row['avatar_media_id'] ?? '').toString();
    final url = avatarId.isEmpty ? null : mediaUrlOf(ref, avatarId);
    final followed = row['followed'] == true;
    final me = row['me'] == true;
    final id = row['id']?.toString() ?? '';
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.media),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: id.isEmpty ? null : () => context.push('/member?u=$id'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              ProfileAvatar(
                name: name,
                imageUrl: url,
                size: AppSizes.avatarMedium + 4,
                heroTag: id.isEmpty ? null : 'avatar-$id',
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
                    if (handle.isNotEmpty)
                      Text(
                        '@$handle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (!me)
                _FollowPill(followed: followed, onTap: () => _toggle(row)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FollowPill extends StatelessWidget {
  const _FollowPill({required this.followed, required this.onTap});

  final bool followed;
  final VoidCallback onTap;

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
        constraints: const BoxConstraints(minWidth: 88),
        decoration: SocialDecoration(
          color: followed ? colors.surfaceElevated : colors.strong,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: followed ? colors.border : colors.strong),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                widthFactor: 1,
                child: AnimatedSwitcher(
                  duration: MotionSpec.of(context, MotionSpec.short),
                  switchInCurve: MotionSpec.springSoft,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                  child: Text(
                    followed ? 'Takipte' : 'Takip et',
                    key: ValueKey(followed),
                    maxLines: 1,
                    softWrap: false,
                    style: context.text.labelMedium?.copyWith(
                      color: followed ? colors.textPrimary : colors.onStrong,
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
