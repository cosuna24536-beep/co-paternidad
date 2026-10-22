import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Asegurar que GoogleFonts cargue prioritariamente desde los assets locales empaquetados
  GoogleFonts.config.allowRuntimeFetching = true;

  // Inicializar Firebase Core y Crashlytics con manejo de errores no bloqueante
  try {
    await Firebase.initializeApp();
    // Captura de excepciones en Crashlytics filtrando advertencias no fatales de red tipográfica
    FlutterError.onError = (FlutterErrorDetails details) {
      final errorString = details.exception.toString();
      // Si la descarga de una fuente externa falla temporalmente por red, Flutter degrada
      // suavemente a la tipografía del sistema sin afectar la estabilidad ni considerarse fatal.
      if (errorString.contains('Failed to load font') ||
          errorString.contains('fonts.gstatic.com')) {
        FirebaseCrashlytics.instance.recordError(
          details.exception,
          details.stack,
          fatal: false,
          reason: 'Font download fallback handled gracefully',
        );
        return;
      }
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      final errorString = error.toString();
      if (errorString.contains('Failed to load font') ||
          errorString.contains('fonts.gstatic.com')) {
        FirebaseCrashlytics.instance.recordError(
          error,
          stack,
          fatal: false,
          reason: 'Platform font fallback handled gracefully',
        );
        return true;
      }
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (e) {
    debugPrint(
      '[Firebase] Inicialización omitida o en entorno sin servicios: $e',
    );
  }

  await themeService.init();
  await notificationService.init();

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
        return MaterialApp(
          navigatorKey: rootNavigatorKey,
          title: 'CoParenting MX',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeService.themeMode,
          home: const SplashScreen(),
        );
      },
    );
  }
}
