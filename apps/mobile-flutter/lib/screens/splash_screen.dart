import 'package:flutter/material.dart';
import 'dart:async';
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

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // Configuración de la animación
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    // Iniciar animación
    _controller.forward();
    _checkAuthAndNavigate();
  }

  Future<void> _checkAuthAndNavigate() async {
    // Hidratar la sesión en paralelo con la animación
    final user = await authService.hydrateCurrentUser();
    
    // Aseguramos que la animación se muestre al menos 5 segundos
    await Future.delayed(const Duration(seconds: 5));
    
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
            pageBuilder: (context, animation, secondaryAnimation) => destination,
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      } else {
        // No está logueado, vamos al onboarding
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => const OnboardingScreen(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.primary,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.network(
                        'https://lh3.googleusercontent.com/aida/AP1WRLsJUZKPcW1Mw0imrlbTQDqst9s3OSts592O-AM041YO8xOqOanljuIZKFvWIMQGcBpPKdo_O6h16GHqj0y--aoT6xq62ELyStLo_6Ao6Ojdnsg1MLNaCAlCGtD6TZgF-3pLFqvIBEILhzV6Uorajge62CoK4wPlDij9a9mkpfNJkbZy8LHnWk1tanPPUJmBOzTkHxumkJqckOojgmSDrSZnP1BZ2m6thuYmKnxOOMoTzhofXmWIOqaaPVMcaMLcz11HndzBX93o',
                        width: 150,
                        height: 150,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'CoParenting MX',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Claridad sin conflicto',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withValues(alpha: 0.8),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
