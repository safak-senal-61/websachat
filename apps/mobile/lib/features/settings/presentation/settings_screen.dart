import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_controller.dart';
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
            tooltip: 'Ayarlarda ara',
            onPressed: () => _openSearch(
              context,
              _searchEntries(context, ref, name: name),
            ),
            icon: const Icon(Icons.search_rounded),
          ),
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
                icon: Icons.redeem_rounded,
                title: 'Hediye koleksiyonum',
                subtitle: 'Aldığın hediyeler, adetler ve nadirlik seviyeleri',
                onTap: () => context.push(
                  '/gift-collection?name=${Uri.encodeComponent(name)}',
                ),
              ),
              _SettingsRow(
                icon: Icons.emoji_events_outlined,
                title: 'Hediye merkezi',
                subtitle: 'Sezonluk koleksiyon, liderlik tablosu ve istek listesi',
                onTap: () => context.push('/gift-hub'),
              ),
              _SettingsRow(
                icon: Icons.block_outlined,
                title: 'Engellenen hesaplar',
                subtitle: 'Engeli kaldır veya listeyi kontrol et',
                onTap: () => _showBlocks(context, ref),
              ),
            ]),
            const SizedBox(height: 22),
            _sectionTitle(context, 'Bildirim kanalları'),
            const SizedBox(height: 8),
            _sectionCard(context, [const _NotificationChannels()]),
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
            _sectionTitle(context, 'Ayarlar ve yedekleme'),
            const SizedBox(height: 8),
            _sectionCard(context, [
              _SettingsRow(
                icon: Icons.manage_search_rounded,
                title: 'Ayarlarda ara',
                subtitle: 'Cüzdan, bildirim, gizlilik ve diğer ayarları bul',
                onTap: () => _openSearch(
                  context,
                  _searchEntries(context, ref, name: name),
                ),
              ),
              _SettingsRow(
                icon: Icons.cloud_upload_outlined,
                title: 'Bulut yedeği oluştur',
                subtitle: 'Tema, uygulama ve bildirim tercihlerini hesabına kaydet',
                onTap: () => _createCloudBackup(context, ref),
              ),
              _SettingsRow(
                icon: Icons.cloud_sync_outlined,
                title: 'Bulut yedekleri',
                subtitle: 'Cihazlar arası geri yükleme ve yedek geçmişi',
                onTap: () => _openBackupHistory(context, ref),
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
                icon: Icons.history_rounded,
                title: 'Moderasyon geçmişi',
                subtitle: 'Engellenen mesajlar, inceleme durumu ve itiraz',
                onTap: () => context.push('/moderation-history'),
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

  List<_SettingsSearchEntry> _searchEntries(
    BuildContext context,
    WidgetRef ref, {
    required String name,
  }) => [
    _SettingsSearchEntry(
      icon: Icons.person_outline_rounded,
      title: 'Profil bilgileri',
      subtitle: 'Ad, kullanıcı adı, biyografi ve avatar',
      onTap: () => context.push('/profile-edit'),
    ),
    _SettingsSearchEntry(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Cüzdan ve jetonlar',
      subtitle: 'Bakiye, harcamalar ve jeton hareketleri',
      onTap: () => context.push('/wallet'),
    ),
    _SettingsSearchEntry(
      icon: Icons.notifications_none_rounded,
      title: 'Bildirimler',
      subtitle: 'Hediye, mesaj ve etkileşim bildirimleri',
      onTap: () => context.push('/notifications'),
    ),
    _SettingsSearchEntry(
      icon: Icons.redeem_rounded,
      title: 'Hediye koleksiyonum',
      subtitle: 'Alınan hediyeler ve nadirlik seviyeleri',
      onTap: () => context.push(
        '/gift-collection?name=${Uri.encodeComponent(name)}',
      ),
    ),
    _SettingsSearchEntry(
      icon: Icons.emoji_events_outlined,
      title: 'Hediye merkezi',
      subtitle: 'Sezonluk koleksiyon, liderlik ve istek listesi',
      onTap: () => context.push('/gift-hub'),
    ),
    _SettingsSearchEntry(
      icon: Icons.block_outlined,
      title: 'Engellenen hesaplar',
      subtitle: 'Engellenen kullanıcıları yönet',
      onTap: () => _showBlocks(context, ref),
    ),
    _SettingsSearchEntry(
      icon: Icons.palette_outlined,
      title: 'Görünüm ve tema',
      subtitle: 'Sistem, açık veya koyu tema',
      onTap: () => showAppearanceSheet(context),
    ),
    _SettingsSearchEntry(
      icon: Icons.shield_outlined,
      title: 'Gizlilik ve güvenlik',
      subtitle: 'Şikâyet ve güvenlik araçları',
      onTap: () => context.push('/safety'),
    ),
    _SettingsSearchEntry(
      icon: Icons.history_rounded,
      title: 'Moderasyon geçmişi',
      subtitle: 'Engellenen mesajlar ve itiraz durumu',
      onTap: () => context.push('/moderation-history'),
    ),
    _SettingsSearchEntry(
      icon: Icons.gavel_outlined,
      title: 'Topluluk kuralları',
      subtitle: 'Saygılı ve güvenli topluluk ilkeleri',
      onTap: () => _showRules(context),
    ),
    _SettingsSearchEntry(
      icon: Icons.help_outline_rounded,
      title: 'Yardım merkezi',
      subtitle: 'Sorun giderme ve destek yolları',
      onTap: () => _showHelp(context),
    ),
    _SettingsSearchEntry(
      icon: Icons.cloud_upload_outlined,
      title: 'Bulut yedeği oluştur',
      subtitle: 'Tema ve tercihleri hesabına kaydet',
      onTap: () => _createCloudBackup(context, ref),
    ),
    _SettingsSearchEntry(
      icon: Icons.cloud_sync_outlined,
      title: 'Bulut yedekleri ve geri yükleme',
      subtitle: 'Cihazlar arası geri yükleme ve yedek geçmişi',
      onTap: () => _openBackupHistory(context, ref),
    ),
  ];

  Future<void> _openSearch(
    BuildContext context,
    List<_SettingsSearchEntry> entries,
  ) async {
    final selected = await showSearch<_SettingsSearchEntry?>(
      context: context,
      delegate: _SettingsSearchDelegate(
        entries: entries,
        searchTheme: Theme.of(context),
      ),
    );
    if (selected != null && context.mounted) selected.onTap();
  }

  Future<void> _createCloudBackup(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(appSettingsProvider);
    final prefs = ref.read(sharedPreferencesProvider);
    final api = ref.read(appApiProvider);
    Map<String, dynamic>? notifications;
    try {
      final result = await api.call('notification_prefs');
      if (result is Map) {
        notifications = Map<String, dynamic>.from(result);
      }
    } on Object {
      notifications = null;
    }
    final backup = <String, Object?>{
      'app': 'websachat',
      'version': 2,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'theme': prefs.getString(ThemeModeController.preferenceKey) ?? 'system',
      'settings': <String, Object?>{
        'gift_animations': settings.giftAnimations,
        'gift_confirm': settings.giftConfirm,
        'navigation_badge': settings.navigationBadge,
      },
      'notifications': notifications,
    };
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    final label =
        'Mobil yedek · ${two(now.day)}.${two(now.month)}.${now.year} '
        '${two(now.hour)}:${two(now.minute)}';
    try {
      await api.call('backup_create', {'label': label, 'data': backup});
      ref.invalidate(appQueryProvider(AppQuery('backup_list')));
      if (!context.mounted) return;
      await _resultDialog(
        context,
        title: 'Bulut yedeği oluşturuldu',
        body: 'Tema, uygulama ve bildirim tercihleri hesabına bağlı '
            'şifrelenmiş yedek olarak kaydedildi. Diğer cihazlarda '
            'Ayarlar > Bulut yedekleri bölümünden geri yükleyebilirsin.',
      );
    } on Object catch (error) {
      if (!context.mounted) return;
      await _resultDialog(
        context,
        title: 'Yedek oluşturulamadı',
        body: appErrorText(error),
        error: true,
      );
    }
  }

  Future<void> _openBackupHistory(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final query = AppQuery('backup_list');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Consumer(
        builder: (innerContext, innerRef, _) {
          final async = innerRef.watch(appQueryProvider(query));
          final data = async.value is Map
              ? Map<String, dynamic>.from(async.value as Map)
              : const <String, dynamic>{};
          final items = [
            for (final item in (data['items'] as List? ?? const []))
              if (item is Map) Map<String, dynamic>.from(item),
          ];
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(innerContext).height * .72,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Bulut yedekleri',
                          style: innerContext.text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Yenile',
                        onPressed: () => innerRef.invalidate(
                          appQueryProvider(query),
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                  Text(
                    'Bu hesapta son 20 yedek tutulur. Geri yükleme '
                    'cihazlar arasında aynı hesapla çalışır.',
                    style: innerContext.text.bodySmall?.copyWith(
                      color: innerContext.colors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (async.isLoading && items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (async.hasError && items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        appErrorText(async.error!),
                        style: innerContext.text.bodySmall?.copyWith(
                          color: innerContext.colors.error,
                        ),
                      ),
                    )
                  else if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'Henüz bulut yedeği yok.',
                          style: innerContext.text.bodySmall?.copyWith(
                            color: innerContext.colors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final item = items[index];
                          final id = item['id']?.toString() ?? '';
                          if (id.isEmpty) return const SizedBox.shrink();
                          return Container(
                            decoration: BoxDecoration(
                              color: innerContext.colors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: innerContext.colors.border,
                              ),
                            ),
                            child: ListTile(
                              leading: Icon(
                                item['encrypted'] == true
                                    ? Icons.lock_outline_rounded
                                    : Icons.cloud_outlined,
                              ),
                              title: Text(
                                item['label']?.toString() ?? 'Mobil yedek',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${_backupDate(item['created_at'])} · '
                                '${_backupSize(item['byte_size'])}'
                                '${item['encrypted'] == true ? ' · şifreli' : ''}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Geri yükle',
                                    onPressed: () async {
                                      Navigator.of(sheetContext).pop();
                                      await _restoreCloudBackup(
                                        context,
                                        ref,
                                        id,
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.restore_rounded,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Sil',
                                    onPressed: () async {
                                      final ok = await showDialog<bool>(
                                        context: sheetContext,
                                        builder: (dialogContext) =>
                                            AlertDialog(
                                              title: const Text('Yedeği sil'),
                                              content: const Text(
                                                'Bu bulut yedeği kalıcı olarak '
                                                'silinsin mi?',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        dialogContext,
                                                        false,
                                                      ),
                                                  child: const Text('Vazgeç'),
                                                ),
                                                FilledButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        dialogContext,
                                                        true,
                                                      ),
                                                  child: const Text('Sil'),
                                                ),
                                              ],
                                            ),
                                      );
                                      if (ok != true) return;
                                      try {
                                        await ref
                                            .read(appApiProvider)
                                            .call('backup_delete', {
                                              'id': id,
                                            });
                                        innerRef.invalidate(
                                          appQueryProvider(query),
                                        );
                                      } on Object catch (error) {
                                        if (!innerContext.mounted) return;
                                        ScaffoldMessenger.of(
                                          innerContext,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              appErrorText(error),
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: innerContext.colors.error,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _restoreCloudBackup(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bulut yedeğinden geri yükle'),
        content: const Text(
          'Bu yedekteki tema, uygulama ve bildirim tercihleri bu cihaza '
          'uygulanacak. Mevcut tercihler değişecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Geri yükle'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    try {
      final result = await ref.read(appApiProvider).call('backup_restore', {
        'id': id,
      });
      final root = result is Map
          ? Map<String, dynamic>.from(result)
          : const <String, dynamic>{};
      final data = root['data'] is Map
          ? Map<String, dynamic>.from(root['data'] as Map)
          : const <String, dynamic>{};
      if (data['app'] != 'websachat') {
        throw const FormatException('Geçersiz Websachat yedeği.');
      }
      final backupSettings = data['settings'];
      if (backupSettings is Map) {
        final notifier = ref.read(appSettingsProvider.notifier);
        if (backupSettings['gift_animations'] is bool) {
          await notifier.setGiftAnimations(
            backupSettings['gift_animations'] as bool,
          );
        }
        if (backupSettings['gift_confirm'] is bool) {
          await notifier.setGiftConfirm(backupSettings['gift_confirm'] as bool);
        }
        if (backupSettings['navigation_badge'] is bool) {
          await notifier.setNavigationBadge(
            backupSettings['navigation_badge'] as bool,
          );
        }
      }
      final notifications = data['notifications'];
      if (notifications is Map) {
        final args = <String, dynamic>{
          for (final key in const [
            'gifts',
            'messages',
            'calls',
            'social',
            'moderation',
          ])
            if (notifications[key] is bool) key: notifications[key],
        };
        if (args.isNotEmpty) {
          await ref.read(appApiProvider).call('notification_prefs', args);
          ref.invalidate(appQueryProvider(AppQuery('notification_prefs')));
        }
      }
      final theme = data['theme']?.toString();
      if (theme != null) {
        final mode = switch (theme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        await ref.read(themeModeProvider.notifier).setMode(mode);
      }
      ref.invalidate(appQueryProvider(AppQuery('backup_list')));
      if (!context.mounted) return;
      await _resultDialog(
        context,
        title: 'Yedek geri yüklendi',
        body: 'Bulut yedeğindeki tercihler bu cihaza uygulandı.',
      );
    } on Object catch (error) {
      if (!context.mounted) return;
      await _resultDialog(
        context,
        title: 'Yedek geri yüklenemedi',
        body: appErrorText(error),
        error: true,
      );
    }
  }

  String _backupDate(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return 'Tarih bilinmiyor';
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}.${two(date.month)}.${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  String _backupSize(Object? value) {
    final bytes = (value as num?)?.toInt() ?? 0;
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '$bytes B';
  }

  Future<void> _resultDialog(
    BuildContext context, {
    required String title,
    required String body,
    bool error = false,
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: error
                ? FilledButton.styleFrom(
                    backgroundColor: dialogContext.colors.error,
                  )
                : null,
            child: const Text('Tamam'),
          ),
        ],
      ),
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

class _NotificationChannels extends ConsumerWidget {
  const _NotificationChannels();

  static const _items = [
    ('gifts', Icons.card_giftcard_outlined, 'Hediye bildirimleri'),
    ('messages', Icons.chat_bubble_outline_rounded, 'Mesaj bildirimleri'),
    ('calls', Icons.call_outlined, 'Arama bildirimleri'),
    ('social', Icons.favorite_border_rounded, 'Etkileşim bildirimleri'),
    ('moderation', Icons.shield_outlined, 'Moderasyon bildirimleri'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = AppQuery('notification_prefs');
    final async = ref.watch(appQueryProvider(query));
    final data = async.value is Map
        ? Map<String, dynamic>.from(async.value as Map)
        : const <String, dynamic>{};
    if (async.isLoading && data.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (async.hasError && data.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          appErrorText(async.error!),
          style: context.text.bodySmall?.copyWith(
            color: context.colors.error,
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final item in _items)
          SwitchListTile(
            value: data[item.$1] != false,
            onChanged: (value) => _save(context, ref, item.$1, value),
            secondary: Icon(item.$2),
            title: Text(item.$3),
            subtitle: const Text('Hesabına kaydedilir'),
          ),
      ],
    );
  }

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    String key,
    bool value,
  ) async {
    try {
      await ref.read(appApiProvider).call('notification_prefs', {
        key: value,
      });
      ref.invalidate(appQueryProvider(AppQuery('notification_prefs')));
    } on Object catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(appErrorText(error))));
    }
  }
}

class _SettingsSearchEntry {
  const _SettingsSearchEntry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _SettingsSearchDelegate extends SearchDelegate<_SettingsSearchEntry?> {
  _SettingsSearchDelegate({
    required this.entries,
    required this.searchTheme,
  }) : super(searchFieldLabel: 'Ayarlarda ara');

  final List<_SettingsSearchEntry> entries;
  final ThemeData searchTheme;

  @override
  ThemeData appBarTheme(BuildContext context) => searchTheme;

  @override
  List<Widget>? buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(
        tooltip: 'Temizle',
        onPressed: () => query = '',
        icon: const Icon(Icons.close_rounded),
      ),
  ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
    tooltip: 'Geri',
    onPressed: () => close(context, null),
    icon: const BackButtonIcon(),
  );

  @override
  Widget buildResults(BuildContext context) => _results(context);

  @override
  Widget buildSuggestions(BuildContext context) => _results(context);

  Widget _results(BuildContext context) {
    final normalized = query.trim().toLowerCase();
    final found = [
      for (final entry in entries)
        if (normalized.isEmpty ||
            entry.title.toLowerCase().contains(normalized) ||
            entry.subtitle.toLowerCase().contains(normalized))
          entry,
    ];
    if (found.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Aramanla eşleşen ayar bulunamadı.',
            textAlign: TextAlign.center,
            style: searchTheme.textTheme.bodyMedium,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: found.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 56),
      itemBuilder: (_, index) {
        final entry = found[index];
        return ListTile(
          leading: Icon(entry.icon),
          title: Text(entry.title),
          subtitle: Text(entry.subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => close(context, entry),
        );
      },
    );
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
