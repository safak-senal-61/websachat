import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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

  static const _pages = <_OnboardingPageData>[
    _OnboardingPageData(
      kicker: 'RİTİM',
      title: 'Sosyal,\nkendi ritminde.',
      body:
          'Takip ettiğin insanlar, senin seçtiğin anlar. '
          'Gürültü değil, niyet.',
    ),
    _OnboardingPageData(
      kicker: 'İÇERİK',
      title: 'İçerik\nnefes alır.',
      body:
          'Fotoğraf ve yazı bir kart yığınının içinde değil; '
          'ekranın kendi ritminde.',
    ),
    _OnboardingPageData(
      kicker: 'HAFIZA',
      title: 'İyi olan\nkalsın.',
      body:
          'Beğen, yorumla, kaydet. '
          'İyi içeriği kaybetmeden sakla.',
    ),
  ];

  bool get _isLast => _page == _pages.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref
        .read(sharedPreferencesProvider)
        .setBool(onboardingCompleteKey, true);
    if (mounted) {
      context.go('/feed');
    }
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
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: AppSizes.topBarHeight,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Row(
                      children: [
                        const Wordmark(fontSize: 23),
                        const Spacer(),
                        TextButton(
                          onPressed: _finish,
                          style: TextButton.styleFrom(
                            foregroundColor: colors.textSecondary,
                            textStyle: context.text.labelLarge,
                          ),
                          child: const Text('Atla'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                key: const Key('onboarding-pages'),
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (value) => setState(() => _page = value),
                itemBuilder: (context, index) {
                  return _OnboardingPage(data: _pages[index], index: index);
                },
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    children: [
                      Semantics(
                        label: 'Adım ${_page + 1} / ${_pages.length}',
                        child: Row(
                          children: [
                            for (var index = 0; index < _pages.length; index++)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: index == _pages.length - 1
                                        ? 0
                                        : AppSpacing.xs,
                                  ),
                                  child: AnimatedContainer(
                                    duration: AppMotion.standard,
                                    curve: Curves.easeOutCubic,
                                    height: 2,
                                    color: index <= _page
                                        ? colors.accent
                                        : colors.border,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PrimaryButton(
                        label: _isLast ? 'Akışa geç' : 'Devam',
                        icon: _isLast ? null : Icons.arrow_forward,
                        onPressed: _next,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data, required this.index});

  final _OnboardingPageData data;
  final int index;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 560,
                minHeight: constraints.maxHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(width: 40, height: 2, color: colors.accent),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      data.kicker,
                      style: context.text.labelSmall?.copyWith(
                        letterSpacing: 1.6,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(data.title, style: context.text.displayMedium),
                    const SizedBox(height: AppSpacing.lg),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 340),
                      child: Text(
                        data.body,
                        style: context.text.bodyLarge?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.kicker,
    required this.title,
    required this.body,
  });

  final String kicker;
  final String title;
  final String body;
}
