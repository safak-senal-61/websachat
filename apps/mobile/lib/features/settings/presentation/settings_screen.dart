import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../../core/auth/session_controller.dart';
import '../../social/data/media_uploader.dart';
import '../../../core/motion/motion_system.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/animated_icon_button.dart';
import '../../../core/widgets/appearance_sheet.dart';
import '../../../core/widgets/custom_app_bar.dart';
import '../../../core/widgets/custom_bottom_sheet.dart';
import '../../../core/widgets/custom_dialog.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../data/app_settings.dart';

/// Ayarlar: hesap, cüzdan, hediye tercihleri, gizlilik ve yedekleme tek
/// sayfada. Bölümler satır içi başlıklarla ayrılır; her bölüm ilk açılışta
/// kısa bir gecikmeyle belirir.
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
    final loadingProfile = meAsync.isLoading && me.isEmpty;

    final name = _text(me['name'], 'Profil');
    final handle = _text(me['handle'], '');
    final bio = _text(me['bio'], '');
    final avatarId = me['avatar_media_id']?.toString() ?? '';
    final avatarUrl = avatarId.isEmpty ? null : mediaUrlOf(ref, avatarId);
    final level = _int(me['level'], 1);
    final coins = _int(wallet['coins'], _int(me['coins'], 0));
    final canClaim = wallet['can_claim'] == true;

    var sectionIndex = 0;
    Widget section(Widget child) =>
        RevealOnMount(
          delay: Duration(milliseconds: 30 * sectionIndex++),
          offset: const Offset(0, 0.04),
          child: child,
        );

    return Scaffold(
      backgroundColor: colors.background,
      appBar: CustomAppBar(
        title: 'Ayarlar',
        actions: [
          AnimatedIconButton(
            icon: LucideIcons.search,
            semanticLabel: 'Ayarlarda ara',
            onPressed: () => _openSearch(
              context,
              _searchEntries(context, ref, name: name),
            ),
          ),
          AnimatedIconButton(
            icon: LucideIcons.pencil,
            semanticLabel: 'Profili düzenle',
            onPressed: () => context.push('/profile-edit'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                context.pageGutter,
                AppSpacing.sm,
                context.pageGutter,
                AppSpacing.xxl,
              ),
              children: [
                section(
                  loadingProfile
                      ? const SkeletonShimmer(
                          child: SkeletonBox(
                            height: 116,
                            radius: AppRadii.media,
                          ),
                        )
                      : _profileCard(
                          context,
                          name: name,
                          handle: handle,
                          bio: bio,
                          level: level,
                          coins: coins,
                          avatarUrl: avatarUrl,
                        ),
                ),
                const SizedBox(height: AppSpacing.sm),
                section(
                  _quickActions(
                    context,
                    ref,
                    coins: coins,
                    canClaim: canClaim,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                section(const _SectionTitle('Cüzdan ve hediyeler')),
                const SizedBox(height: AppSpacing.xs),
                section(
                  _group(
                    context,
                    icon: LucideIcons.wallet,
                    title: 'Jetonlar',
                    subtitle: '${_number(coins)} jeton · bakiye ve hareketler',
                    initiallyExpanded: true,
                    children: [
                      _stats(context, [
                        _StatData(
                          icon: LucideIcons.coins,
                          label: 'Kalan jeton',
                          value: _number(coins),
                          tint: colors.accent,
                        ),
                        _StatData(
                          icon: LucideIcons.circlePlus,
                          label: 'Bugün eklenen',
                          value: _number(_int(wallet['today_added'], 0)),
                          caption:
                              'Bu hafta ${_number(_int(wallet['week_added'], 0))}',
                          tint: colors.success,
                        ),
                        _StatData(
                          icon: LucideIcons.circleMinus,
                          label: 'Bugün harcanan',
                          value: _number(_int(wallet['today_spent'], 0)),
                          caption:
                              'Bu hafta ${_number(_int(wallet['week_spent'], 0))}',
                          tint: colors.warning,
                        ),
                        _StatData(
                          icon: LucideIcons.piggyBank,
                          label: 'Toplam eklenen',
                          value: _number(_int(wallet['total_added'], 0)),
                          tint: colors.success,
                        ),
                        _StatData(
                          icon: LucideIcons.flame,
                          label: 'Toplam harcanan',
                          value: _number(_int(wallet['total_spent'], 0)),
                          tint: colors.warning,
                        ),
                        _StatData(
                          icon: LucideIcons.sparkles,
                          label: 'Seviye',
                          value: level.toString(),
                          caption:
                              '${_number(_int(wallet['xp'], _int(me['xp'], 0)))} XP',
                          tint: colors.info,
                        ),
                      ]),
                      _divider(context),
                      _SettingsRow(
                        icon: LucideIcons.wallet,
                        title: 'Cüzdan',
                        subtitle: 'Bakiye ve jeton hareketleri',
                        onTap: () => context.push('/wallet'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                section(
                  _group(
                    context,
                    icon: LucideIcons.gift,
                    title: 'Hediyeler ve süreler',
                    subtitle: 'Gönderilen, alınan hediyeler ve kullanım süresi',
                    children: [
                      _stats(context, [
                        _StatData(
                          icon: LucideIcons.gift,
                          label: 'Gönderilen hediye',
                          value: _number(_int(wallet['gift_sent_count'], 0)),
                          tint: colors.accent,
                        ),
                        _StatData(
                          icon: LucideIcons.banknote,
                          label: 'Hediye harcaması',
                          value: _number(_int(wallet['gift_spent'], 0)),
                          tint: colors.warning,
                        ),
                        _StatData(
                          icon: LucideIcons.packageOpen,
                          label: 'Alınan hediye',
                          value: _number(_int(wallet['gift_received_count'], 0)),
                          tint: colors.success,
                        ),
                        _StatData(
                          icon: LucideIcons.crown,
                          label: 'Hediye geliri',
                          value: _number(_int(wallet['gift_received'], 0)),
                          tint: colors.success,
                        ),
                        _StatData(
                          icon: LucideIcons.radio,
                          label: 'Oda süresi',
                          value: _duration(_int(wallet['room_minutes'], 0)),
                          caption:
                              'Bugün ${_duration(_int(wallet['today_room_minutes'], 0))}',
                          tint: colors.info,
                        ),
                        _StatData(
                          icon: LucideIcons.video,
                          label: 'Arama süresi',
                          value: _duration(_int(wallet['call_minutes'], 0)),
                          caption:
                              'Bugün ${_duration(_int(wallet['today_call_minutes'], 0))}',
                          tint: colors.info,
                        ),
                      ]),
                      _divider(context),
                      _SettingsRow(
                        icon: LucideIcons.packageOpen,
                        title: 'Hediye koleksiyonum',
                        subtitle: 'Aldığın hediyeler, adetler ve nadirlik',
                        onTap: () => context.push(
                          '/gift-collection?name=${Uri.encodeComponent(name)}',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),
                section(const _SectionTitle('Hesap')),
                const SizedBox(height: AppSpacing.xs),
                section(
                  _card(
                    context,
                    [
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
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),
                section(const _SectionTitle('Hediye ve görünüm')),
                const SizedBox(height: AppSpacing.xs),
                section(
                  _card(
                    context,
                    [
                      _SettingsSwitch(
                        icon: LucideIcons.sparkles,
                        title: 'Hediye animasyonları',
                        subtitle:
                            'Gönderimden sonra yükselen hediye ve patlama efekti',
                        value: settings.giftAnimations,
                        onChanged: (value) => ref
                            .read(appSettingsProvider.notifier)
                            .setGiftAnimations(value),
                      ),
                      _SettingsSwitch(
                        icon: LucideIcons.volume2,
                        title: 'Arayüz sesleri',
                        subtitle:
                            'Dokunma, onay, hata ve bildirim sesleri kısık çalar',
                        value: settings.uiSounds,
                        onChanged: (value) =>
                            ref.read(appSettingsProvider.notifier).setUiSounds(value),
                      ),
                      _SettingsSwitch(
                        icon: LucideIcons.listChecks,
                        title: 'Göndermeden önce onay',
                        subtitle: 'Jeton harcamadan önce özet gösterilir',
                        value: settings.giftConfirm,
                        onChanged: (value) => ref
                            .read(appSettingsProvider.notifier)
                            .setGiftConfirm(value),
                      ),
                      _SettingsSwitch(
                        icon: LucideIcons.badgeCheck,
                        title: 'Gezinme rozeti',
                        subtitle: 'Okunmamış mesaj sayısını alt menüde göster',
                        value: settings.navigationBadge,
                        onChanged: (value) => ref
                            .read(appSettingsProvider.notifier)
                            .setNavigationBadge(value),
                      ),
                      _SettingsRow(
                        icon: LucideIcons.palette,
                        title: 'Görünüm',
                        subtitle: 'Sistem, açık veya koyu tema',
                        onTap: () => showAppearanceSheet(context),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),
                section(const _SectionTitle('Ayarlar ve yedekleme')),
                const SizedBox(height: AppSpacing.xs),
                section(
                  _card(
                    context,
                    [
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
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),
                section(const _SectionTitle('Gizlilik ve destek')),
                const SizedBox(height: AppSpacing.xs),
                section(
                  _card(
                    context,
                    [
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
                        trailing: Text(
                          'Türkçe',
                          style: context.text.labelMedium,
                        ),
                        onTap: () => _notice(
                          context,
                          'Şu anda yalnızca Türkçe destekleniyor.',
                        ),
                      ),
                      const _SettingsRow(
                        icon: LucideIcons.info,
                        title: 'Sürüm',
                        subtitle: 'Websachat mobil',
                        trailingText: '0.1.0+1',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),
                section(
                  _card(
                    context,
                    [
                      _SettingsRow(
                        icon: LucideIcons.logOut,
                        title: 'Oturumu kapat',
                        subtitle: 'Bu cihazdaki oturum sonlandırılır',
                        tone: colors.error,
                        onTap: () => _signOut(context, ref),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: Text(
                    'Websachat · güvenli sohbet ve topluluk',
                    style: context.text.labelSmall?.copyWith(
                      color: colors.textDisabled,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---- builders ----------------------------------------------------------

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
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.media),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileAvatar(
              name: name,
              imageUrl: avatarUrl,
              size: AppSizes.avatarLarge,
            ),
            const SizedBox(width: AppSpacing.sm),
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
                          horizontal: AppSpacing.xs,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accentSoft,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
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
                    Text(
                      '@$handle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall,
                    ),
                  ],
                  if (bio.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      bio,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Icon(LucideIcons.coins, size: 16, color: colors.accent),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${_number(coins)} jeton',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelLarge?.copyWith(
                            color: colors.accent,
                          ),
                        ),
                      ),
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
          child: _QuickAction(
            icon: LucideIcons.wallet,
            label: 'Cüzdan',
            value: '${_number(coins)} jeton',
            onTap: () => context.push('/wallet'),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuickAction(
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

  Widget _divider(BuildContext context) =>
      Divider(height: 1, indent: 66, color: context.colors.divider);

  Widget _card(BuildContext context, List<Widget> children) {
    final colors = context.colors;
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.media),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) _divider(context),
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.media),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            0,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          shape: const Border(),
          collapsedShape: const Border(),
          leading: _IconTile(icon),
          title: Text(title, style: context.text.titleSmall),
          subtitle: Text(subtitle, style: context.text.labelMedium),
          children: children,
        ),
      ),
    );
  }

  /// Compact stat grid. Uses rows instead of a fixed-height grid so larger
  /// text sizes never overflow.
  Widget _stats(BuildContext context, List<_StatData> data) {
    final rows = <Widget>[];
    for (var i = 0; i < data.length; i += 2) {
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _StatCard(data: data[i])),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: i + 1 < data.length
                  ? _StatCard(data: data[i + 1])
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < data.length) rows.add(const SizedBox(height: AppSpacing.xs));
    }
    return Column(children: rows);
  }

  // ---- actions -----------------------------------------------------------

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
      subtitle: 'Panodaki Websachat ayar yedeğini uygula',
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
    final confirm = await showConfirmDialog(
      context,
      title: 'Yedekten geri yükle',
      message: 'Panodaki tema ve uygulama tercihleri bu cihaza uygulanacak. '
          'Mevcut tercihler değişecek.',
      confirmLabel: 'Geri yükle',
    );
    if (!confirm || !context.mounted) return;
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
      builder: (dialogContext) => CustomDialog(
        title: title,
        message: body,
        actions: (ctx) => [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: error
                ? FilledButton.styleFrom(
                    backgroundColor: ctx.colors.error,
                    foregroundColor: ctx.colors.onAccent,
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
      MotionFeedback.success();
      ref.invalidate(appQueryProvider(AppQuery('wallet')));
      ref.invalidate(appQueryProvider(AppQuery('me')));
      if (context.mounted) _notice(context, '50 jeton hesabına eklendi.');
    } on Object catch (error) {
      MotionFeedback.error();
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
    await showCustomBottomSheet<void>(
      context,
      title: 'Engellenen hesaplar',
      builder: (sheetContext) => blocks.isEmpty
          ? const EmptyState(
              icon: LucideIcons.ban,
              title: 'Engellenen hesap yok',
              message: 'Birini engellediğinde burada listelenir.',
            )
          : ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              itemCount: blocks.whereType<Map>().length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (_, index) {
                final item = blocks.whereType<Map>().elementAt(index);
                final name = _text(item['name'], 'Kullanıcı');
                final handle = _text(item['handle'], '');
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ProfileAvatar(name: name),
                  title: Text(name, style: context.text.titleSmall),
                  subtitle: Text(handle.isEmpty ? 'Engelli' : '@$handle'),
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
                );
              },
            ),
    );
  }

  Future<void> _showRules(BuildContext context) =>
      showDialog<void>(
        context: context,
        builder: (dialogContext) => CustomDialog(
          title: 'Topluluk kuralları',
          message:
              'Herkese saygılı ol. Taciz, nefret söylemi, spam ve yasa dışı içerik '
              'yasaktır. Başkalarını rahatsız eden hesapları engelleyebilir ve '
              'bildirebilirsin.',
          actions: (ctx) => [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );

  Future<void> _showHelp(BuildContext context) => showDialog<void>(
    context: context,
    builder: (dialogContext) => CustomDialog(
      title: 'Yardım merkezi',
      message:
          'Sorun bildirimi, güvenlik ve hesap araçları için gizlilik ve '
          'güvenlik sayfasını kullanabilirsin. Bağlantı sorunlarında önce '
          'internetini ve oturumunu kontrol et.',
      actions: (ctx) => [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Kapat'),
        ),
        FilledButton.tonal(
          onPressed: () {
            Navigator.pop(ctx);
            context.push('/safety');
          },
          child: const Text('Güvenlik sayfası'),
        ),
      ],
    ),
  );

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirm = await showConfirmDialog(
      context,
      title: 'Oturumu kapat',
      message: 'Bu cihazdaki oturum sonlandırılsın mı?',
      confirmLabel: 'Kapat',
      destructive: true,
    );
    if (!confirm || !context.mounted) return;
    await ref.read(sessionControllerProvider.notifier).signOut();
    if (context.mounted) context.go('/login');
  }

  void _notice(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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

// ---- small pieces ---------------------------------------------------------

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: AppSpacing.xxs),
    child: Text(
      title.toUpperCase(),
      style: context.text.labelSmall?.copyWith(
        color: context.colors.textSecondary,
        letterSpacing: 1.0,
      ),
    ),
  );
}

class _IconTile extends StatelessWidget {
  const _IconTile(this.icon, {this.tone});

  final IconData icon;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tints = [colors.accent, colors.info, colors.success, colors.warning];
    final tint = tone ?? tints[icon.codePoint % tints.length];
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadii.control - 2),
      ),
      child: Icon(icon, size: AppSizes.iconMedium - 1, color: tint),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.trailingText,
    this.tone,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final String? trailingText;
  final Color? tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      leading: _IconTile(icon, tone: tone),
      title: Text(
        title,
        style: context.text.titleSmall?.copyWith(color: tone),
      ),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing:
          trailing ??
          (trailingText != null
              ? Text(trailingText!, style: context.text.labelMedium)
              : onTap == null
              ? null
              : Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: colors.textSecondary,
                )),
    );
  }
}

class _SettingsSwitch extends StatelessWidget {
  const _SettingsSwitch({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      secondary: _IconTile(icon),
      title: Text(title, style: context.text.titleSmall),
      subtitle: Text(subtitle),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.media),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(icon, color: colors.accent, size: AppSizes.iconMedium),
              const SizedBox(width: AppSpacing.xs),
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
}

class _StatData {
  const _StatData({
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
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});

  final _StatData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(data.icon, size: AppSizes.iconSmall, color: data.tint),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleLarge?.copyWith(color: data.tint),
          ),
          if (data.caption != null)
            Text(
              data.caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
        ],
      ),
    );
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
    icon: const Icon(LucideIcons.arrowLeft),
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
    final colors =
        context.colors;
    if (found.isEmpty) {
      return EmptyState(
        icon: LucideIcons.searchX,
        title: 'Ayar bulunamadı',
        message: 'Aramanla eşleşen bir ayar yok. Başka bir kelime dene.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      itemCount: found.length,
      separatorBuilder: (_, _) =>
          Divider(height: 1, indent: 56, color: colors.divider),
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
