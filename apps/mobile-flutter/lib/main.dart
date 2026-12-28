import 'dart:async';
import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'demo/demo_overlay.dart';
import 'demo/demo_mode.dart';
import 'screens/splash_screen.dart';
import 'screens/family_setup_screen.dart';
import 'screens/login_screen.dart';
import 'services/analytics_service.dart';
import 'services/api_client.dart';
import 'services/app_check_service.dart';
import 'services/auth_service.dart';
import 'services/in_app_messaging_service.dart';
import 'services/notification_service.dart';
import 'services/performance_service.dart';
import 'services/remote_config_service.dart';
import 'services/theme_service.dart';
import 'services/deep_link_service.dart';
import 'theme/app_theme.dart';
import 'widgets/app_notice.dart';

/// Inicializa de forma no bloqueante y tolerante a fallos los servicios gratuitos de Firebase.
Future<void> initFirebaseFreeServices({
  RemoteConfigService? remoteConfig,
  PerformanceService? performance,
  InAppMessagingService? inAppMessaging,
}) async {
  final rc = remoteConfig ?? remoteConfigService;
  final perf = performance ?? performanceService;
  final iam = inAppMessaging ?? inAppMessagingService;
  await Future.wait([
    perf.init(),
    iam.init(),
    rc.init(),
  ]);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Asegurar que GoogleFonts cargue prioritariamente desde los assets locales empaquetados
  GoogleFonts.config.allowRuntimeFetching = true;

  // Inicializar Firebase Core y Crashlytics con manejo de errores no bloqueante
  try {
    await Firebase.initializeApp();
    // App Check en modo monitoreo (sin enforcement). Si falla o expira, sigue.
    await activateAppCheck();
    // Captura de excepciones en Crashlytics filtrando advertencias no fatales de UI/fuentes
    FlutterError.onError = (FlutterErrorDetails details) {
      final errorString = details.exception.toString();
      // Filtrar excepciones cosméticas/transitorias para que no cuenten como crashes fatales
      if (errorString.contains('Failed to load font') ||
          errorString.contains('fonts.gstatic.com') ||
          errorString.contains('Text shadow') ||
          errorString.contains('multiple heroes that share the same tag') ||
          errorString.contains('Could not find a generator for route') ||
          errorString.contains('_onUnknownRoute')) {
        FirebaseCrashlytics.instance.recordError(
          details.exception,
          details.stack,
          fatal: false,
          reason: 'Non-fatal visual or layout transition handled gracefully',
        );
        return;
      }
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      final errorString = error.toString();
      if (errorString.contains('Failed to load font') ||
          errorString.contains('fonts.gstatic.com') ||
          errorString.contains('Text shadow') ||
          errorString.contains('multiple heroes that share the same tag') ||
          errorString.contains('Could not find a generator for route') ||
          errorString.contains('_onUnknownRoute')) {
        FirebaseCrashlytics.instance.recordError(
          error,
          stack,
          fatal: false,
          reason: 'Platform non-fatal visual transition handled gracefully',
        );
        return true;
      }
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };

    unawaited(initFirebaseFreeServices());
  } catch (e) {
    debugPrint(
      '[Firebase] Inicialización omitida o en entorno sin servicios: $e',
    );
  }

  await themeService.init();
  await notificationService.init();
  await notificationService.scheduleWeeklyReminder();
  await deepLinkService.checkInitialLink();

  // Escuchar invitaciones familiares recibidas en caliente
  deepLinkService.pendingInviteCode.addListener(() {
    final code = deepLinkService.pendingInviteCode.value;
    // En modo demo no se abre configuración de familia ni se sale del demo.
    if (code != null &&
        !DemoMode.instance.active &&
        rootNavigatorKey.currentState != null) {
      rootNavigatorKey.currentState!.push(
        MaterialPageRoute(
          builder: (_) => FamilySetupScreen(isDismissible: true, initialCode: code),
        ),
      );
    }
  });

  // Sesion expirada (401 del backend): forzar logout y volver a login.
  ApiClient.sessionExpiredSignal.addListener(() async {
    if (DemoMode.instance.active) return;
    await authService.signOut();
    final navState = rootNavigatorKey.currentState;
    if (navState == null || !navState.mounted) return;
    navState.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    if (!navState.mounted) return;
    showAppToastVia(
      ScaffoldMessenger.of(navState.context),
      'Tu sesión expiró. Inicia sesión de nuevo.',
    );
  });

  // Evitar que Flutter dibuje la franja o pantalla roja de error ante micro-glitches de layout en transiciones
  ErrorWidget.builder = (FlutterErrorDetails details) {
    debugPrint('[ErrorWidget] Excepción transitoria de render: ${details.exception}');
    return const SizedBox.shrink();
  };

  runApp(const MyApp());
}

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeService,
      builder: (context, _) {
        final observer = analyticsService.observer;
        return MaterialApp(
          navigatorKey: rootNavigatorKey,
          navigatorObservers: [
            ?observer,
          ],
          title: 'CoParenting MX',
          debugShowCheckedModeBanner: false,
          locale: const Locale('es', 'MX'),
          supportedLocales: const [Locale('es', 'MX'), Locale('es')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          scrollBehavior: const AppScrollBehavior(),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeService.themeMode,
          themeAnimationDuration:
              WidgetsBinding.instance.platformDispatcher.accessibilityFeatures
                      .disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
          builder: (context, child) =>
              DemoShell(navigatorKey: rootNavigatorKey, child: child),
          home: const SplashScreen(),
          onGenerateRoute: (settings) {
            // Manejador seguro para cualquier ruta solicitada por intents o plugins
            return MaterialPageRoute(
              builder: (_) => const SplashScreen(),
              settings: settings,
            );
          },
          onUnknownRoute: (settings) {
            // Evita que Flutter lance FlutterError en _WidgetsAppState._onUnknownRoute
            debugPrint('[Navigator] Ruta desconocida o deep link entrante manejado de forma segura: ${settings.name}');
            return MaterialPageRoute(
              builder: (_) => const SplashScreen(),
              settings: settings,
            );
          },
        );
      },
    );
  }
}

/// Desplazamiento con inercia y rebote suave en todas las pantallas.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}
