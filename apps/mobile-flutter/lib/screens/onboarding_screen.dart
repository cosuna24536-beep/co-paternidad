import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_features.dart';
import '../widgets/coparenting_logo.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  List<Map<String, dynamic>> _onboardingData(bool isDark) => [
    {
      'title': 'Bienvenido a\nCoParenting MX',
      'description': 'Crianza compartida con claridad y sin conflictos.',
      'icon': PhosphorIconsRegular.usersThree,
      'color': (isDark ? AppTheme.primaryDark : AppTheme.primaryLight)
          .withValues(alpha: isDark ? 0.22 : 0.12),
      'iconColor': isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
    },
    {
      'title': 'Organización\nTotal',
      'description':
          'Sincroniza eventos, clases y citas médicas de tus hijos en un solo lugar. Ambos estarán siempre informados.',
      'icon': PhosphorIconsRegular.calendarDots,
      'image': 'assets/images/onboarding_calendar.png',
      'color': isDark ? const Color(0xFF1B3A1F) : const Color(0xFFE8F5E9),
      'iconColor': isDark ? const Color(0xFF66BB6A) : const Color(0xFF2E7D32),
    },
    {
      'title': 'Gastos\nTransparentes',
      'description':
          'Registra gastos y consulta el balance de forma discreta. Sin sorpresas, solo cuentas claras por el bienestar de tus hijos.',
      'icon': PhosphorIconsRegular.wallet,
      'image': 'assets/images/onboarding_expenses.png',
      'color': isDark ? const Color(0xFF3A2C14) : const Color(0xFFFFF3E0),
      'iconColor': isDark ? const Color(0xFFFFB74D) : const Color(0xFFE65100),
    },
    if (aiFeatureEnabled)
      {
        'title': 'Mediación\nInteligente',
        'description':
            'Nuestro asistente IA te ayuda a negociar cambios de horario con empatía, automatizando los ajustes en el calendario.',
        'icon': PhosphorIconsRegular.robot,
        'image': 'assets/images/onboarding_ai.png',
        'color': isDark ? const Color(0xFF32263A) : const Color(0xFFF3E5F5),
        'iconColor': isDark ? const Color(0xFFBA68C8) : const Color(0xFF6A1B9A),
      },
    {
      'title': 'Comienza gratis\npara tu familia',
      'description':
          'Prueba todas las funciones de pago sin compromisos. Sin necesidad de tarjeta de crédito para iniciar.',
      'icon': PhosphorIconsRegular.gift,
      'color': isDark ? const Color(0xFF1B3A1F) : const Color(0xFFE8F5E9),
      'iconColor': isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight,
    },
  ];

  void _nextPage() {
    HapticFeedback.lightImpact();
    if (_currentPage < _onboardingData(false).length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _navigateToLogin();
    }
  }

  void _navigateToLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayStyle(isDark),
      child: PopScope(
        canPop: _currentPage == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _currentPage > 0) {
            _pageController.previousPage(
              duration: const Duration(milliseconds: 260),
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
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _navigateToLogin,
                child: Text(
                  'Saltar',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            // PageView
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemCount: _onboardingData(isDark).length,
                itemBuilder: (context, index) {
                  final data = _onboardingData(isDark)[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Logotipo superior (solo en las pantallas 2, 3 y 4)
                        if (index != 0) ...[
                          const CoParentingLogo(size: 50),
                          const SizedBox(height: 32),
                        ],

                        // Imagen / Ilustración 3D realista
                        Container(
                          height: 270,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppTheme.surfaceDark
                                : Colors.white,
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                              color: isDark
                                  ? AppTheme.outlineDark.withValues(alpha: 0.6)
                                  : AppTheme.outlineLight,
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isDark
                                    ? Colors.black.withValues(alpha: 0.45)
                                    : (data['color'] as Color).withValues(alpha: 0.35),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Center(
                            child: index == 0
                                ? GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      Navigator.of(context).push(
                                        PageRouteBuilder<void>(
                                          pageBuilder: (context, animation, secondaryAnimation) =>
                                              const SplashScreen(),
                                          transitionsBuilder:
                                              (context, animation, secondaryAnimation, child) =>
                                                  FadeTransition(
                                            opacity: animation,
                                            child: child,
                                          ),
                                          transitionDuration:
                                              const Duration(milliseconds: 500),
                                        ),
                                      );
                                    },
                                    child: const Tooltip(
                                      message: 'Toca para ver animación',
                                      child: CoParentingLogo(size: 170, showGlow: true),
                                    ),
                                  )
                                : (data['image'] != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(24),
                                        child: Image.asset(
                                          data['image'] as String,
                                          height: 260,
                                          width: 260,
                                          fit: BoxFit.contain,
                                          filterQuality: FilterQuality.high,
                                        ),
                                      )
                                    : Icon(
                                        data['icon'] as IconData,
                                        size: 110,
                                        color: data['iconColor'] as Color,
                                      )),
                          ),
                        ),
                        const SizedBox(height: 48),

                        // Título
                        Text(
                          data['title'] as String,
                          textAlign: TextAlign.center,
                          style: AppTypography.display(
                            fontSize: AppTypography.headline28,
                            height: 1.2,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Descripción
                        Text(
                          data['description'] as String,
                          textAlign: TextAlign.center,
                          style: AppTypography.sans(
                            fontSize: AppTypography.body16,
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Indicadores y Botón
            Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  // Dot Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _onboardingData(isDark).length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: _currentPage == index ? 24 : 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? theme.colorScheme.primary
                              : theme.colorScheme.primary.withValues(
                                  alpha: 0.2,
                                ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Botón Siguiente / Comenzar
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _nextPage,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _currentPage == _onboardingData(isDark).length - 1
                                ? 'Comienza gratis'
                                : 'Siguiente',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(PhosphorIconsRegular.arrowRight, size: 20),
                        ],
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
