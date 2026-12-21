import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/appearance_sheet.dart';
import '../../social/data/media_uploader.dart';
import '../data/app_settings.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final meAsync = ref.watch(appQueryProvider(AppQuery('me')));
    final walletAsync = ref.watch(appQueryProvider(AppQuery('wallet')));
    final me = meAsync.value is Map
        ? Map<String, dynamic>.from(meAsync.value as Map)
        : const <String, dynamic>{};
    final wallet = walletAsync.value is Map
        ? Map<String, dynamic>.from(walletAsync.value as Map)
        : const <String, dynamic>{};
    final settings = ref.watch(appSettingsProvider);

    final name = _text(me['name'], 'Profil');
    final handle = _text(me['handle'], '');
    final bio = _text(me['bio'], '');
    final avatarId = me['avatar_media_id']?.toString() ?? '';
    final avatarUrl = avatarId.isEmpty
        ? null
        : ref.watch(mediaUrlProvider(avatarId)).value;
    final level = _int(me['level'], 1);
    final coins = _int(wallet['coins'], _int(me['coins'], 0));
    final canClaim = wallet['can_claim'] == true;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Ayarlar'),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Profili düzenle',
            onPressed: () => context.push('/profile-edit'),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _profileCard(
              context,
              name: name,
              handle: handle,
              bio: bio,
              level: level,
              coins: coins,
              avatarUrl: avatarUrl,
            ),
            const SizedBox(height: 12),
            _quickActions(
              context,
              ref,
              coins: coins,
              canClaim: canClaim,
            ),
            const SizedBox(height: 22),
            _sectionTitle(context, 'Jeton özeti'),
            const SizedBox(height: 8),
            _statsGrid(context, [
              _StatCard(
                icon: Icons.toll_rounded,
                label: 'Kalan jeton',
                value: _number(coins),
                tint: colors.accent,
              ),
              _StatCard(
                icon: Icons.add_circle_outline_rounded,
                label: 'Bugün eklenen',
                value: _number(_int(wallet['today_added'], 0)),
                caption: 'Bu hafta ${_number(_int(wallet['week_added'], 0))}',
                tint: colors.success,
              ),
              _StatCard(
                icon: Icons.remove_circle_outline_rounded,
                label: 'Bugün harcanan',
                value: _number(_int(wallet['today_spent'], 0)),
                caption: 'Bu hafta ${_number(_int(wallet['week_spent'], 0))}',
                tint: colors.warning,
              ),
              _StatCard(
                icon: Icons.savings_outlined,
                label: 'Toplam eklenen',
                value: _number(_int(wallet['total_added'], 0)),
                tint: colors.success,
              ),
              _StatCard(
                icon: Icons.local_fire_department_outlined,
                label: 'Toplam harcanan',
                value: _number(_int(wallet['total_spent'], 0)),
                tint: colors.warning,
              ),
              _StatCard(
                icon: Icons.auto_awesome_rounded,
                label: 'Seviye',
                value: level.toString(),
                caption: '${_number(_int(wallet['xp'], _int(me['xp'], 0)))} XP',
                tint: colors.info,
              ),
            ]),
            const SizedBox(height: 20),
            _sectionTitle(context, 'Hediye ve süreler'),
            const SizedBox(height: 8),
            _statsGrid(context, [
              _StatCard(
                icon: Icons.card_giftcard_rounded,
                label: 'Gönderilen hediye',
                value: _number(_int(wallet['gift_sent_count'], 0)),
                tint: colors.accent,
              ),
              _StatCard(
                icon: Icons.payments_outlined,
                label: 'Hediye harcaması',
                value: _number(_int(wallet['gift_spent'], 0)),
                tint: colors.warning,
              ),
              _StatCard(
                icon: Icons.redeem_rounded,
                label: 'Alınan hediye',
                value: _number(_int(wallet['gift_received_count'], 0)),
                tint: colors.success,
              ),
              _StatCard(
                icon: Icons.workspace_premium_outlined,
                label: 'Hediye geliri',
                value: _number(_int(wallet['gift_received'], 0)),
                tint: colors.success,
              ),
              _StatCard(
                icon: Icons.graphic_eq_rounded,
                label: 'Oda süresi',
                value: _duration(_int(wallet['room_minutes'], 0)),
                caption: 'Bugün ${_duration(_int(wallet['today_room_minutes'], 0))}',
                tint: colors.info,
              ),
              _StatCard(
                icon: Icons.video_call_outlined,
                label: 'Arama süresi',
                value: _duration(_int(wallet['call_minutes'], 0)),
                caption: 'Bugün ${_duration(_int(wallet['today_call_minutes'], 0))}',
                tint: colors.info,
              ),
            ]),
            const SizedBox(height: 22),
            _sectionTitle(context, 'Hesap'),
            const SizedBox(height: 8),
            _sectionCard(context, [
              _SettingsRow(
                icon: Icons.person_outline_rounded,
                title: 'Profil bilgileri',
                subtitle: 'Ad, kullanıcı adı, biyografi ve avatar',
                onTap: () => context.push('/profile-edit'),
              ),
              _SettingsRow(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Cüzdan ve jetonlar',
                subtitle: 'Bakiye ve jeton hareketleri',
                onTap: () => context.push('/wallet'),
              ),
              _SettingsRow(
                icon: Icons.notifications_none_rounded,
                title: 'Bildirimler',
                subtitle: 'Hediye, mesaj ve etkileşim bildirimleri',
                onTap: () => context.push('/notifications'),
              ),
              _SettingsRow(
                icon: Icons.block_outlined,
                title: 'Engellenen hesaplar',
                subtitle: 'Engeli kaldır veya listeyi kontrol et',
                onTap: () => _showBlocks(context, ref),
              ),
            ]),
            const SizedBox(height: 22),
            _sectionTitle(context, 'Hediye ve görünüm'),
            const SizedBox(height: 8),
            _sectionCard(context, [
              SwitchListTile(
                value: settings.giftAnimations,
                onChanged: (value) =>
                    ref.read(appSettingsProvider.notifier).setGiftAnimations(value),
                secondary: const Icon(Icons.auto_awesome_outlined),
                title: const Text('Hediye animasyonları'),
                subtitle: const Text('Gönderimden sonra yükselen hediye ve patlama efekti'),
              ),
              SwitchListTile(
                value: settings.giftConfirm,
                onChanged: (value) =>
                    ref.read(appSettingsProvider.notifier).setGiftConfirm(value),
                secondary: const Icon(Icons.fact_check_outlined),
                title: const Text('Göndermeden önce onay'),
                subtitle: const Text('Jeton harcamadan önce özet gösterilir'),
              ),
              SwitchListTile(
                value: settings.navigationBadge,
                onChanged: (value) =>
                    ref.read(appSettingsProvider.notifier).setNavigationBadge(value),
                secondary: const Icon(Icons.badge_outlined),
                title: const Text('Gezinme rozeti'),
                subtitle: const Text('Okunmamış mesaj sayısını alt menüde göster'),
              ),
              _SettingsRow(
                icon: Icons.palette_outlined,
                title: 'Görünüm',
                subtitle: 'Sistem, açık veya koyu tema',
                onTap: () => showAppearanceSheet(context),
              ),
            ]),
            const SizedBox(height: 22),
            _sectionTitle(context, 'Gizlilik ve destek'),
            const SizedBox(height: 8),
            _sectionCard(context, [
              _SettingsRow(
                icon: Icons.shield_outlined,
                title: 'Gizlilik ve güvenlik',
                subtitle: 'Şikâyet, güvenlik ve topluluk araçları',
                onTap: () => context.push('/safety'),
              ),
              _SettingsRow(
                icon: Icons.gavel_outlined,
                title: 'Topluluk kuralları',
                subtitle: 'Saygılı ve güvenli topluluk ilkeleri',
                onTap: () => _showRules(context),
              ),
              _SettingsRow(
                icon: Icons.help_outline_rounded,
                title: 'Yardım merkezi',
                subtitle: 'Sorun giderme ve destek yolları',
                onTap: () => _showHelp(context),
              ),
              _SettingsRow(
                icon: Icons.language_outlined,
                title: 'Dil',
                subtitle: 'Türkçe',
                trailing: Text('Türkçe', style: context.text.labelMedium),
                onTap: () => _notice(context, 'Şu anda yalnızca Türkçe destekleniyor.'),
              ),
              _SettingsRow(
                icon: Icons.info_outline_rounded,
                title: 'Sürüm',
                subtitle: 'Websachat mobil',
                trailing: Text('0.1.0+1', style: context.text.labelMedium),
              ),
            ]),
            const SizedBox(height: 22),
            Material(
              color: colors.card,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: () => _signOut(context, ref),
                leading: Icon(Icons.logout_rounded, color: colors.error),
                title: Text(
                  'Oturumu kapat',
                  style: context.text.titleSmall?.copyWith(color: colors.error),
                ),
                subtitle: const Text('Bu cihazdaki oturum sonlandırılır'),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'Websachat · güvenli sohbet ve topluluk',
                style: context.text.labelSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileCard(
    BuildContext context, {
    required String name,
    required String handle,
    required String bio,
    required int level,
    required int coins,
    required String? avatarUrl,
  }) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: colors.accentSoft,
            backgroundImage: avatarUrl == null ? null : NetworkImage(avatarUrl),
            child: avatarUrl == null
                ? Text(
                    name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: context.text.headlineSmall?.copyWith(
                      color: colors.accent,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleLarge,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.accentSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Seviye $level',
                        style: context.text.labelSmall?.copyWith(
                          color: colors.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                if (handle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text('@$handle', style: context.text.bodySmall),
                ],
                if (bio.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall,
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.toll_rounded, size: 16, color: colors.accent),
                    const SizedBox(width: 4),
                    Text(
                      '${_number(coins)} jeton',
                      style: context.text.labelLarge?.copyWith(
                        color: colors.accent,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.push('/wallet'),
                      child: const Text('Cüzdan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActions(
    BuildContext context,
    WidgetRef ref, {
    required int coins,
    required bool canClaim,
  }) {
    return Row(
      children: [
        Expanded(
          child: _quickAction(
            context,
            icon: Icons.toll_rounded,
            label: 'Cüzdan',
            value: '${_number(coins)} jeton',
            onTap: () => context.push('/wallet'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickAction(
            context,
            icon: Icons.card_giftcard_rounded,
            label: 'Günlük jeton',
            value: canClaim ? '+50 jeton al' : 'Bugün alındı',
            onTap: canClaim
                ? () => _claimDaily(context, ref)
                : () => _notice(context, 'Bugünkü jetonunu aldın.'),
          ),
        ),
      ],
    );
  }

  Widget _quickAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    final colors = context.colors;
    return Material(
      color: colors.card,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: colors.accent, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.text.labelMedium),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(title, style: context.text.titleMedium);
  }

  Widget _sectionCard(BuildContext context, List<Widget> children) {
    final colors = context.colors;
    return Material(
      color: colors.card,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(height: 1, indent: 56, color: colors.divider),
          ],
        ],
      ),
    );
  }

  Widget _statsGrid(BuildContext context, List<Widget> cards) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 9,
      crossAxisSpacing: 9,
      childAspectRatio: 1.72,
      children: cards,
    );
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(appQueryProvider(AppQuery('me')));
    ref.invalidate(appQueryProvider(AppQuery('wallet')));
    try {
      await ref.read(appQueryProvider(AppQuery('wallet')).future);
    } on Object {
      // Keep the previous values when refreshing fails.
    }
  }

  Future<void> _claimDaily(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(appApiProvider).call('coin_daily');
      ref.invalidate(appQueryProvider(AppQuery('wallet')));
      ref.invalidate(appQueryProvider(AppQuery('me')));
      if (context.mounted) _notice(context, '50 jeton hesabına eklendi.');
    } on Object catch (error) {
      if (context.mounted) _notice(context, appErrorText(error));
    }
  }

  Future<void> _showBlocks(BuildContext context, WidgetRef ref) async {
    List<dynamic> blocks;
    try {
      blocks = await ref.read(appApiProvider).list('blocks');
    } on Object catch (error) {
      if (context.mounted) _notice(context, appErrorText(error));
      return;
    }
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: blocks.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Engellediğin kimse yok.'),
              )
            : ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  const ListTile(title: Text('Engellenen hesaplar')),
                  for (final item in blocks.whereType<Map>())
                    ListTile(
                      leading: const Icon(Icons.block_outlined),
                      title: Text(_text(item['name'], 'Kullanıcı')),
                      subtitle: Text(
                        _text(item['handle'], '').isEmpty
                            ? 'Engelli'
                            : '@${_text(item['handle'], '')}',
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          Navigator.pop(sheetContext);
                          try {
                            await ref.read(appApiProvider).call('block_toggle', {
                              'user_id': item['id'],
                            });
                            if (context.mounted) {
                              _notice(context, 'Engel kaldırıldı.');
                            }
                          } on Object catch (error) {
                            if (context.mounted) {
                              _notice(context, appErrorText(error));
                            }
                          }
                        },
                        child: const Text('Kaldır'),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Future<void> _showRules(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Topluluk kuralları'),
        content: const Text(
          'Herkese saygılı ol. Taciz, nefret söylemi, spam ve yasa dışı içerik '
          'yasaktır. Başkalarını rahatsız eden hesapları engelleyebilir ve '
          'bildirebilirsin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  Future<void> _showHelp(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Yardım merkezi'),
        content: const Text(
          'Sorun bildirimi, güvenlik ve hesap araçları için gizlilik ve '
          'güvenlik sayfasını kullanabilirsin. Bağlantı sorunlarında önce '
          'internetini ve oturumunu kontrol et.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Kapat'),
          ),
          FilledButton.tonal(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.push('/safety');
            },
            child: const Text('Güvenlik sayfası'),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Oturumu kapat'),
        content: const Text('Bu cihazdaki oturum sonlandırılsın mı?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    await ref.read(sessionControllerProvider.notifier).signOut();
    if (context.mounted) context.go('/login');
  }

  void _notice(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  static String _text(Object? value, String fallback) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  static int _int(Object? value, int fallback) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static String _number(int value) {
    final negative = value < 0;
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return negative ? '−$buffer' : buffer.toString();
  }

  static String _duration(int minutes) {
    final safe = minutes < 0 ? 0 : minutes;
    if (safe >= 60) {
      final hours = safe ~/ 60;
      final rest = safe % 60;
      return rest == 0 ? '$hours sa' : '$hours sa $rest dk';
    }
    return '$safe dk';
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    this.caption,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: tint),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelSmall,
                ),
              ),
            ],
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleLarge?.copyWith(color: tint),
          ),
          if (caption != null)
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall,
            ),
        ],
      ),
    );
  }
}
