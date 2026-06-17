import 'package:flutter/material.dart';

import 'onboarding_screen.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import 'main_screen.dart';
import 'paywall_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _pulseController;

  late Animation<double> _logoFade;
  late Animation<double> _logoScale;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();

    // ── Entrada escalonada: logo primero, texto después ──
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    // Logo: fade in rápido + zoom-out suave (grande → normal).
    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 1.4, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    // ── Latido sutil del logo (continuo tras la entrada) ──
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulse = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _controller.forward().whenComplete(() {
      if (mounted) _pulseController.repeat(reverse: true);
    });
    _checkAuthAndNavigate();
  }

  Future<void> _checkAuthAndNavigate() async {
    // Hidratar la sesión en paralelo con la animación
    User? user;
    try {
      user = await authService.hydrateCurrentUser();
    } catch (e) {
      // Si ocurre un error al hidratar, lo registramos y continuamos como si no hubiera usuario
      debugPrint('Error al hidratar usuario: $e');
      user = null;
    }

    // Aseguramos que la animación se muestre al menos 5 segundos
    await Future.delayed(const Duration(milliseconds: 2200));

    // Si hay sesión, revisar estado de suscripción (verdad del servidor).
    Widget destination = const MainScreen();
    if (user != null) {
      final sub = await familyService.fetchSubscription();
      if (sub != null && sub.needsPayment) {
        destination = PaywallScreen(subscription: sub);
      }
    }

    if (mounted) {
      if (user != null) {
        // Ya está logueado: app o muro de pago según suscripción.
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                destination,
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      } else {
        // No está logueado, vamos al onboarding
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const OnboardingScreen(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFFEAF4F1,
      ), // menta del diseño (fondo del logo)
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo: entrada con escala/fade y luego latido continuo.
            FadeTransition(
              opacity: _logoFade,
              child: ScaleTransition(
                scale: _logoScale,
                child: ScaleTransition(
                  scale: _pulse,
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 280,
                    height: 280,
                    fit: BoxFit.contain,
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
