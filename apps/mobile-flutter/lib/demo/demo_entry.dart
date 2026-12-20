import 'package:flutter/material.dart';

import '../screens/main_screen.dart';
import '../widgets/app_motion.dart';
import 'demo_mode.dart';
import 'demo_store.dart';

/// Entra al demo local y abre la app principal con datos de ejemplo.
/// Reemplaza el stack (Login/Onboarding) para que «atras» no regrese a un
/// estado mezclado; la salida es «Salir del demo» en el banner.
Future<void> startDemo(BuildContext context) async {
  // Carga lo que el usuario dejó en el almacén local del demo (nombres y
  // datos propios). Solo lee la clave del demo.
  await DemoStore.instance.load();
  if (!context.mounted) return;
  DemoMode.instance.enter();
  final reduced = AppMotion.reduced(context);
  Navigator.of(context).pushAndRemoveUntil(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => const MainScreen(),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        child: child,
      ),
      transitionDuration: reduced
          ? Duration.zero
          : const Duration(milliseconds: 350),
    ),
    (_) => false,
  );
  // Primera vez: invita a usar los nombres propios (opcional).
  WidgetsBinding.instance.addPostFrameCallback((_) {
    DemoMode.instance.requestNamesPromptIfNeeded();
  });
}
