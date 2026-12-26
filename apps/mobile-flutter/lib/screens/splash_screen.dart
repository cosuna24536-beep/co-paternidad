import '../theme/app_theme.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../services/onboarding_service.dart';
import '../services/update_service.dart';
import '../widgets/coparenting_logo.dart';
import 'login_screen.dart';
import 'main_screen.dart';
import 'onboarding_screen.dart';

// Tinte decorativo del degradado de splash en modo claro, sin equivalente en
// AppTheme/AppPalettes (no forma parte del sistema de color de producción).
const _splashTintLavender = Color(0xFFF0EEFF);
const _splashTintPink = Color(0xFFFFEFF5);

class SplashScreen extends StatefulWidget {
  final Future<User?> Function()? hydrateUserOverride;
  final Future<bool> Function()? hasSeenTourOverride;
  final Duration? minDisplayDurationOverride;

  const SplashScreen({
    super.key,
    @visibleForTesting this.hydrateUserOverride,
    @visibleForTesting this.hasSeenTourOverride,
    @visibleForTesting this.minDisplayDurationOverride,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _splashAudio = MethodChannel('coparentingmx/splash_audio');

  late final AnimationController _controller;
  late final Animation<double> _nameOpacity;
  late final Animation<Offset> _nameOffset;
  late final Animation<double> _taglineOpacity;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    _nameOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.28, 0.56, curve: Curves.easeOutCubic),
    );
    _nameOffset = Tween<Offset>(begin: const Offset(0, 0.10), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.28, 0.62, curve: Curves.easeOutCubic),
          ),
        );
    _taglineOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.45, 0.72, curve: Curves.easeOutCubic),
    );
    _progress = Tween<double>(begin: 0.12, end: 0.94).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.45, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 650), _playHeartbeat),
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
    final minDisplayFuture = Future<void>.delayed(
      widget.minDisplayDurationOverride ?? const Duration(milliseconds: 1150),
    );

    // Android-only forced update check (no-op on iOS or debug builds)
    if (widget.hydrateUserOverride == null) {
      await updateService.checkAndEnforce();
    }

    User? user;
    try {
      final hydrate =
          widget.hydrateUserOverride ?? authService.hydrateCurrentUser;
      user = await hydrate();
    } catch (error) {
      debugPrint('Error al hidratar usuario: $error');
      user = null;
    }

    final bool seenTour;
    if (user == null) {
      final checkSeen =
          widget.hasSeenTourOverride ?? onboardingService.hasSeenTour;
      seenTour = await checkSeen();
    } else {
      seenTour = true;
    }

    await minDisplayFuture;
    if (!mounted) return;

    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }

    final Widget destination;
    if (user != null) {
      destination = const MainScreen();
    } else {
      destination = seenTour
          ? const LoginScreen()
          : const OnboardingScreen();
    }
    navigator.pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              ),
              child: child,
            ),
        transitionDuration: const Duration(milliseconds: 350),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayStyle(isDark),
      child: Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _controller.reset();
          _controller.forward();
          unawaited(
            Future<void>.delayed(
              const Duration(milliseconds: 650),
              _playHeartbeat,
            ),
          );
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      AppTheme.onSurfaceLight,
                      AppTheme.onSurfaceLight,
                      AppTheme.surfaceDark,
                    ]
                  : [
                      AppTheme.primaryLight.withValues(alpha: 0.12),
                      _splashTintLavender,
                      _splashTintPink,
                    ],
              stops: const [0.0, 0.56, 1.0],
            ),
          ),
        child: SafeArea(
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CoParentingAnimatedLogo(
                    animation: _controller,
                    size: 175,
                  ),
                  const SizedBox(height: 16),
                  FadeTransition(
                    opacity: _nameOpacity,
                    child: SlideTransition(
                      position: _nameOffset,
                      child: Text(
                        'CoParenting MX',
                        style: TextStyle(
                          color: isDark
                              ? AppTheme.primaryDark
                              : AppTheme.primaryLight,
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.7,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeTransition(
                    opacity: _taglineOpacity,
                    child: Text(
                      'Claridad sin Conflicto',
                      style: TextStyle(
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                        fontSize: 14,
                        letterSpacing: 0.15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: 152,
                    height: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ColoredBox(
                              color: isDark
                                  ? AppTheme.surfaceDark
                                  : AppTheme.primaryLight.withValues(alpha: 0.12),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: _progress.value,
                            child: ColoredBox(
                              color: isDark
                                  ? AppTheme.primaryDark
                                  : AppTheme.primaryLight,
                            ),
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
    ),
    ),
  );
}
}
