import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/wordmark.dart';

const String onboardingCompleteKey = 'onboarding.complete';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  bool get _isLast => _page == 2;

  Future<void> _finish() async {
    await ref
        .read(sharedPreferencesProvider)
        .setBool(onboardingCompleteKey, true);
    if (mounted) context.go('/login');
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    _pageController.nextPage(
      duration: AppMotion.emphasis,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 7),
              child: Row(
                children: [
                  const Wordmark(fontSize: 27),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    child: Text(
                      'Atla',
                      style: context.text.labelLarge?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (value) => setState(() => _page = value),
                children: [
                  _WelcomePage(onLogin: _finish),
                  _AccountPage(),
                  _InterestPage(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Column(
                children: [
                  PrimaryButton(
                    label: _isLast ? 'Devam et' : 'Başlayalım',
                    onPressed: _next,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 106,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.textDisabled,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      children: [
        _Kicker('YENİ NESİL SOSYAL ALAN'),
        const SizedBox(height: 8),
        Text(
          'Sohbet burada başlar.',
          style: context.text.displaySmall?.copyWith(
            fontSize: 34,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Bir odaya gir, sesini aç ve aynı frekanstaki insanlarla tanış.',
          style: context.text.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Image.asset(
                  'assets/images/night_frequency.png',
                  height: 274,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 11),
              const Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _Tag('SES ODALARI'),
                  _Tag('CANLI YAYIN', color: Color(0xFFFF8DBA)),
                  _Tag('KISA VİDEO', color: Color(0xFFBC9FFF)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: colors.card,
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Zaten bir hesabın var?', style: context.text.titleSmall),
              const SizedBox(height: 5),
              TextButton(
                onPressed: onLogin,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                ),
                child: const Text('Giriş yap  →'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountPage extends StatelessWidget {
  const _AccountPage();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      children: [
        const _Kicker('01 / 02 · HESAP BİLGİLERİ'),
        const SizedBox(height: 8),
        Text(
          'İlk paylaşımını yap.',
          style: context.text.displaySmall?.copyWith(
            fontSize: 34,
            height: 1.12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Kendine bir kullanıcı adı seç ve topluluğa kat.',
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(height: 18),
        _Field(
          label: 'Görünen ad',
          hint: 'Adın ve soyadın',
          icon: LucideIcons.user,
        ),
        _Field(label: 'Kullanıcı adı', hint: '@kullaniciadi'),
        _Field(
          label: 'E-posta',
          hint: 'ornek@eposta.com',
          icon: LucideIcons.mail,
        ),
        _Field(
          label: 'Şifre',
          hint: 'En az 8 karakter',
          icon: LucideIcons.lock,
        ),
      ],
    );
  }
}

class _InterestPage extends StatefulWidget {
  const _InterestPage();
  @override
  State<_InterestPage> createState() => _InterestPageState();
}

class _InterestPageState extends State<_InterestPage> {
  final selected = <String>{'Müzik', 'Sohbet', 'Oyun'};
  final interests = const [
    'Müzik',
    'Oyun',
    'Sohbet',
    'Sinema',
    'Gündem',
    'Yaşam',
    'Arkadaşlık',
    'Popüler',
  ];
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      children: [
        const _Kicker('02 / 02 · İLGİ ALANLARI'),
        const SizedBox(height: 8),
        Text(
          'Seni ne çeker?',
          style: context.text.displaySmall?.copyWith(
            fontSize: 34,
            height: 1.12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'En az üç konu seç. Sana uygun odaları ve yayınları önerelim.',
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final interest in interests)
              _InterestChip(
                label: interest,
                selected: selected.contains(interest),
                onTap: () => setState(
                  () => selected.contains(interest)
                      ? selected.remove(interest)
                      : selected.add(interest),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _Tag('${selected.length} KONU SEÇİLDİ'),
      ],
    );
  }
}

class _Kicker extends StatelessWidget {
  const _Kicker(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: context.text.labelSmall?.copyWith(
      color: context.colors.accent,
      letterSpacing: 1.1,
      fontSize: 10,
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {this.color});
  final String label;
  final Color? color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: context.colors.accentSoft,
      borderRadius: BorderRadius.circular(100),
    ),
    child: Text(
      label,
      style: context.text.labelSmall?.copyWith(
        color: color ?? context.colors.accent,
        fontSize: 10,
        letterSpacing: .2,
      ),
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.hint, this.icon});
  final String label;
  final String hint;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.labelMedium),
        const SizedBox(height: 6),
        TextField(
          obscureText: label == 'Şifre',
          decoration: InputDecoration(
            prefixIcon: icon == null ? null : Icon(icon, size: 18),
            hintText: hint,
          ),
        ),
      ],
    ),
  );
}

class _InterestChip extends StatelessWidget {
  const _InterestChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      width: (MediaQuery.sizeOf(context).width - 50) / 2,
      height: 80,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: selected ? context.colors.accentSoft : context.colors.card,
        border: Border.all(
          color: selected ? context.colors.accent : context.colors.border,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.audioLines,
            size: 22,
            color: selected
                ? context.colors.accent
                : context.colors.textSecondary,
          ),
          const Spacer(),
          Text(label, style: context.text.titleSmall),
        ],
      ),
    ),
  );
}
