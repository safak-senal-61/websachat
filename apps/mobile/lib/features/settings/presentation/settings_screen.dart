import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/appearance_sheet.dart';
import '../../social/data/media_uploader.dart';
import '../data/app_settings.dart';
import '../../../core/media/media_image.dart';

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
        : mediaUrlOf(ref, avatarId);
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
            icon: const Icon(LucideIcons.search),
          ),
          IconButton(
            tooltip: 'Profili düzenle',
            onPressed: () => context.push('/profile-edit'),
            icon: const Icon(LucideIcons.pencil),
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
            _sectionTitle(context, 'Cüzdan ve hediyeler'),
            const SizedBox(height: 8),
            _group(
              context,
              icon: LucideIcons.wallet,
              title: 'Jetonlar',
              subtitle: '${_number(coins)} jeton · bakiye ve hareketler',
              initiallyExpanded: true,
              children: [
                _statsGrid(context, [
              _StatCard(
                icon: LucideIcons.coins,
                label: 'Kalan jeton',
                value: _number(coins),
                tint: colors.accent,
              ),
              _StatCard(
                icon: LucideIcons.circlePlus,
                label: 'Bugün eklenen',
                value: _number(_int(wallet['today_added'], 0)),
                caption: 'Bu hafta ${_number(_int(wallet['week_added'], 0))}',
                tint: colors.success,
              ),
              _StatCard(
                icon: LucideIcons.circleMinus,
                label: 'Bugün harcanan',
                value: _number(_int(wallet['today_spent'], 0)),
                caption: 'Bu hafta ${_number(_int(wallet['week_spent'], 0))}',
                tint: colors.warning,
              ),
              _StatCard(
                icon: LucideIcons.piggyBank,
                label: 'Toplam eklenen',
                value: _number(_int(wallet['total_added'], 0)),
                tint: colors.success,
              ),
              _StatCard(
                icon: LucideIcons.flame,
                label: 'Toplam harcanan',
                value: _number(_int(wallet['total_spent'], 0)),
                tint: colors.warning,
              ),
              _StatCard(
                icon: LucideIcons.sparkles,
                label: 'Seviye',
                value: level.toString(),
                caption: '${_number(_int(wallet['xp'], _int(me['xp'], 0)))} XP',
                tint: colors.info,
              ),
            ]),
                const SizedBox(height: 10),
                _sectionCard(context, [
                  _SettingsRow(
                    icon: LucideIcons.wallet,
                    title: 'Cüzdan',
                    subtitle: 'Bakiye ve jeton hareketleri',
                    onTap: () => context.push('/wallet'),
                  ),
                ]),
              ],
            ),
            const SizedBox(height: 10),
            _group(
              context,
              icon: LucideIcons.gift,
              title: 'Hediyeler ve süreler',
              subtitle: 'Gönderilen, alınan hediyeler ve kullanım süresi',
              children: [
                _statsGrid(context, [
              _StatCard(
                icon: LucideIcons.gift,
                label: 'Gönderilen hediye',
                value: _number(_int(wallet['gift_sent_count'], 0)),
                tint: colors.accent,
              ),
              _StatCard(
                icon: LucideIcons.banknote,
                label: 'Hediye harcaması',
                value: _number(_int(wallet['gift_spent'], 0)),
                tint: colors.warning,
              ),
              _StatCard(
                icon: LucideIcons.packageOpen,
                label: 'Alınan hediye',
                value: _number(_int(wallet['gift_received_count'], 0)),
                tint: colors.success,
              ),
              _StatCard(
                icon: LucideIcons.crown,
                label: 'Hediye geliri',
                value: _number(_int(wallet['gift_received'], 0)),
                tint: colors.success,
              ),
              _StatCard(
                icon: LucideIcons.radio,
                label: 'Oda süresi',
                value: _duration(_int(wallet['room_minutes'], 0)),
                caption: 'Bugün ${_duration(_int(wallet['today_room_minutes'], 0))}',
                tint: colors.info,
              ),
              _StatCard(
                icon: LucideIcons.video,
                label: 'Arama süresi',
                value: _duration(_int(wallet['call_minutes'], 0)),
                caption: 'Bugün ${_duration(_int(wallet['today_call_minutes'], 0))}',
                tint: colors.info,
              ),
            ]),
                const SizedBox(height: 10),
                _sectionCard(context, [
                  _SettingsRow(
                    icon: LucideIcons.packageOpen,
                    title: 'Hediye koleksiyonum',
                    subtitle: 'Aldığın hediyeler, adetler ve nadirlik',
                    onTap: () => context.push(
                      '/gift-collection?name=${Uri.encodeComponent(name)}',
                    ),
                  ),
                ]),
              ],
            ),
            const SizedBox(height: 22),
            _sectionTitle(context, 'Hesap'),
            const SizedBox(height: 8),
            _sectionCard(context, [
              _SettingsRow(
                icon: LucideIcons.user,
                title: 'Profil bilgileri',
                subtitle: 'Ad, kullanıcı adı, biyografi ve avatar',
                onTap: () => context.push('/profile-edit'),
              ),
              _SettingsRow(
                icon: LucideIcons.bell,
                title: 'Bildirimler',
                subtitle: 'Hediye, mesaj ve etkileşim bildirimleri',
                onTap: () => context.push('/notifications'),
              ),
              _SettingsRow(
                icon: LucideIcons.ban,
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
                secondary: _IconTile(LucideIcons.sparkles),
                title: const Text('Hediye animasyonları'),
                subtitle: const Text('Gönderimden sonra yükselen hediye ve patlama efekti'),
              ),
              SwitchListTile(
                value: settings.giftConfirm,
                onChanged: (value) =>
                    ref.read(appSettingsProvider.notifier).setGiftConfirm(value),
                secondary: _IconTile(LucideIcons.listChecks),
                title: const Text('Göndermeden önce onay'),
                subtitle: const Text('Jeton harcamadan önce özet gösterilir'),
              ),
              SwitchListTile(
                value: settings.navigationBadge,
                onChanged: (value) =>
                    ref.read(appSettingsProvider.notifier).setNavigationBadge(value),
                secondary: _IconTile(LucideIcons.badgeCheck),
                title: const Text('Gezinme rozeti'),
                subtitle: const Text('Okunmamış mesaj sayısını alt menüde göster'),
              ),
              _SettingsRow(
                icon: LucideIcons.palette,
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
                icon: LucideIcons.scanSearch,
                title: 'Ayarlarda ara',
                subtitle: 'Cüzdan, bildirim, gizlilik ve diğer ayarları bul',
                onTap: () => _openSearch(
                  context,
                  _searchEntries(context, ref, name: name),
                ),
              ),
              _SettingsRow(
                icon: LucideIcons.fileUp,
                title: 'Tercihleri dışa aktar',
                subtitle: 'Tema ve uygulama tercihlerini panoya kopyala',
                onTap: () => _exportPreferences(context, ref),
              ),
              _SettingsRow(
                icon: LucideIcons.archiveRestore,
                title: 'Yedekten geri yükle',
                subtitle: 'Panodaki Websachat ayar yedeğini uygula',
                onTap: () => _importPreferences(context, ref),
              ),
            ]),
            const SizedBox(height: 22),
            _sectionTitle(context, 'Gizlilik ve destek'),
            const SizedBox(height: 8),
            _sectionCard(context, [
              _SettingsRow(
                icon: LucideIcons.shieldCheck,
                title: 'Gizlilik ve güvenlik',
                subtitle: 'Şikâyet, güvenlik ve topluluk araçları',
                onTap: () => context.push('/safety'),
              ),
              _SettingsRow(
                icon: LucideIcons.history,
                title: 'Moderasyon geçmişi',
                subtitle: 'Engellenen mesajlar, inceleme durumu ve itiraz',
                onTap: () => context.push('/moderation-history'),
              ),
              _SettingsRow(
                icon: LucideIcons.gavel,
                title: 'Topluluk kuralları',
                subtitle: 'Saygılı ve güvenli topluluk ilkeleri',
                onTap: () => _showRules(context),
              ),
              _SettingsRow(
                icon: LucideIcons.circleHelp,
                title: 'Yardım merkezi',
                subtitle: 'Sorun giderme ve destek yolları',
                onTap: () => _showHelp(context),
              ),
              _SettingsRow(
                icon: LucideIcons.languages,
                title: 'Dil',
                subtitle: 'Türkçe',
                trailing: Text('Türkçe', style: context.text.labelMedium),
                onTap: () => _notice(context, 'Şu anda yalnızca Türkçe destekleniyor.'),
              ),
              _SettingsRow(
                icon: LucideIcons.info,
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
                leading: Icon(LucideIcons.logOut, color: colors.error),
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
            backgroundImage: avatarUrl == null ? null : mediaImageProvider(avatarUrl),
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
                    Icon(LucideIcons.coins, size: 16, color: colors.accent),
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
            icon: LucideIcons.coins,
            label: 'Cüzdan',
            value: '${_number(coins)} jeton',
            onTap: () => context.push('/wallet'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickAction(
            context,
            icon: LucideIcons.gift,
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
              Divider(height: 1, indent: 66, color: colors.divider),
          ],
        ],
      ),
    );
  }

  Widget _group(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
    bool initiallyExpanded = false,
  }) {
    final colors = context.colors;
    return Material(
      color: colors.card,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          shape: const Border(),
          collapsedShape: const Border(),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: colors.accent, size: 22),
          ),
          title: Text(title, style: context.text.titleSmall),
          subtitle: Text(subtitle, style: context.text.labelMedium),
          children: children,
        ),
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
      icon: LucideIcons.user,
      title: 'Profil bilgileri',
      subtitle: 'Ad, kullanıcı adı, biyografi ve avatar',
      onTap: () => context.push('/profile-edit'),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.wallet,
      title: 'Cüzdan ve jetonlar',
      subtitle: 'Bakiye, harcamalar ve jeton hareketleri',
      onTap: () => context.push('/wallet'),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.bell,
      title: 'Bildirimler',
      subtitle: 'Hediye, mesaj ve etkileşim bildirimleri',
      onTap: () => context.push('/notifications'),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.packageOpen,
      title: 'Hediye koleksiyonum',
      subtitle: 'Alınan hediyeler ve nadirlik seviyeleri',
      onTap: () => context.push(
        '/gift-collection?name=${Uri.encodeComponent(name)}',
      ),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.ban,
      title: 'Engellenen hesaplar',
      subtitle: 'Engellenen kullanıcıları yönet',
      onTap: () => _showBlocks(context, ref),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.palette,
      title: 'Görünüm ve tema',
      subtitle: 'Sistem, açık veya koyu tema',
      onTap: () => showAppearanceSheet(context),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.shieldCheck,
      title: 'Gizlilik ve güvenlik',
      subtitle: 'Şikâyet ve güvenlik araçları',
      onTap: () => context.push('/safety'),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.history,
      title: 'Moderasyon geçmişi',
      subtitle: 'Engellenen mesajlar ve itiraz durumu',
      onTap: () => context.push('/moderation-history'),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.gavel,
      title: 'Topluluk kuralları',
      subtitle: 'Saygılı ve güvenli topluluk ilkeleri',
      onTap: () => _showRules(context),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.circleHelp,
      title: 'Yardım merkezi',
      subtitle: 'Sorun giderme ve destek yolları',
      onTap: () => _showHelp(context),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.fileUp,
      title: 'Tercihleri dışa aktar',
      subtitle: 'Tema ve uygulama tercihlerini panoya kopyala',
      onTap: () => _exportPreferences(context, ref),
    ),
    _SettingsSearchEntry(
      icon: LucideIcons.archiveRestore,
      title: 'Yedekten geri yükle',
      subtitle: 'Panodaki ayar yedeğini uygula',
      onTap: () => _importPreferences(context, ref),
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

  Future<void> _exportPreferences(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(appSettingsProvider);
    final prefs = ref.read(sharedPreferencesProvider);
    final backup = <String, Object?>{
      'app': 'websachat',
      'version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'theme': prefs.getString(ThemeModeController.preferenceKey) ?? 'system',
      'settings': <String, Object?>{
        'gift_animations': settings.giftAnimations,
        'gift_confirm': settings.giftConfirm,
        'navigation_badge': settings.navigationBadge,
      },
    };
    final encoded = const JsonEncoder.withIndent('  ').convert(backup);
    await Clipboard.setData(ClipboardData(text: encoded));
    if (!context.mounted) return;
    await _resultDialog(
      context,
      title: 'Tercihler dışa aktarıldı',
      body: 'Tema ve uygulama tercihleri panoya kopyalandı. '
          'Bu metni güvenli bir yerde saklayabilirsin.',
    );
  }

  Future<void> _importPreferences(BuildContext context, WidgetRef ref) async {
    Map<String, dynamic> backup;
    try {
      final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
      final text = clipboard?.text?.trim() ?? '';
      if (text.isEmpty) {
        if (context.mounted) {
          await _resultDialog(
            context,
            title: 'Yedek bulunamadı',
            body: 'Önce dışa aktardığın ayar metnini panoya kopyala.',
            error: true,
          );
        }
        return;
      }
      final decoded = jsonDecode(text);
      if (decoded is! Map || decoded['app'] != 'websachat') {
        throw const FormatException();
      }
      backup = Map<String, dynamic>.from(decoded);
    } on Object {
      if (context.mounted) {
        await _resultDialog(
          context,
          title: 'Geçersiz yedek',
          body: 'Panodaki metin geçerli bir Websachat ayar yedeği değil.',
          error: true,
        );
      }
      return;
    }
    if (!context.mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Yedekten geri yükle'),
        content: const Text(
          'Panodaki tema ve uygulama tercihleri bu cihaza uygulanacak. '
          'Mevcut tercihler değişecek.',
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
    final settings = backup['settings'];
    if (settings is Map) {
      final notifier = ref.read(appSettingsProvider.notifier);
      if (settings['gift_animations'] is bool) {
        await notifier.setGiftAnimations(settings['gift_animations'] as bool);
      }
      if (settings['gift_confirm'] is bool) {
        await notifier.setGiftConfirm(settings['gift_confirm'] as bool);
      }
      if (settings['navigation_badge'] is bool) {
        await notifier.setNavigationBadge(settings['navigation_badge'] as bool);
      }
    }
    final theme = backup['theme']?.toString();
    if (theme != null) {
      final mode = switch (theme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      await ref.read(themeModeProvider.notifier).setMode(mode);
    }
    if (context.mounted) {
      await _resultDialog(
        context,
        title: 'Yedek geri yüklendi',
        body: 'Tema ve uygulama tercihleri bu cihaza uygulandı.',
      );
    }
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
                      leading: const Icon(LucideIcons.ban),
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
        icon: const Icon(LucideIcons.x),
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
          trailing: const Icon(LucideIcons.chevronRight),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: _IconTile(icon),
      title: Text(title, style: context.text.titleSmall),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing:
          trailing ??
          Icon(
            LucideIcons.chevronRight,
            size: 18,
            color: context.colors.textSecondary,
          ),
    );
  }
}

/// Ayar satırlarının solundaki renkli, yuvarlatılmış ikon kutusu.
class _IconTile extends StatelessWidget {
  const _IconTile(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tints = [colors.accent, colors.info, colors.success, colors.warning];
    final tint = tints[icon.codePoint % tints.length];
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tint.withValues(alpha: 0.26),
            tint.withValues(alpha: 0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tint.withValues(alpha: 0.22)),
      ),
      child: Icon(icon, size: 19, color: tint),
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
