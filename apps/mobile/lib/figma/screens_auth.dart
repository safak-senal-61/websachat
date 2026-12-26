part of 'pages.dart';

/// Editorial redesign of the onboarding and account group (s01–s04).
///
/// The screens keep the existing controllers, validators and API calls of
/// [_DesignPageState]; only the layout changes: one thought per screen, a
/// display headline, thin-line rows instead of stacked cards and a fixed
/// primary action.
extension _AuthEditorial on _DesignPageState {
  bool get _isAuthEditorial =>
      const {'s01', 's02', 's03', 's04'}.contains(_asset);

  Widget _authEditorial(BuildContext context) {
    final notice = _error ?? _notice;
    switch (_asset) {
      case 's01':
        return _WelcomeView(
          onStart: () => context.go('/register'),
          onSignIn: () => context.go('/login'),
        );
      case 's02':
        return _SignInView(
          email: _email,
          password: _password,
          busy: _busy,
          notice: notice,
          onBack: () => context.go('/onboarding'),
          onSubmit: _signIn,
          onForgot: () => _push('/forgot-password'),
          onRegister: () => context.go('/register'),
        );
      case 's03':
        return _SignUpView(
          step: _registerStep,
          name: _name,
          username: _username,
          email: _email,
          password: _password,
          busy: _busy,
          notice: notice,
          onBack: () {
            if (_registerStep == 1) {
              _set(() {
                _registerStep = 0;
                _error = null;
              });
            } else {
              context.go('/login');
            }
          },
          onSubmit: _signUp,
          onSignIn: () => context.go('/login'),
        );
      default:
        return _InterestsView(
          picked: _picked,
          busy: _busy,
          notice: notice,
          onBack: () => context.go('/register'),
          onToggle: (label) => _set(() {
            if (!_picked.remove(label)) {
              _picked.add(label);
              MotionFeedback.select();
            } else {
              MotionFeedback.select();
            }
          }),
          onSubmit: _saveInterests,
        );
    }
  }

  Future<void> _saveInterests() async {
    if (_picked.length < 3) {
      MotionFeedback.error();
      _showNotice('En az üç konu seç.');
      return;
    }
    final done = await _act('profile_update', {'interests': _picked.toList()});
    if (done != null && mounted) context.go('/discover');
  }
}

/// Shared frame: a top bar, an optional inline notice, the scrolling body and
/// a fixed footer for the primary action.
class _AuthPage extends StatelessWidget {
  const _AuthPage({
    required this.top,
    required this.body,
    required this.footer,
    this.notice,
  });

  final Widget top;
  final List<Widget> body;
  final Widget footer;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    final message = notice;
    return Scaffold(
      body: Stack(
        children: [
          // Marka deseni: cok hafif, okunabilirligi bozmayan bir zemin.
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.55,
                child: Image.asset(
                  'assets/ui/backgrounds/websachat_pattern.webp',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  cacheWidth: 768,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        gutter - AppSpacing.xs,
                        AppSpacing.xxs,
                        gutter - AppSpacing.xs,
                        0,
                      ),
                      child: SizedBox(
                        height: AppSizes.minTapTarget,
                        child: top,
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: MotionSpec.of(context, MotionSpec.short),
                      switchInCurve: MotionSpec.emphasized,
                      switchOutCurve: MotionSpec.exit,
                      child: message == null
                          ? const SizedBox.shrink(
                              key: ValueKey('auth-no-notice'),
                            )
                          : InlineNotice(
                              key: ValueKey(message),
                              message: message,
                            ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          gutter,
                          AppSpacing.md,
                          gutter,
                          AppSpacing.xl,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: body,
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        gutter,
                        AppSpacing.xs,
                        gutter,
                        AppSpacing.md,
                      ),
                      child: footer,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthEyebrow extends StatelessWidget {
  const _AuthEyebrow(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: context.text.labelSmall?.copyWith(
      color: context.colors.accent,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
    ),
  );
}

class _AuthHeadline extends StatelessWidget {
  const _AuthHeadline(this.title);

  final String title;

  @override
  Widget build(BuildContext context) =>
      Text(title, style: context.text.displayMedium?.copyWith(height: 1.08));
}

class _AuthLead extends StatelessWidget {
  const _AuthLead(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.text.bodyLarge?.copyWith(
      color: context.colors.textSecondary,
    ),
  );
}

/// Back arrow used by the account screens. 48 dp target.
class _AuthBack extends StatelessWidget {
  const _AuthBack({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: IconButton(
      onPressed: onPressed,
      tooltip: 'Geri',
      icon: const Icon(LucideIcons.arrowLeft, size: AppSizes.iconLarge),
    ),
  );
}

// ---- s01 · welcome ---------------------------------------------------------

class _WelcomeView extends StatelessWidget {
  const _WelcomeView({required this.onStart, required this.onSignIn});

  final VoidCallback onStart;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _AuthPage(
      top: Row(
        children: [
          const Wordmark(fontSize: 22),
          const Spacer(),
          TextButton(onPressed: onSignIn, child: const Text('Giriş yap')),
        ],
      ),
      body: [
        const RevealOnMount(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AuthEyebrow('YENİ NESİL SOSYAL ALAN'),
              SizedBox(height: AppSpacing.xs),
              _AuthHeadline('Sohbet burada başlar.'),
              SizedBox(height: AppSpacing.sm),
              _AuthLead(
                'Bir odaya gir, sesini aç ve aynı frekanstaki insanlarla tanış.',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        // Karsilama gorseli: marka renklerinde, arka plani seffaf
        // illüstrasyon. Onceki mor neon kapak goruntusu marka kimligiyle
        // celisiyordu.
        RevealOnMount(
          delay: MotionSpec.standard,
          child: Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadii.media),
              border: Border.all(color: colors.divider),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              'assets/ui/illustrations/websachat_mascot.png',
              fit: BoxFit.contain,
              cacheWidth: 900,
              semanticLabel: 'Websachat maskotu',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const RevealOnMount(
          delay: MotionSpec.emphasis,
          offset: Offset(0, 0.06),
          child: _FeatureList(),
        ),
        const SizedBox(height: AppSpacing.xl),
        Divider(color: colors.divider),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Zaten bir hesabın var mı?',
          style: context.text.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
      ],
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PremiumButton(
            label: 'Başlayalım',
            icon: LucideIcons.arrowRight,
            onPressed: onStart,
            shape: PremiumButtonShape.ticket,
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(onPressed: onSignIn, child: const Text('Giriş yap  →')),
        ],
      ),
    );
  }
}

class _FeatureList extends StatelessWidget {
  const _FeatureList();

  static const _rows = [
    ('01', 'Ses odaları', 'Aynı frekanstaki insanlarla konuş.'),
    ('02', 'Canlı yayın', 'Yayına bağlan, sohbete katıl.'),
    ('03', 'Kısa video', 'Günlük anlarını paylaş.'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        for (var i = 0; i < _rows.length; i++) ...[
          if (i > 0) Divider(color: colors.divider, height: AppSpacing.xl),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 32,
                child: Text(
                  _rows[i].$1,
                  style: context.text.labelMedium?.copyWith(
                    color: colors.accent,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_rows[i].$2, style: context.text.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      _rows[i].$3,
                      style: context.text.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ---- s02 · sign in ---------------------------------------------------------

class _SignInView extends StatelessWidget {
  const _SignInView({
    required this.email,
    required this.password,
    required this.busy,
    required this.notice,
    required this.onBack,
    required this.onSubmit,
    required this.onForgot,
    required this.onRegister,
  });

  final TextEditingController email;
  final TextEditingController password;
  final bool busy;
  final String? notice;
  final VoidCallback onBack;
  final VoidCallback onSubmit;
  final VoidCallback onForgot;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return _AuthPage(
      top: _AuthBack(onPressed: onBack),
      notice: notice,
      body: [
        const _AuthEyebrow('GİRİŞ YAP'),
        const SizedBox(height: AppSpacing.xs),
        const _AuthHeadline('Tekrar merhaba.'),
        const SizedBox(height: AppSpacing.sm),
        const _AuthLead('Devam etmek için hesabına giriş yap.'),
        const SizedBox(height: AppSpacing.xxl),
        CustomTextField(
          controller: email,
          label: 'E-posta',
          hint: 'ornek@eposta.com',
          icon: LucideIcons.mail,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.md),
        CustomTextField(
          controller: password,
          label: 'Parola',
          hint: '••••••••',
          icon: LucideIcons.lock,
          obscure: true,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: busy ? null : onForgot,
            child: const Text('Şifremi unuttum'),
          ),
        ),
      ],
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PremiumButton(label: 'Giriş yap', loading: busy, onPressed: onSubmit),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: busy ? null : onRegister,
            child: const Text('Hesabın yok mu?  Hesap oluştur →'),
          ),
        ],
      ),
    );
  }
}

// ---- s03 · sign up ---------------------------------------------------------

class _SignUpView extends StatelessWidget {
  const _SignUpView({
    required this.step,
    required this.name,
    required this.username,
    required this.email,
    required this.password,
    required this.busy,
    required this.notice,
    required this.onBack,
    required this.onSubmit,
    required this.onSignIn,
  });

  final int step;
  final TextEditingController name;
  final TextEditingController username;
  final TextEditingController email;
  final TextEditingController password;
  final bool busy;
  final String? notice;
  final VoidCallback onBack;
  final VoidCallback onSubmit;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final first = step == 0;
    final colors = context.colors;
    return _AuthPage(
      top: _AuthBack(onPressed: onBack),
      notice: notice,
      body: [
        Row(
          children: [
            Expanded(child: _StepBar(active: true, color: colors.accent)),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _StepBar(active: !first, color: colors.accent),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _AuthEyebrow(
          first ? '01 / 02 · KULLANICI ADI' : '02 / 02 · HESAP BİLGİLERİ',
        ),
        const SizedBox(height: AppSpacing.xs),
        _AuthHeadline(first ? 'Kullanıcı adını seç.' : 'Hesabını tamamla.'),
        const SizedBox(height: AppSpacing.sm),
        _AuthLead(
          first
              ? 'Bu adla bulunacaksın. Sonraki adımda hesabını tamamla.'
              : 'Adın, e-postan ve parolanla hesabını oluştur.',
        ),
        const SizedBox(height: AppSpacing.xxl),
        if (first)
          CustomTextField(
            controller: username,
            label: 'Kullanıcı adı',
            hint: '@kullaniciadi',
            icon: LucideIcons.atSign,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmit(),
          )
        else ...[
          CustomTextField(
            controller: name,
            label: 'Görünen ad',
            hint: 'Adın ve soyadın',
            icon: LucideIcons.user,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.md),
          CustomTextField(
            controller: email,
            label: 'E-posta',
            hint: 'ornek@eposta.com',
            icon: LucideIcons.mail,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.md),
          CustomTextField(
            controller: password,
            label: 'Parola',
            hint: 'En az 8 karakter',
            icon: LucideIcons.lock,
            obscure: true,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmit(),
          ),
        ],
      ],
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PremiumButton(
            label: first ? 'Devam et' : 'Hesap oluştur',
            loading: busy,
            onPressed: onSubmit,
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: busy ? null : onSignIn,
            child: const Text('Zaten hesabın var mı?  Giriş yap →'),
          ),
        ],
      ),
    );
  }
}

class _StepBar extends StatelessWidget {
  const _StepBar({required this.active, required this.color});

  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MotionSpec.of(context, MotionSpec.standard),
    curve: MotionSpec.emphasized,
    height: 2,
    decoration: BoxDecoration(
      color: active ? color : context.colors.divider,
      borderRadius: BorderRadius.circular(1),
    ),
  );
}

// ---- s04 · interests -------------------------------------------------------

class _InterestsView extends StatelessWidget {
  const _InterestsView({
    required this.picked,
    required this.busy,
    required this.notice,
    required this.onBack,
    required this.onToggle,
    required this.onSubmit,
  });

  static const _topics = [
    'Müzik',
    'Oyun',
    'Sohbet',
    'Sinema',
    'Gündem',
    'Yaşam',
    'Arkadaşlık',
    'Popüler',
  ];

  final Set<String> picked;
  final bool busy;
  final String? notice;
  final VoidCallback onBack;
  final void Function(String label) onToggle;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _AuthPage(
      top: _AuthBack(onPressed: onBack),
      notice: notice,
      body: [
        const _AuthEyebrow('02 / 02 · İLGİ ALANLARI'),
        const SizedBox(height: AppSpacing.xs),
        const _AuthHeadline('Seni ne çeker?'),
        const SizedBox(height: AppSpacing.sm),
        const _AuthLead(
          'En az üç konu seç. Sana uygun odaları ve yayınları önerelim.',
        ),
        const SizedBox(height: AppSpacing.xl),
        for (var i = 0; i < _topics.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: StaggeredReveal(
              index: i,
              offset: const Offset(0, 0.04),
              child: _InterestRow(
                index: '${i + 1}'.padLeft(2, '0'),
                label: _topics[i],
                selected: picked.contains(_topics[i]),
                onTap: () => onToggle(_topics[i]),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        ShakeOnTrigger(
          trigger: notice,
          child: Text(
            '${picked.length} KONU SEÇİLDİ',
            style: context.text.labelMedium?.copyWith(
              color: picked.length >= 3 ? colors.accent : colors.textSecondary,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
      footer: PremiumButton(
        label: 'Devam et',
        loading: busy,
        onPressed: onSubmit,
      ),
    );
  }
}

class _InterestRow extends StatelessWidget {
  const _InterestRow({
    required this.index,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String index;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: MotionSpec.of(context, MotionSpec.standard),
          curve: MotionSpec.emphasized,
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: selected ? colors.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.control),
            border: Border.all(
              color: selected ? colors.accent : colors.divider,
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  index,
                  style: context.text.labelMedium?.copyWith(
                    color: selected ? colors.accent : colors.textDisabled,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(label, style: context.text.titleMedium)),
              AnimatedScale(
                scale: selected ? 1 : 0.7,
                duration: MotionSpec.of(context, MotionSpec.short),
                curve: MotionSpec.spring,
                child: Icon(
                  LucideIcons.check,
                  size: AppSizes.iconMedium,
                  color: selected ? colors.accent : colors.textDisabled,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
