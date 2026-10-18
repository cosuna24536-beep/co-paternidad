import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import 'main_screen.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _splashAudio = MethodChannel('coparentingmx/splash_audio');

  late final AnimationController _controller;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _nameOpacity;
  late final Animation<Offset> _nameOffset;
  late final Animation<double> _taglineOpacity;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.22, curve: Curves.easeOut),
    );
    _logoScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.78,
          end: 1.04,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 34,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.04,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 14,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 17),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.055,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 5,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.055,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 6,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.025,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 4,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.025,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 6,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 14),
    ]).animate(_controller);
    _nameOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.37, 0.58, curve: Curves.easeOut),
    );
    _nameOffset = Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.37, 0.63, curve: Curves.easeOutCubic),
          ),
        );
    _taglineOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.52, 0.72, curve: Curves.easeOut),
    );
    _progress = Tween<double>(begin: 0.08, end: 0.82).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.58, 1.0, curve: Curves.easeInOut),
      ),
    );

    _controller.forward();
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 1400), _playHeartbeat),
    );
    _checkAuthAndNavigate();
  }

  Future<void> _playHeartbeat() async {
    if (!mounted) return;
    try {
      await _splashAudio.invokeMethod<void>('playHeartbeat');
    } on MissingPluginException {
      // Other Flutter platforms can show the animated intro without sound.
    } on PlatformException catch (error) {
      debugPrint('Splash heartbeat unavailable: ${error.code}');
    }
  }

  Future<void> _checkAuthAndNavigate() async {
    User? user;
    try {
      user = await authService.hydrateCurrentUser();
    } catch (error) {
      debugPrint('Error al hidratar usuario: $error');
      user = null;
    }

    await Future<void>.delayed(const Duration(milliseconds: 2200));
    if (!mounted) return;

    final Widget destination = user == null
        ? const OnboardingScreen()
        : const MainScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEAF4FF), Color(0xFFF0EEFF), Color(0xFFFFEFF5)],
            stops: [0.0, 0.56, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FadeTransition(
                    opacity: _logoOpacity,
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: SizedBox(
                        width: 224,
                        height: 224,
                        child: ClipRect(
                          child: Transform.scale(
                            scale: 1.8,
                            child: Image.asset(
                              'assets/images/brand_mark.png',
                              fit: BoxFit.contain,
                              semanticLabel: 'Símbolo de CoParenting MX',
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FadeTransition(
                    opacity: _nameOpacity,
                    child: SlideTransition(
                      position: _nameOffset,
                      child: const Text(
                        'CoParenting',
                        style: TextStyle(
                          color: Color(0xFF1768B7),
                          fontSize: 29,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.7,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  FadeTransition(
                    opacity: _taglineOpacity,
                    child: const Text(
                      'Claridad sin Conflicto',
                      style: TextStyle(
                        color: Color(0xFF667085),
                        fontSize: 14,
                        letterSpacing: 0.15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 42),
                  SizedBox(
                    width: 152,
                    height: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: ColoredBox(color: Color(0xFFDBE5F4)),
                          ),
                          FractionallySizedBox(
                            widthFactor: _progress.value,
                            child: const ColoredBox(color: Color(0xFF3776C8)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
