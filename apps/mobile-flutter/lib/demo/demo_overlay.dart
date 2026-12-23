import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../widgets/app_notice.dart';

import '../screens/login_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/register_screen.dart';
import '../services/onboarding_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_motion.dart';
import 'demo_mode.dart';
import 'demo_names_sheet.dart';
import 'demo_store.dart';
import '../screens/main_screen.dart';

/// Envuelve la app (MaterialApp.builder). Mientras el demo esta activo:
/// - banner persistente «Modo demo · datos de ejemplo» con «Salir del demo»;
/// - escucha las escrituras bloqueadas y muestra «Crea tu cuenta para
///   guardar esto».
/// Fuera del demo es transparente (devuelve el hijo tal cual).
class DemoShell extends StatefulWidget {
  const DemoShell({super.key, required this.navigatorKey, required this.child});

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget? child;

  @override
  State<DemoShell> createState() => _DemoShellState();
}

class _DemoShellState extends State<DemoShell> {
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    DemoMode.instance.onBlocked = _onBlocked;
    DemoMode.instance.onNamesPrompt = _openNames;
    DemoMode.instance.onNotice = _onNotice;
  }

  @override
  void dispose() {
    if (DemoMode.instance.onBlocked == _onBlocked) {
      DemoMode.instance.onBlocked = null;
    }
    if (DemoMode.instance.onNamesPrompt == _openNames) {
      DemoMode.instance.onNamesPrompt = null;
    }
    if (DemoMode.instance.onNotice == _onNotice) {
      DemoMode.instance.onNotice = null;
    }
    super.dispose();
  }

  BuildContext? get _overlayContext =>
      widget.navigatorKey.currentState?.overlay?.context;

  Future<void> _onBlocked(String action) async {
    if (_sheetOpen) return;
    final ctx = _overlayContext;
    if (ctx == null || !ctx.mounted) return;
    _sheetOpen = true;
    final createAccount = await showDemoSignupSheet(ctx);
    _sheetOpen = false;
    final afterCtx = _overlayContext;
    if (afterCtx != null && afterCtx.mounted) {
      // Las pantallas muestran su propio error de «no se pudo guardar»;
      // en demo el unico mensaje es la hoja.
      ScaffoldMessenger.maybeOf(afterCtx)?.clearSnackBars();
    }
    if (createAccount == true) await goToRegisterFromDemo(widget.navigatorKey);
  }

  void _onNotice(String message) {
    final ctx = _overlayContext;
    if (ctx == null || !ctx.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(ctx);
    if (messenger != null) showAppToastVia(messenger, message);
  }

  bool _namesOpen = false;

  Future<void> _openNames() async {
    if (_namesOpen || !DemoMode.instance.active) return;
    final ctx = _overlayContext;
    if (ctx == null || !ctx.mounted) return;
    _namesOpen = true;
    final result = await showDemoNamesSheet(ctx);
    _namesOpen = false;
    if (result == null || !DemoMode.instance.active) return;
    final afterCtx = _overlayContext;
    switch (result) {
      case DemoNamesApply():
        DemoStore.instance.setNames(
          me: result.me,
          other: result.other,
          kids: result.kids,
        );
      case DemoNamesReset():
        if (afterCtx == null || !afterCtx.mounted) return;
        final ok = await showDialog<bool>(
          context: afterCtx,
          useRootNavigator: true,
          builder: (dc) => AlertDialog(
            title: const Text('¿Restablecer el demo?'),
            content: const Text(
              'Vuelve a la familia y los datos de ejemplo. Se borran los '
              'nombres y lo que creaste en el demo (solo en este teléfono).',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dc).pop(false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                key: const Key('demo_reset_confirm'),
                onPressed: () => Navigator.of(dc).pop(true),
                child: const Text('Restablecer'),
              ),
            ],
          ),
        );
        if (ok != true) return;
        DemoStore.instance.reset();
    }
    reloadDemo(widget.navigatorKey);
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child ?? const SizedBox.shrink();
    return ValueListenableBuilder<bool>(
      valueListenable: DemoMode.instance.listenable,
      builder: (context, active, _) {
        if (!active) return child;
        return Column(
          children: [
            DemoBanner(
              onExit: () => exitDemo(widget.navigatorKey),
              onNames: _openNames,
            ),
            Expanded(
              // El banner ya cubre la barra de estado.
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Banner persistente del demo. Solo tokens del tema (sin colores nuevos).
class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key, required this.onExit, this.onNames});

  final VoidCallback onExit;
  final VoidCallback? onNames;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primary,
      child: SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.s16),
            child: Row(
              children: [
                Icon(
                  PhosphorIconsRegular.eye,
                  size: 18,
                  color: scheme.onPrimary,
                ),
                AppSpacing.h8,
                Expanded(
                  // Sin limite de lineas: nunca se trunca el texto (ni a 1.3x).
                  child: Text(
                    'Modo demo · datos de ejemplo',
                    key: const Key('demo_banner_text'),
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
                if (onNames != null)
                  IconButton(
                    key: const Key('demo_banner_names'),
                    // Sin tooltip: el banner vive sobre el Navigator (sin
                    // Overlay); la etiqueta va por semantica.
                    onPressed: onNames,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 44,
                    ),
                    icon: Semantics(
                      label: 'Usar mis nombres',
                      child: Icon(
                        PhosphorIconsRegular.pencilSimple,
                        size: 20,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                TextButton(
                  onPressed: onExit,
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onPrimary,
                    minimumSize: const Size(48, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s8,
                    ),
                  ),
                  child: Text(
                    'Salir del demo',
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimary,
                      decoration: TextDecoration.underline,
                    ),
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

/// Hoja «Crea tu cuenta para guardar esto». Devuelve true si el usuario
/// eligio crear cuenta, false/null si sigue en el demo.
Future<bool?> showDemoSignupSheet(BuildContext context) {
  return showModalBottomSheet<bool>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
    ),
    builder: (sheetContext) => const DemoSignupSheet(),
  );
}

class DemoSignupSheet extends StatelessWidget {
  const DemoSignupSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s24,
          AppSpacing.s8,
          AppSpacing.s24,
          AppSpacing.s24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              PhosphorIconsRegular.userPlus,
              size: 36,
              color: scheme.primary,
            ),
            AppSpacing.v16,
            Text(
              'Crea tu cuenta para guardar esto',
              textAlign: TextAlign.center,
              style: AppTypography.display(
                fontSize: AppTypography.title22,
                color: scheme.onSurface,
              ),
            ),
            AppSpacing.v8,
            Text(
              'Estás en el demo. Puedes crear gastos, eventos, mensajes y '
              'recuerdos de práctica (se quedan solo en este teléfono), pero '
              'esto necesita una cuenta: nada se envía ni se sincroniza.',
              textAlign: TextAlign.center,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            AppSpacing.v24,
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                ),
                child: Text(
                  'Crear cuenta',
                  style: AppTypography.sans(
                    fontWeight: FontWeight.w700,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            ),
            AppSpacing.v8,
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                'Seguir en el demo',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Route<void> _fadeRoute(Widget page, BuildContext? context) {
  final reduced = context != null && AppMotion.reduced(context);
  return PageRouteBuilder<void>(
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      child: child,
    ),
    transitionDuration: reduced
        ? Duration.zero
        : const Duration(milliseconds: 350),
  );
}

/// Recarga la app del demo (tras cambiar nombres o restablecer) para que
/// todas las secciones lean los datos nuevos.
void reloadDemo(GlobalKey<NavigatorState> navigatorKey) {
  final nav = navigatorKey.currentState;
  if (nav == null || !nav.mounted || !DemoMode.instance.active) return;
  DemoMode.instance.refreshIdentity();
  nav.pushAndRemoveUntil(
    _fadeRoute(const MainScreen(), nav.context),
    (_) => false,
  );
}

/// Sale del demo (restaura la sesion previa en memoria) y vuelve a
/// Login u Onboarding segun si el tour ya se vio.
Future<void> exitDemo(GlobalKey<NavigatorState> navigatorKey) async {
  final nav = navigatorKey.currentState;
  DemoMode.instance.exit();
  final seen = await onboardingService.hasSeenTour();
  if (nav == null || !nav.mounted) return;
  nav.pushAndRemoveUntil(
    _fadeRoute(
      seen ? const LoginScreen() : const OnboardingScreen(),
      nav.context,
    ),
    (_) => false,
  );
}

/// «Crear cuenta» desde el demo: sale del demo y abre el registro real
/// sobre Login, sin dejar estado demo colgado.
Future<void> goToRegisterFromDemo(
  GlobalKey<NavigatorState> navigatorKey,
) async {
  final nav = navigatorKey.currentState;
  DemoMode.instance.exit();
  if (nav == null || !nav.mounted) return;
  nav.pushAndRemoveUntil(
    _fadeRoute(const LoginScreen(), nav.context),
    (_) => false,
  );
  nav.push(MaterialPageRoute<void>(builder: (_) => const RegisterScreen()));
}
