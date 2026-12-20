import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app_features.dart';
import '../demo/demo_entry.dart';
import '../services/onboarding_service.dart';
import '../theme/app_palettes.dart';
import '../theme/app_theme.dart';
import '../widgets/app_illustration.dart';
import '../widgets/app_motion.dart';
import '../widgets/coparenting_logo.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  /// Cuando es true (por ejemplo al reabrir la guía desde Login o Mi Perfil),
  /// al saltar o finalizar vuelve a la pantalla anterior en vez de reemplazar
  /// por [LoginScreen].
  final bool returnOnFinish;

  const OnboardingScreen({super.key, this.returnOnFinish = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _pageCount = 3;
  final PageController _pageController = PageController();
  int _currentPage = 0;

  void _nextPage() {
    HapticFeedback.lightImpact();
    if (_currentPage < _pageCount - 1) {
      final duration = AppMotion.reduced(context)
          ? Duration.zero
          : const Duration(milliseconds: 260);
      _pageController.nextPage(
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  Future<void> _finishOnboarding() async {
    await onboardingService.markTourSeen();
    if (!mounted) return;
    if (widget.returnOnFinish) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<_OnboardingSlide> _slides(PaletteColors palette, bool isDark) {
    final secondDescription = aiFeatureEnabled
        ? 'Coordina custodia, eventos de tus hijos y gastos compartidos 50/50 en un solo lugar.\nCon apoyo de mediación inteligente para acordar cambios sin conflicto.'
        : 'Coordina custodia, eventos de tus hijos y gastos compartidos 50/50 en un solo lugar, con cuentas claras para ambos.';

    return [
      _OnboardingSlide(
        title: 'Bienvenido a\nCoParenting MX',
        description: 'Crianza compartida con claridad y sin conflictos.',
        glowColor: palette.primarySoft,
        visual: const CoParentingLogo(size: 170, showGlow: true),
      ),
      _OnboardingSlide(
        title: 'Calendario y gastos\nclaros',
        description: secondDescription,
        glowColor: palette.coralSoft,
        visual: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Flexible(
                child: AppIllustration(
                  AppIllustrations.customTwoHomes,
                  height: 172,
                ),
              ),
              AppSpacing.v12,
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                alignment: WrapAlignment.center,
                children: [
                  _SlideFeaturePill(
                    icon: PhosphorIconsRegular.calendarDots,
                    label: 'Custodia y agenda',
                    bg: palette.primarySoft,
                    fg: palette.primary,
                  ),
                  _SlideFeaturePill(
                    icon: PhosphorIconsRegular.wallet,
                    label: 'Gastos 50/50',
                    bg: palette.coralSoft,
                    fg: palette.coral,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      _OnboardingSlide(
        title: 'Comienza gratis\npara tu familia',
        description:
            'Prueba todas las funciones de pago sin compromisos. Sin necesidad de tarjeta de crédito para iniciar.',
        glowColor: palette.amberSoft,
        visual: Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            color: palette.primarySoft,
            shape: BoxShape.circle,
          ),
          child: Icon(
            PhosphorIconsRegular.gift,
            size: 84,
            color: isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight,
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = AppTheme.of(context);
    final slides = _slides(palette, isDark);
    final reduced = AppMotion.reduced(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayStyle(isDark),
      child: PopScope(
        canPop: _currentPage == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _currentPage > 0) {
            _pageController.previousPage(
              duration: reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
            );
          }
        },
        child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: SafeArea(
            child: Column(
              children: [
                // Botón Saltar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16,
                    vertical: AppSpacing.s4,
                  ),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: _finishOnboarding,
                      child: Text(
                        'Saltar',
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          color: palette.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),

                // PageView (exactamente 3 láminas)
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemCount: slides.length,
                    itemBuilder: (context, index) {
                      final slide = slides[index];
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s32,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    height: 256,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: palette.surface,
                                      borderRadius: AppRadius.br32,
                                      border: Border.all(
                                        color: palette.outline.withValues(
                                          alpha: isDark ? 0.6 : 1.0,
                                        ),
                                        width: 1.2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: isDark
                                              ? Colors.black.withValues(
                                                  alpha: 0.45,
                                                )
                                              : slide.glowColor.withValues(
                                                  alpha: 0.65,
                                                ),
                                          blurRadius: 28,
                                          offset: const Offset(0, 12),
                                        ),
                                      ],
                                    ),
                                    child: Center(child: slide.visual),
                                  ),
                                  AppSpacing.v32,
                                  Text(
                                    slide.title,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.display(
                                      fontSize: AppTypography.headline28,
                                      height: 1.2,
                                      color: palette.onSurface,
                                    ),
                                  ),
                                  AppSpacing.v16,
                                  Text(
                                    slide.description,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.sans(
                                      fontSize: AppTypography.body16,
                                      color: palette.onSurfaceVariant,
                                      height: 1.5,
                                    ),
                                  ),
                                  AppSpacing.v16,
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                // Indicadores y Botón
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s32,
                    AppSpacing.s16,
                    AppSpacing.s32,
                    AppSpacing.s32,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          slides.length,
                          (index) => AnimatedContainer(
                            duration: reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 300),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 8,
                            width: _currentPage == index ? 24 : 8,
                            decoration: BoxDecoration(
                              color: _currentPage == index
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.primary.withValues(
                                      alpha: 0.2,
                                    ),
                              borderRadius: AppRadius.br12,
                            ),
                          ),
                        ),
                      ),
                      AppSpacing.v24,
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _nextPage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.br16,
                            ),
                            elevation: 0,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _currentPage == slides.length - 1
                                    ? 'Comienza gratis'
                                    : 'Siguiente',
                                style: AppTypography.sans(
                                  fontSize: AppTypography.body16,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onPrimary,
                                ),
                              ),
                              AppSpacing.h8,
                              const Icon(
                                PhosphorIconsRegular.arrowRight,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_currentPage == slides.length - 1)
                        Center(
                          child: TextButton(
                            key: const Key('onboarding-demo-entry'),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: () => startDemo(context),
                            child: Text(
                              'Probar sin cuenta',
                              style: AppTypography.sans(
                                fontSize: AppTypography.label14,
                                color: palette.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  final String title;
  final String description;
  final Color glowColor;
  final Widget visual;

  const _OnboardingSlide({
    required this.title,
    required this.description,
    required this.glowColor,
    required this.visual,
  });
}

class _SlideFeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  const _SlideFeaturePill({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.br12,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.sans(
              fontSize: AppTypography.caption12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
