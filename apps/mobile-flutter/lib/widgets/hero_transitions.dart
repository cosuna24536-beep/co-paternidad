import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

const Duration kHeroDuration = Duration(milliseconds: 350);

/// Navigator propio para una pagina abierta con container transform: la ruta
/// de `OpenContainer` no es `PageRoute`, asi que sin esto los Hero de adentro
/// (comprobante a pantalla completa) no vuelan.
class NestedHeroNavigator extends StatefulWidget {
  final WidgetBuilder builder;

  const NestedHeroNavigator({super.key, required this.builder});

  @override
  State<NestedHeroNavigator> createState() => _NestedHeroNavigatorState();
}

class _NestedHeroNavigatorState extends State<NestedHeroNavigator> {
  final _key = GlobalKey<NavigatorState>();
  final _heroes = MaterialApp.createMaterialHeroController();
  bool _canPop = false;

  @override
  void dispose() {
    _heroes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _key.currentState?.maybePop();
      },
      child: NotificationListener<NavigationNotification>(
        onNotification: (n) {
          if (n.canHandlePop != _canPop) {
            setState(() => _canPop = n.canHandlePop);
          }
          return true;
        },
        child: HeroControllerScope(
          controller: _heroes,
          child: Navigator(
            key: _key,
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: widget.builder),
          ),
        ),
      ),
    );
  }
}

/// Hoja inferior como `PageRoute`, para que un Hero pueda volar hacia ella.
/// Se cierra igual que una hoja: toque fuera, atras o deslizando hacia abajo.
Future<T?> showHeroSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final off = AppMotion.reduced(context);
  final duration = off ? Duration.zero : kHeroDuration;
  return Navigator.of(context).push<T>(
    PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: true,
      barrierLabel: 'Cerrar',
      barrierColor: Colors.black54,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (ctx, _, _) => Align(
        alignment: Alignment.bottomCenter,
        child: GestureDetector(
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0) > 300) Navigator.pop(ctx);
          },
          child: Material(
            color:
                Theme.of(ctx).bottomSheetTheme.backgroundColor ??
                Theme.of(ctx).colorScheme.surfaceContainerLow,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              width: double.infinity,
              // Una hoja no toca la barra de estado: sin margen superior.
              child: MediaQuery.removePadding(
                context: ctx,
                removeTop: true,
                child: Builder(builder: builder),
              ),
            ),
          ),
        ),
      ),
      transitionsBuilder: (_, anim, _, child) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ),
  );
}

/// Tarjeta que vuela a una vista de detalle de solo lectura. Cada instancia
/// tiene su propio tag: un evento repetido puede aparecer varias veces.
class HeroDetailCard extends StatefulWidget {
  final String detailTitle;
  final Widget child;
  final Widget detail;

  const HeroDetailCard({
    super.key,
    required this.detailTitle,
    required this.child,
    required this.detail,
  });

  @override
  State<HeroDetailCard> createState() => _HeroDetailCardState();
}

class _HeroDetailCardState extends State<HeroDetailCard> {
  final Object _tag = Object();

  Widget _hero(Widget child) => Hero(
    tag: _tag,
    child: Material(type: MaterialType.transparency, child: child),
  );

  void _open() {
    final duration = AppMotion.reduced(context) ? Duration.zero : kHeroDuration;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: duration,
        reverseTransitionDuration: duration,
        pageBuilder: (_, _, _) => Scaffold(
          appBar: AppBar(title: Text(widget.detailTitle)),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: _hero(widget.detail),
          ),
        ),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    // La accion para el lector de pantalla la pone [HeroDetailTarget].
    excludeFromSemantics: true,
    onTap: _open,
    child: _hero(widget.child),
  );
}

/// Texto de una [HeroDetailCard]: se anuncia como un solo boton que abre el
/// detalle. Los demas controles de la tarjeta (menu) quedan aparte.
class HeroDetailTarget extends StatelessWidget {
  final Widget child;

  const HeroDetailTarget({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final card = context.findAncestorStateOfType<_HeroDetailCardState>();
    if (card == null) return child;
    return MergeSemantics(
      child: Semantics(button: true, onTap: card._open, child: child),
    );
  }
}
