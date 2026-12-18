import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/wordmark.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});
  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  int selectedTab = 0;
  final filters = const ['SANA Ã–ZEL', 'SES', 'CANLI', 'VÄ°DEO'];
  int selectedFilter = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 7),
              child: Row(children: [const Wordmark(), const Spacer(), _RoundIcon(icon: Icons.search, onTap: () => _toast('Arama yakÄ±nda burada')), const SizedBox(width: 10), _RoundIcon(icon: Icons.notifications_none, onTap: () => _toast('Bildirimlerin burada gÃ¶rÃ¼necek'))]),
            ),
            Expanded(child: _ExploreContent(filters: filters, selectedFilter: selectedFilter, onFilterChanged: (value) => setState(() => selectedFilter = value), onJoin: () => context.push('/calls'))),
            Container(
              color: colors.surface,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Column(children: [
                Row(children: [
                  _NavItem(icon: Icons.home_outlined, label: 'KeÅŸfet', selected: selectedTab == 0, onTap: () => setState(() => selectedTab = 0)),
                  _NavItem(icon: Icons.headphones_outlined, label: 'Odalar', selected: selectedTab == 1, onTap: () => setState(() => selectedTab = 1)),
                  _NavItem(icon: Icons.article_outlined, label: 'AkÄ±ÅŸ', selected: selectedTab == 2, onTap: () => setState(() => selectedTab = 2)),
                  _NavItem(icon: Icons.chat_bubble_outline, label: 'Mesajlar', selected: selectedTab == 3, onTap: () => setState(() => selectedTab = 3)),
                  _NavItem(icon: Icons.person_outline, label: 'Profil', selected: selectedTab == 4, onTap: () => setState(() => selectedTab = 4)),
                ]),
                const SizedBox(height: 10),
                Container(width: 106, height: 4, decoration: BoxDecoration(color: colors.textDisabled, borderRadius: BorderRadius.circular(2))),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  void _toast(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class _ExploreContent extends StatelessWidget {
  const _ExploreContent({required this.filters, required this.selectedFilter, required this.onFilterChanged, required this.onJoin});
  final List<String> filters;
  final int selectedFilter;
  final ValueChanged<int> onFilterChanged;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      children: [
        Text('CANLI KEÅÄ°F', style: context.text.labelSmall?.copyWith(color: colors.accent, letterSpacing: 1.1, fontSize: 10)),
        const SizedBox(height: 8),
        Text('FrekansÄ±nÄ± bul.', style: context.text.displaySmall?.copyWith(fontSize: 34, height: 1.12, fontWeight: FontWeight.w800, letterSpacing: -1.1)),
        const SizedBox(height: 8),
        Text('Sohbete katÄ±l, yeni insanlarla tanÄ±ÅŸ.', style: context.text.bodyMedium?.copyWith(color: colors.textSecondary)),
        const SizedBox(height: 14),
        Wrap(spacing: 7, children: [for (var i = 0; i < filters.length; i++) _Filter(label: filters[i], selected: i == selectedFilter, onTap: () => onFilterChanged(i), color: i == 2 ? const Color(0xFFFF8DBA) : i == 3 ? const Color(0xFFBC9FFF) : null)]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: colors.card, borderRadius: BorderRadius.circular(20)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(borderRadius: BorderRadius.circular(13), child: Image.asset('assets/images/night_frequency.png', width: double.infinity, height: 152, fit: BoxFit.cover)),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Gece FrekansÄ±', style: context.text.titleLarge), const SizedBox(height: 2), Text('Duru YÄ±lmaz Â· 128 dinleyici', style: context.text.bodySmall)])), _PillButton(label: 'KATIL', onTap: onJoin)]),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [Expanded(child: Text('Åu an yayÄ±nda', style: context.text.titleLarge)), Text('TÃ¼mÃ¼nÃ¼ gÃ¶r', style: context.text.labelLarge?.copyWith(color: colors.accent))]),
        const SizedBox(height: 10),
        Row(children: [Expanded(child: _LiveCard(image: 'assets/images/studio_night.png', title: 'StÃ¼dyo Gece', meta: 'CANLI Â· 842', metaColor: const Color(0xFFFF8DBA))), const SizedBox(width: 10), Expanded(child: _LiveCard(image: 'assets/images/city_sound.png', title: 'Åehrin sesi', meta: 'VÄ°DEO Â· 0:28', metaColor: const Color(0xFFBC9FFF)))]),
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(color: context.colors.card, shape: const CircleBorder(), child: InkWell(onTap: onTap, customBorder: const CircleBorder(), child: SizedBox(width: 38, height: 38, child: Icon(icon, size: 18))));
}

class _Filter extends StatelessWidget {
  const _Filter({required this.label, required this.selected, required this.onTap, this.color});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(100), child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: selected ? context.colors.accent : context.colors.accentSoft, borderRadius: BorderRadius.circular(100)), child: Text(label, style: context.text.labelSmall?.copyWith(color: selected ? context.colors.onStrong : (color ?? context.colors.accent), fontSize: 10))));
}

class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(100), child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: context.colors.accent, borderRadius: BorderRadius.circular(100)), child: Text(label, style: context.text.labelSmall?.copyWith(color: context.colors.onStrong, fontSize: 10))));
}

class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.image, required this.title, required this.meta, required this.metaColor});
  final String image;
  final String title;
  final String meta;
  final Color metaColor;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: context.colors.card, borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [ClipRRect(borderRadius: BorderRadius.circular(9), child: AspectRatio(aspectRatio: 154 / 95, child: Image.asset(image, fit: BoxFit.cover))), const SizedBox(height: 5), Text(title, style: context.text.titleSmall?.copyWith(fontSize: 13)), const SizedBox(height: 2), Text(meta, style: context.text.labelSmall?.copyWith(color: metaColor, fontSize: 10))]));
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) { final color = selected ? context.colors.accent : context.colors.textSecondary; return Expanded(child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12), child: Column(children: [Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5), decoration: BoxDecoration(color: selected ? context.colors.accent : Colors.transparent, borderRadius: BorderRadius.circular(12)), child: Icon(icon, size: 19, color: selected ? context.colors.onStrong : color)), const SizedBox(height: 4), Text(label, style: context.text.labelSmall?.copyWith(color: color, fontSize: 10))]))); }
}
